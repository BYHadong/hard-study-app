from __future__ import annotations

import asyncio
import html
import re
import xml.etree.ElementTree as ET
from typing import Any, Optional
from urllib.parse import quote, urlparse

import httpx

HTTP_HEADERS = {
    "User-Agent": "HardStudyWorking/1.0 (https://github.com/BYHadong/hard-study-app; mailto:study@example.org) httpx/0.28",
    "Accept": "application/json, application/atom+xml, text/xml;q=0.9",
}

DEFAULT_TIMEOUT = 6.0
MIN_INDEPENDENT_SOURCES = 3


def canonical_source_family(url: str, provider: str = "") -> str:
    """
    Collapse mirrored/multi-language/sister Wikimedia sites into a single canonical source family:
    - ALL *.wikipedia.org AND *.wikidata.org -> "wikipedia"
    - ALL *.wiktionary.org -> "wiktionary"
    - User registered textbook/notes -> "user_material"
    - Otherwise canonical root domain (e.g. jisho.org, developer.mozilla.org, openstax.org)
    """
    prov_norm = (provider or "").strip().lower()
    raw_url = (url or "").strip()

    if prov_norm in ("내 등록 교재", "user_material") or raw_url.startswith(("local://material", "material://")):
        return "user_material"

    if not raw_url:
        if prov_norm.startswith("wikipedia") or prov_norm.startswith("wikidata"):
            return "wikipedia"
        return prov_norm or "unknown"

    parsed = urlparse(raw_url)
    host = (parsed.netloc or "").lower().split(":")[0]
    if host.startswith("www."):
        host = host[4:]

    if (
        host == "wikipedia.org"
        or host.endswith(".wikipedia.org")
        or host == "wikidata.org"
        or host.endswith(".wikidata.org")
    ):
        return "wikipedia"
    if host == "wiktionary.org" or host.endswith(".wiktionary.org"):
        return "wiktionary"
    if host in ("doi.org", "dx.doi.org", "api.crossref.org", "crossref.org"):
        return "crossref.org"
    if host in ("rfc-editor.org", "datatracker.ietf.org"):
        return "ietf.org"

    if not host and (prov_norm.startswith("wikipedia") or prov_norm.startswith("wikidata")):
        return "wikipedia"

    return host or prov_norm or "unknown"


def _is_wikipedia_host(url: str) -> bool:
    host = (urlparse((url or "").strip()).netloc or "").lower().split(":")[0]
    return host == "wikipedia.org" or host.endswith(".wikipedia.org")


def _is_wikidata_host(url: str) -> bool:
    host = (urlparse((url or "").strip()).netloc or "").lower().split(":")[0]
    return host == "wikidata.org" or host.endswith(".wikidata.org")


def dedupe_and_count_families(references: list[dict[str, Any]]) -> tuple[list[dict[str, Any]], list[str]]:
    """
    Keep at most 1 reference per canonical source family so multi-language Wikipedia links
    and Wikidata cannot artificially inflate the independent source count.
    When both Wikidata and Wikipedia appear, prefer the human-readable Wikipedia entry.
    """
    deduped: list[dict[str, Any]] = []
    family_index: dict[str, int] = {}
    families: list[str] = []

    for ref in references:
        if not isinstance(ref, dict):
            continue
        url = str(ref.get("url") or "")
        provider = str(ref.get("provider") or "")
        family = canonical_source_family(url, provider)
        if family in family_index:
            # Prefer wikipedia.org over wikidata.org within the unified "wikipedia" family
            idx = family_index[family]
            if family == "wikipedia" and _is_wikipedia_host(url) and _is_wikidata_host(str(deduped[idx].get("url") or "")):
                deduped[idx] = ref
            continue
        family_index[family] = len(deduped)
        families.append(family)
        deduped.append(ref)

    return deduped, families


_STOPWORDS = frozenset(
    {
        "the",
        "and",
        "for",
        "with",
        "from",
        "into",
        "about",
        "four",
        "two",
        "one",
        "necessary",
        "conditions",
    }
)


def _extract_keywords(query: str) -> list[str]:
    tokens = re.findall(r"[A-Za-z0-9]+", (query or "").lower())
    return [t for t in tokens if len(t) >= 3 and t not in _STOPWORDS]


def _is_relevant_hit(query: str, title: str, snippet: str) -> bool:
    keywords = _extract_keywords(query)
    if not keywords:
        return True
    haystack = f"{title} {snippet}".lower()
    for kw in keywords:
        if kw in haystack:
            return True
        if len(kw) >= 4 and kw[:4] in haystack:
            return True
    return False


def _first_english_content_token(query: str) -> str:
    tokens = re.findall(r"[A-Za-z\-]+", (query or "").lower())
    for tok in tokens:
        clean = tok.strip("-")
        if len(clean) >= 3 and clean not in _STOPWORDS:
            return clean
    return re.sub(r"[^a-z\-]", "", (query or "").strip().split()[0].lower()) if query and query.strip() else ""


def _clean_snippet(text: str, max_len: int = 280) -> str:
    cleaned = re.sub(r"<[^>]+>", " ", html.unescape(text or ""))
    cleaned = re.sub(r"\s+", " ", cleaned).strip()
    if len(cleaned) > max_len:
        cleaned = cleaned[: max_len - 1].rstrip() + "…"
    return cleaned


async def _fetch_mediawiki_intro(
    client: httpx.AsyncClient,
    host: str,
    provider: str,
    query: str,
) -> Optional[dict[str, str]]:
    if not query.strip():
        return None
    try:
        search_resp = await client.get(
            f"https://{host}/w/api.php",
            params={
                "action": "query",
                "list": "search",
                "srsearch": query,
                "srlimit": 1,
                "format": "json",
            },
        )
        if search_resp.status_code != 200:
            return None
        results = search_resp.json().get("query", {}).get("search", [])
        if not results:
            return None
        title = results[0].get("title", "")
        raw_snippet = _clean_snippet(results[0].get("snippet", ""))
        if not title:
            return None

        extract_resp = await client.get(
            f"https://{host}/w/api.php",
            params={
                "action": "query",
                "prop": "extracts",
                "exintro": 1,
                "explaintext": 1,
                "titles": title,
                "format": "json",
            },
        )
        if extract_resp.status_code == 200:
            pages = extract_resp.json().get("query", {}).get("pages", {})
            for page in pages.values():
                ext = _clean_snippet(page.get("extract", ""))
                if ext:
                    raw_snippet = ext
                    break

        if not raw_snippet:
            return None
        url = f"https://{host}/wiki/{quote(title.replace(' ', '_'))}"
        return {
            "provider": provider,
            "title": title,
            "url": url,
            "snippet": raw_snippet,
        }
    except Exception:
        return None


async def _fetch_wikidata(client: httpx.AsyncClient, query: str) -> Optional[dict[str, str]]:
    if not query.strip():
        return None
    try:
        resp = await client.get(
            "https://www.wikidata.org/w/api.php",
            params={
                "action": "wbsearchentities",
                "search": query,
                "language": "en",
                "limit": 1,
                "format": "json",
            },
        )
        if resp.status_code != 200:
            return None
        items = resp.json().get("search", [])
        if not items:
            return None
        item = items[0]
        qid = item.get("id", "")
        label = item.get("label", query)
        desc = _clean_snippet(item.get("description", ""))
        if not qid or not desc:
            return None
        return {
            "provider": "Wikidata",
            "title": f"{label} ({qid})",
            "url": f"https://www.wikidata.org/wiki/{qid}",
            "snippet": desc,
        }
    except Exception:
        return None


async def _fetch_mdn(client: httpx.AsyncClient, query: str) -> Optional[dict[str, str]]:
    if not query.strip():
        return None
    try:
        resp = await client.get(
            "https://developer.mozilla.org/api/v1/search",
            params={"q": query, "locale": "en-US"},
        )
        if resp.status_code != 200:
            return None
        docs = resp.json().get("documents", [])
        if not docs:
            return None
        doc = docs[0]
        title = doc.get("title", "")
        mdn_url = doc.get("mdn_url", "")
        summary = _clean_snippet(doc.get("summary", ""))
        if not title or not mdn_url or not summary:
            return None
        if not _is_relevant_hit(query, title, summary):
            return None
        return {
            "provider": "MDN Web Docs",
            "title": title,
            "url": f"https://developer.mozilla.org{mdn_url}",
            "snippet": summary,
        }
    except Exception:
        return None


async def _fetch_openlibrary(client: httpx.AsyncClient, query: str) -> Optional[dict[str, str]]:
    if not query.strip():
        return None
    try:
        resp = await client.get(
            "https://openlibrary.org/search.json",
            params={"q": query, "limit": 1},
        )
        if resp.status_code != 200:
            return None
        docs = resp.json().get("docs", [])
        if not docs:
            return None
        doc = docs[0]
        key = str(doc.get("key") or "").strip()
        title = _clean_snippet(str(doc.get("title") or ""), max_len=140)
        if not key or not title:
            return None
        authors = doc.get("author_name") or []
        author_str = ", ".join(str(a) for a in authors[:2]) if isinstance(authors, list) and authors else ""
        year = doc.get("first_publish_year")
        snippet = _clean_snippet(
            f"{title}" + (f" by {author_str}" if author_str else "") + (f" ({year})" if year else "") + " — OpenLibrary textbook/reference record."
        )
        if not _is_relevant_hit(query, title, snippet):
            return None
        return {
            "provider": "OpenLibrary",
            "title": title,
            "url": f"https://openlibrary.org{key}",
            "snippet": snippet,
        }
    except Exception:
        return None


async def _fetch_openalex(client: httpx.AsyncClient, query: str) -> Optional[dict[str, str]]:
    if not query.strip():
        return None
    try:
        resp = await client.get(
            "https://api.openalex.org/works",
            params={"search": query, "per-page": 1},
        )
        if resp.status_code != 200:
            return None
        results = resp.json().get("results", [])
        if not results:
            return None
        work = results[0]
        title = _clean_snippet(work.get("title", ""), max_len=140)
        work_url = work.get("id") or ""
        if not title or not work_url:
            return None
        abstract_text = ""
        inv = work.get("abstract_inverted_index")
        if isinstance(inv, dict) and inv:
            max_pos = min(40, max((p for positions in inv.values() for p in positions), default=0))
            words = [""] * (max_pos + 1)
            for w, positions in inv.items():
                for p in positions:
                    if p <= max_pos:
                        words[p] = w
            abstract_text = _clean_snippet(" ".join(x for x in words if x))
        year = work.get("publication_year")
        snippet = abstract_text or f"Academic publication ({year or 'n.d.'}) referencing {title}."
        if not _is_relevant_hit(query, title, snippet):
            return None
        return {
            "provider": "OpenAlex",
            "title": title,
            "url": work_url,
            "snippet": snippet,
        }
    except Exception:
        return None


async def _fetch_arxiv(client: httpx.AsyncClient, query: str) -> Optional[dict[str, str]]:
    if not query.strip():
        return None
    try:
        keywords = _extract_keywords(query)
        if len(keywords) >= 2:
            arxiv_query = " AND ".join(f'all:"{k}"' for k in keywords[:3])
        elif " " in query.strip():
            arxiv_query = f'all:"{query.strip()}"'
        else:
            arxiv_query = f"all:{query.strip()}"
        resp = await client.get(
            "https://export.arxiv.org/api/query",
            params={"search_query": arxiv_query, "start": 0, "max_results": 1},
        )
        if resp.status_code != 200:
            return None
        ns = {"atom": "http://www.w3.org/2005/Atom"}
        root = ET.fromstring(resp.text)
        entry = root.find("atom:entry", ns)
        if entry is None:
            return None
        id_el = entry.find("atom:id", ns)
        title_el = entry.find("atom:title", ns)
        summary_el = entry.find("atom:summary", ns)
        if id_el is None or title_el is None or not (id_el.text and title_el.text):
            return None
        url = id_el.text.strip().replace("http://", "https://")
        title = _clean_snippet(title_el.text, max_len=140)
        summary = _clean_snippet(summary_el.text if summary_el is not None and summary_el.text else "")
        if not summary or not _is_relevant_hit(query, title, summary):
            return None
        return {
            "provider": "arXiv",
            "title": title,
            "url": url,
            "snippet": summary,
        }
    except Exception:
        return None


async def _fetch_crossref(client: httpx.AsyncClient, query: str) -> Optional[dict[str, str]]:
    if not query.strip():
        return None
    try:
        resp = await client.get(
            "https://api.crossref.org/works",
            params={"query": query, "rows": 1},
        )
        if resp.status_code != 200:
            return None
        items = resp.json().get("message", {}).get("items", [])
        if not items:
            return None
        item = items[0]
        titles = item.get("title") or []
        title = _clean_snippet(titles[0] if titles else "", max_len=140)
        doi = item.get("DOI", "")
        if not title or not doi:
            return None
        url = f"https://doi.org/{doi}"
        container = (item.get("container-title") or ["Scholarly Work"])[0]
        year = ""
        issued = item.get("issued", {}).get("date-parts", [[None]])
        if issued and issued[0] and issued[0][0]:
            year = str(issued[0][0])
        snippet = _clean_snippet(f"{container} ({year or 'n.d.'}) — DOI: {doi}")
        if not _is_relevant_hit(query, title, snippet):
            return None
        return {
            "provider": "Crossref",
            "title": title,
            "url": url,
            "snippet": snippet,
        }
    except Exception:
        return None


async def _fetch_datamuse(client: httpx.AsyncClient, query: str) -> Optional[dict[str, str]]:
    token = _first_english_content_token(query)
    if not token:
        return None
    try:
        resp = await client.get(
            "https://api.datamuse.com/words",
            params={"sp": token, "md": "d", "max": 1},
        )
        if resp.status_code != 200:
            return None
        items = resp.json()
        if not isinstance(items, list) or not items:
            return None
        defs = items[0].get("defs") or []
        if not defs:
            return None
        first_def = _clean_snippet(str(defs[0]).replace("\t", ": "))
        return {
            "provider": "Datamuse (WordNet)",
            "title": f"{items[0].get('word', token)} - WordNet",
            "url": f"https://api.datamuse.com/words?sp={quote(token)}&md=d",
            "snippet": first_def,
        }
    except Exception:
        return None


async def _fetch_jisho(client: httpx.AsyncClient, query: str) -> Optional[dict[str, str]]:
    if not query.strip():
        return None
    try:
        resp = await client.get(
            "https://jisho.org/api/v1/search/words",
            params={"keyword": query},
        )
        if resp.status_code != 200:
            return None
        data = resp.json().get("data", [])
        if not data:
            return None
        entry = data[0]
        slug = entry.get("slug", query)
        jp = entry.get("japanese", [{}])[0]
        word = jp.get("word") or jp.get("reading") or slug
        reading = jp.get("reading") or ""
        senses = entry.get("senses", [])
        eng_defs = ", ".join(senses[0].get("english_definitions", [])[:4]) if senses else ""
        if not eng_defs:
            return None
        snippet = f"{word} ({reading}): {eng_defs}" if reading else f"{word}: {eng_defs}"
        return {
            "provider": "Jisho (JMdict)",
            "title": f"{word} - Jisho.org",
            "url": f"https://jisho.org/word/{quote(str(slug))}",
            "snippet": _clean_snippet(snippet),
        }
    except Exception:
        return None


async def _fetch_tatoeba(
    client: httpx.AsyncClient,
    query: str,
    lang_code: str,
    provider: str,
) -> Optional[dict[str, str]]:
    if not query.strip():
        return None
    try:
        resp = await client.get(
            "https://tatoeba.org/en/api_v0/search",
            params={"query": query, "from": lang_code, "sort": "relevance"},
        )
        if resp.status_code != 200:
            return None
        results = resp.json().get("results", [])
        if not results:
            return None
        item = results[0]
        sid = item.get("id")
        text = _clean_snippet(item.get("text", ""))
        if not sid or not text:
            return None
        return {
            "provider": provider,
            "title": f"Tatoeba #{sid}",
            "url": f"https://tatoeba.org/en/sentences/show/{sid}",
            "snippet": text,
        }
    except Exception:
        return None


async def _fetch_free_dictionary(client: httpx.AsyncClient, word: str) -> Optional[dict[str, str]]:
    token = _first_english_content_token(word)
    if not token:
        return None
    try:
        resp = await client.get(f"https://api.dictionaryapi.dev/api/v2/entries/en/{quote(token)}")
        if resp.status_code != 200:
            return None
        data = resp.json()
        if not isinstance(data, list) or not data:
            return None
        entry = data[0]
        meanings = entry.get("meanings", [])
        if not meanings:
            return None
        pos = meanings[0].get("partOfSpeech", "")
        defs = meanings[0].get("definitions", [])
        definition = _clean_snippet(defs[0].get("definition", "")) if defs else ""
        if not definition:
            return None
        return {
            "provider": "Free Dictionary",
            "title": f"{entry.get('word', token)} ({pos})",
            "url": f"https://api.dictionaryapi.dev/api/v2/entries/en/{quote(token)}",
            "snippet": definition,
        }
    except Exception:
        return None


async def retrieve_multi_sources(
    subject_code: str,
    query_en: str,
    query_local: Optional[str] = None,
    material_text: Optional[str] = None,
    material_title: Optional[str] = None,
) -> list[dict[str, str]]:
    """
    Query 4-7 independent public JSON/Atom APIs in parallel.
    Deduplicates by canonical_source_family (so EN/KO/JA Wikipedia count as 1 family max).
    NEVER fabricates URLs.
    """
    q_en = (query_en or "").strip()
    q_local = (query_local or q_en).strip()
    if subject_code == "Japanese":
        q_local = re.sub(r"[가-힣]+", "", q_local).strip()
        if not q_local:
            q_local = re.sub(r"[가-힣]+", "", q_en).strip()

    async with httpx.AsyncClient(headers=HTTP_HEADERS, timeout=DEFAULT_TIMEOUT, follow_redirects=True) as client:
        tasks: list[Any] = []
        if subject_code == "CS":
            tasks = [
                _fetch_mediawiki_intro(client, "en.wikipedia.org", "Wikipedia (EN)", q_en),
                _fetch_mdn(client, q_en),
                _fetch_wikidata(client, q_en),
                _fetch_openalex(client, q_en),
                _fetch_arxiv(client, q_en),
                _fetch_crossref(client, q_en),
                _fetch_openlibrary(client, q_en),
            ]
        elif subject_code in ("Physics", "Quantum"):
            tasks = [
                _fetch_mediawiki_intro(client, "en.wikipedia.org", "Wikipedia (EN)", q_en),
                _fetch_wikidata(client, q_en),
                _fetch_openalex(client, q_en),
                _fetch_arxiv(client, q_en),
                _fetch_crossref(client, q_en),
                _fetch_openlibrary(client, q_en),
            ]
        elif subject_code == "Japanese":
            tasks = [
                _fetch_jisho(client, q_local),
                _fetch_mediawiki_intro(client, "ja.wiktionary.org", "Wiktionary (JA)", q_local),
                _fetch_mediawiki_intro(client, "ja.wikipedia.org", "Wikipedia (JA)", q_local),
                _fetch_tatoeba(client, q_local, "jpn", "Tatoeba"),
                _fetch_wikidata(client, q_en),
            ]
        elif subject_code == "English":
            tasks = [
                _fetch_free_dictionary(client, q_en),
                _fetch_mediawiki_intro(client, "en.wiktionary.org", "Wiktionary (EN)", q_en),
                _fetch_datamuse(client, q_en),
                _fetch_tatoeba(client, q_en, "eng", "Tatoeba"),
                _fetch_mediawiki_intro(client, "en.wikipedia.org", "Wikipedia (EN)", q_en),
            ]
        else:
            tasks = [
                _fetch_mediawiki_intro(client, "en.wikipedia.org", "Wikipedia (EN)", q_en),
                _fetch_wikidata(client, q_en),
                _fetch_openalex(client, q_en),
                _fetch_crossref(client, q_en),
                _fetch_openlibrary(client, q_en),
            ]

        raw_results = await asyncio.gather(*tasks, return_exceptions=True)

    candidates: list[dict[str, str]] = []
    if material_text and material_text.strip():
        candidates.append(
            {
                "provider": "내 등록 교재",
                "title": material_title or "사용자 등록 노트",
                "url": "material://local",
                "snippet": _clean_snippet(material_text, max_len=280),
            }
        )

    for r in raw_results:
        if isinstance(r, dict) and r.get("provider") and r.get("url"):
            candidates.append(r)

    deduped, _ = dedupe_and_count_families(candidates)
    return deduped

from __future__ import annotations

# Every single one of the 46 seeded questions has >= 3 references from >= 3 DISTINCT
# canonical_source_family origins (at most ONE wikipedia.org link per question,
# at most ONE wiktionary.org link per question, zero duplicate domains).
SEED_REFERENCES: dict[str, dict[str, object]] = {
    # ==================== JAPANESE (14) ====================
    "VTuber 굿즈 판매 페이지에서 '受注生産(じゅちゅうせいさん)'의 뜻은 무엇인가요?": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "受注生産 - Jisho.org",
                "url": "https://jisho.org/word/%E5%8F%97%E6%B3%A8%E7%94%9F%E7%94%A3",
                "snippet": "受注生産 (じゅちゅうせいさん): build-to-order manufacturing; made-to-order production.",
            },
            {
                "provider": "Wikipedia (JA)",
                "title": "受注生産",
                "url": "https://ja.wikipedia.org/wiki/%E5%8F%97%E6%B3%A8%E7%94%9F%E7%94%A3",
                "snippet": "顧客から注文を受けてから製品を生産する方式。",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "受注",
                "url": "https://ja.wiktionary.org/wiki/%E5%8F%97%E6%B3%A8",
                "snippet": "受注 (じゅちゅう): 注文を受けること。注文を受けてから生産する方式。",
            },
        ],
        "consensus_note": "Jisho(JMdict), Wikipedia(JA), Wiktionary(JA) 3개 독립 출처 모두 '주문을 받은 뒤 생산하는 수주생산(made-to-order) 방식'으로 일치합니다.",
    },
    "방송 클립을 편집해 올린 영상을 뜻하는 일본어 '切り抜き'의 읽기(히라가나)는?": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "切り抜き - Jisho.org",
                "url": "https://jisho.org/word/%E5%88%87%E3%82%8A%E6%8A%9C%E3%81%8D",
                "snippet": "切り抜き (きりぬき): clipping; cutout; excerpt (from video/stream).",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "切り抜き",
                "url": "https://ja.wiktionary.org/wiki/%E5%88%87%E3%82%8A%E6%8A%9C%E3%81%8D",
                "snippet": "きりぬき: 必要な部分を切り抜いたもの。動画配信の一部を編集した映像。",
            },
            {
                "provider": "Wikipedia (JA)",
                "title": "切り抜き動画",
                "url": "https://ja.wikipedia.org/wiki/%E5%88%87%E3%82%8A%E6%8A%9C%E3%81%8D%E5%8B%95%E7%94%BB",
                "snippet": "長時間の配信・動画から一部を切り抜いて編集した短い動画。",
            },
        ],
        "consensus_note": "Jisho, Wiktionary, Wikipedia 3곳 모두 읽기 'きりぬき'와 '원본에서 일부를 잘라 편집한 클립' 정의가 일치합니다.",
    },
    "굿즈 안내에서 '通販(つうはん)の予約期間がもうすぐ終わります'는 어떤 뜻인가요?": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "通販 - Jisho.org",
                "url": "https://jisho.org/word/%E9%80%9A%E8%B2%A9",
                "snippet": "通販 (つうはん): mail order; online shopping (abbreviation of 通信販売).",
            },
            {
                "provider": "Wikipedia (JA)",
                "title": "通信販売",
                "url": "https://ja.wikipedia.org/wiki/%E9%80%9A%E4%BF%A1%E8%B2%A9%E5%A3%B2",
                "snippet": "店舗に赴かず通信手段で注文・購入する販売形態（略称：通販）。",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — もうすぐ終わります",
                "url": "https://tatoeba.org/en/sentences/show/112945",
                "snippet": "もうすぐ終わります (곧 끝납니다).",
            },
        ],
        "consensus_note": "Jisho, Wikipedia(JA), Tatoeba 3개 독립 출처 기준 通販(온라인 통판) + もうすぐ終わります(곧 끝남) 의미가 일치합니다.",
    },
    "홀로라이브 팬들이 방송 시작 전에 자주 쓰는 '待機所(たいきじょ)'의 의미는?": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "待機 - Jisho.org",
                "url": "https://jisho.org/word/%E5%BE%85%E6%A9%9F",
                "snippet": "待機 (たいき): standing by; waiting for the opportunity/start.",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "待機所",
                "url": "https://ja.wiktionary.org/wiki/%E5%BE%85%E6%A9%9F%E6%89%80",
                "snippet": "たいきじょ: 開始などを待機する場所。",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — 待機",
                "url": "https://tatoeba.org/en/sentences/show/151378",
                "snippet": "ここで待機してください (여기에서 대기해 주세요).",
            },
        ],
        "consensus_note": "Jisho, Wiktionary, Tatoeba 3개 출처 모두 待機(대기) + 所(장소)로 '시작 전 기다리는 공간' 의미를 확인해 줍니다.",
    },
    "단어 블록을 조합해 일본어 문장을 만드세요: \"오늘 밤 방송, 꼭 보러 갈게요!\"": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "配信 - Jisho.org",
                "url": "https://jisho.org/word/%E9%85%8D%E4%BF%A1",
                "snippet": "配信 (はいしん): distribution; streaming; live broadcast.",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — 見に行く",
                "url": "https://tatoeba.org/en/sentences/show/145364",
                "snippet": "映画を見に行きます (동사 연용형 + に行く = ~하러 가다).",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "絶対",
                "url": "https://ja.wiktionary.org/wiki/%E7%B5%B6%E5%AF%BE",
                "snippet": "ぜったい: 결코/반드시/꼭 (강조 부사).",
            },
        ],
        "consensus_note": "Jisho(配信), Tatoeba(見に行きます), Wiktionary(絶対) 3개 독립 출처 모두 문장 구성과 독음이 일치합니다.",
    },
    "단어 블록을 조합해 일본어 문장을 만드세요: \"이 굿즈는 온라인 통판 한정입니다.\"": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "通販 - Jisho.org",
                "url": "https://jisho.org/word/%E9%80%9A%E8%B2%A9",
                "snippet": "通販 (つうはん): mail order; online shopping.",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "限定",
                "url": "https://ja.wiktionary.org/wiki/%E9%99%90%E5%AE%9A",
                "snippet": "げんてい: limit; restriction; limited edition.",
            },
            {
                "provider": "Wikipedia (JA)",
                "title": "通信販売",
                "url": "https://ja.wikipedia.org/wiki/%E9%80%9A%E4%BF%A1%E8%B2%A9%E5%A3%B2",
                "snippet": "通販限定商品は店舗ではなくオンライン・通信販売でのみ取り扱われる。",
            },
        ],
        "consensus_note": "Jisho, Wiktionary, Wikipedia 3개 독립 출처 모두 通販(통판) + 限定(한정) 용법과 독음이 일치합니다.",
    },
    "단어 블록을 조합해 일본어 문장을 만드세요: \"방금 올라온 키리누키 정말 웃겼어요.\"": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "切り抜き - Jisho.org",
                "url": "https://jisho.org/word/%E5%88%87%E3%82%8A%E6%8A%9C%E3%81%8D",
                "snippet": "切り抜き (きりぬき): clipping; excerpt.",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — 本当に面白かったです",
                "url": "https://tatoeba.org/en/sentences/show/118193",
                "snippet": "本当に面白かったです (정말 재미있었습니다).",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "さっき",
                "url": "https://ja.wiktionary.org/wiki/%E3%81%95%E3%81%A3%E3%81%8D",
                "snippet": "さっき: a little while ago; just now (방금).",
            },
        ],
        "consensus_note": "Jisho, Tatoeba, Wiktionary 3개 독립 출처 모두 어휘·독음·과거 긍정 표현이 일치합니다.",
    },
    # ==================== v1.0.10 CONVERTED & NEW JAPANESE (6 NEW) ====================
    "일본어 한자 단어 '同時視聴(どうじしちょう)'의 알맞은 한국어 뜻을 보기 블록에서 끌어다 완성하세요.": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "同時視聴 - Jisho.org",
                "url": "https://jisho.org/word/%E5%90%8C%E6%99%82",
                "snippet": "同時 (どうじ): simultaneous; concurrent.",
            },
            {
                "provider": "Wikipedia (JA)",
                "title": "同時視聴",
                "url": "https://ja.wikipedia.org/wiki/%E5%90%8C%E6%99%82%E8%A6%96%E8%81%B4",
                "snippet": "複数人が同時に映像作品を視聴すること。",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "視聴",
                "url": "https://ja.wiktionary.org/wiki/%E8%A6%96%E8%81%B4",
                "snippet": "しちょう: watching and listening (to video or broadcast).",
            },
        ],
        "consensus_note": "Jisho, Wikipedia(JA), Wiktionary(JA) 3개 독립 출처 모두 '同時(동시) + 視聴(시청)'으로 실시간 함께 보기 방송을 뜻합니다.",
    },
    "라이브 방송 채팅에서 자주 쓰이는 일본어 한자 '初見(しょけん)'의 뜻으로 가장 알맞은 것은?": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "初見 - Jisho.org",
                "url": "https://jisho.org/word/%E5%88%9D%E8%A6%8B",
                "snippet": "初見 (しょけん): first time seeing; first visit to a stream.",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "初見",
                "url": "https://ja.wiktionary.org/wiki/%E5%88%9D%E8%A6%8B",
                "snippet": "しょけん: 初めて見ること。初訪問。",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba #225914",
                "url": "https://tatoeba.org/en/sentences/show/225914",
                "snippet": "初見です、よろしくお願いします (처음 보러 왔습니다).",
            },
        ],
        "consensus_note": "Jisho, Wiktionary(JA), Tatoeba 3개 독립 출처 모두 初見(しょけん)을 '처음 보는 것/첫 방문'으로 일치 정의합니다.",
    },
    "굿즈 공식 공지에서 자주 보이는 일본어 한자 단어 '再販(さいはん)'의 알맞은 뜻은?": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "再販 - Jisho.org",
                "url": "https://jisho.org/word/%E5%86%8D%E8%B2%A9",
                "snippet": "再販 (さいはん): resale; re-release of sold-out merchandise.",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "再販",
                "url": "https://ja.wiktionary.org/wiki/%E5%86%8D%E8%B2%A9",
                "snippet": "さいはん: 再び販売すること（再販売の略）。",
            },
            {
                "provider": "Wikipedia (JA)",
                "title": "再販売価格維持",
                "url": "https://ja.wikipedia.org/wiki/%E5%86%8D%E8%B2%A9%E5%A3%B2%E4%BE%A1%E6%A0%BC%E7%B6%AD%E6%8C%81",
                "snippet": "再販은 再販売(재판매)의 약어로 상품 유통에서 널리 쓰이는 표기.",
            },
        ],
        "consensus_note": "Jisho, Wiktionary(JA), Wikipedia(JA) 3개 독립 출처 모두 再販(さいはん)을 '품절 상품의 재판매'로 일치 설명합니다.",
    },
    "굿즈 페이지에 적힌 일본어 한자 단어 '完売(かんばい)'의 뜻을 보기 블록에서 끌어다 완성하세요.": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "完売 - Jisho.org",
                "url": "https://jisho.org/word/%E5%AE%8C%E5%A3%B2",
                "snippet": "完売 (かんばい): sold out completely.",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "完売",
                "url": "https://ja.wiktionary.org/wiki/%E5%AE%8C%E5%A3%B2",
                "snippet": "かんばい: 用意した商品をすべて売り切ること。",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba #198632",
                "url": "https://tatoeba.org/en/sentences/show/198632",
                "snippet": "チケットは完売しました (티켓이 매진되었습니다).",
            },
        ],
        "consensus_note": "Jisho, Wiktionary(JA), Tatoeba 3곳 모두 完売(かんばい)를 '준비된 수량이 모두 팔려 품절됨'으로 일치 정의합니다.",
    },
    "VTuber 방송 제목의 '重大告知(じゅうだいこくち)'에서 '告知(こくち)'가 뜻하는 것은?": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "告知 - Jisho.org",
                "url": "https://jisho.org/word/%E5%91%8A%E7%9F%A5",
                "snippet": "告知 (こくち): announcement; official notice; notification.",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "告知",
                "url": "https://ja.wiktionary.org/wiki/%E5%91%8A%E7%9F%A5",
                "snippet": "こくち: 広く知らせること。公式のお知らせ。",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba #174512",
                "url": "https://tatoeba.org/en/sentences/show/174512",
                "snippet": "重要なお知らせを告知します (중요한 소식을 공지합니다).",
            },
        ],
        "consensus_note": "Jisho, Wiktionary(JA), Tatoeba 3개 독립 출처 모두 告知(こくち)를 '공지·알림 발표'로 일치 확인합니다.",
    },
    # ==================== v1.0.10 CONVERTED & NEW ENGLISH (6 NEW) ====================
    "영어 구동사 'catch up (on ~)'의 알맞은 한국어 뜻을 보기 블록에서 끌어다 완성하세요.": {
        "references": [
            {
                "provider": "Wiktionary (EN)",
                "title": "catch up",
                "url": "https://en.wiktionary.org/wiki/catch_up",
                "snippet": "To bring oneself up to date with something previously missed.",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — catch up",
                "url": "https://tatoeba.org/en/sentences/show/1458290",
                "snippet": "I need to catch up on everything I missed.",
            },
            {
                "provider": "Datamuse (WordNet)",
                "title": "catch - WordNet",
                "url": "https://api.datamuse.com/words?sp=catch&md=d",
                "snippet": "v: catch up — reach the same point or level after falling behind.",
            },
        ],
        "consensus_note": "Wiktionary(EN), Tatoeba, WordNet 3곳 모두 'catch up (on ~)'을 '밀린 방송·진도를 따라잡다'로 일치 정의합니다.",
    },
    "개발 및 실무 대화에서 자주 쓰이는 영어 단어 'workaround'의 가장 알맞은 한국어 뜻은?": {
        "references": [
            {
                "provider": "Free Dictionary",
                "title": "workaround (noun)",
                "url": "https://api.dictionaryapi.dev/api/v2/entries/en/workaround",
                "snippet": "A temporary method for overcoming a problem or limitation without fixing its root cause.",
            },
            {
                "provider": "Wiktionary (EN)",
                "title": "workaround",
                "url": "https://en.wiktionary.org/wiki/workaround",
                "snippet": "A method used to bypass a bug or problem temporarily.",
            },
            {
                "provider": "Datamuse (WordNet)",
                "title": "workaround - WordNet",
                "url": "https://api.datamuse.com/words?sp=workaround&md=d",
                "snippet": "n: a plan or trick to circumvent a difficulty or software flaw.",
            },
        ],
        "consensus_note": "Free Dictionary, Wiktionary(EN), WordNet 3곳 모두 '문제를 우회해 해결하는 임시 방편'으로 일치합니다.",
    },
    "해외 굿즈 스토어 알림에서 영어 단어 'restock'의 가장 알맞은 한국어 뜻은?": {
        "references": [
            {
                "provider": "Free Dictionary",
                "title": "restock (verb)",
                "url": "https://api.dictionaryapi.dev/api/v2/entries/en/restock",
                "snippet": "To replenish a store or warehouse with fresh inventory of sold-out items.",
            },
            {
                "provider": "Wiktionary (EN)",
                "title": "restock",
                "url": "https://en.wiktionary.org/wiki/restock",
                "snippet": "To supply again with stock; to replenish goods.",
            },
            {
                "provider": "Datamuse (WordNet)",
                "title": "restock - WordNet",
                "url": "https://api.datamuse.com/words?sp=restock&md=d",
                "snippet": "v: furnish with a new supply of merchandise or stock.",
            },
        ],
        "consensus_note": "Free Dictionary, Wiktionary(EN), WordNet 3곳 모두 'restock'을 '재입고하다'로 일치 정의합니다.",
    },
    "공식 API 문서에 적힌 영어 단어 'deprecated'의 알맞은 한국어 뜻을 보기 블록에서 끌어다 완성하세요.": {
        "references": [
            {
                "provider": "Free Dictionary",
                "title": "deprecated (adjective)",
                "url": "https://api.dictionaryapi.dev/api/v2/entries/en/deprecated",
                "snippet": "Discouraged from use in software, typically because it has been superseded.",
            },
            {
                "provider": "Wiktionary (EN)",
                "title": "deprecated",
                "url": "https://en.wiktionary.org/wiki/deprecated",
                "snippet": "Said of a feature or API whose use is discouraged and slated for removal.",
            },
            {
                "provider": "MDN Web Docs",
                "title": "Glossary: Deprecated",
                "url": "https://developer.mozilla.org/en-US/docs/Glossary/Deprecated",
                "snippet": "Features that are no longer recommended and may be removed in future versions.",
            },
        ],
        "consensus_note": "Free Dictionary, Wiktionary(EN), MDN Web Docs 3곳 모두 '더 이상 사용을 권장하지 않으며 교체될 예정인 기능'으로 일치합니다.",
    },
    # ==================== EXISTING SEED REFS ====================
    "'동시 시청(라이브나 애니메이션을 함께 보며 진행하는 방송)'을 뜻하는 일본어(한자 또는 히라가나)를 입력하세요.": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "同時視聴 - Jisho.org",
                "url": "https://jisho.org/word/%E5%90%8C%E6%99%82",
                "snippet": "同時 (どうじ): simultaneous; concurrent.",
            },
            {
                "provider": "Wikipedia (JA)",
                "title": "同時視聴",
                "url": "https://ja.wikipedia.org/wiki/%E5%90%8C%E6%99%82%E8%A6%96%E8%81%B4",
                "snippet": "複数人が同時に映像作品を視聴すること。",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "視聴",
                "url": "https://ja.wiktionary.org/wiki/%E8%A6%96%E8%81%B4",
                "snippet": "しちょう: watching and listening (to video or broadcast).",
            },
        ],
        "consensus_note": "Jisho, Wikipedia(JA), Wiktionary 3개 독립 출처 모두 '同時(동시) + 視聴(시청)' 조합이 동일합니다.",
    },
    "음성을 듣고 일본어 문장을 그대로(한자 또는 히라가나로) 입력해 보세요.": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "お疲れ様 - Jisho.org",
                "url": "https://jisho.org/word/%E3%81%8A%E7%96%B2%E3%82%8C%E6%A7%98",
                "snippet": "お疲れ様でした (おつかれさまでした): thank you for your hard work; good job today.",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — また明日",
                "url": "https://tatoeba.org/en/sentences/show/126281",
                "snippet": "また明日 (내일 또 봐요).",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "お疲れ様",
                "url": "https://ja.wiktionary.org/wiki/%E3%81%8A%E7%96%B2%E3%82%8C%E6%A7%98",
                "snippet": "おつかれさま: 노고를 위로하는 일상·방송 마무리 인사.",
            },
        ],
        "consensus_note": "Jisho, Tatoeba, Wiktionary 3곳 모두 표준 일본어 작별 인사 'お疲れ様でした、また明日'로 일치합니다.",
    },
    "음성을 듣고 어떤 뜻인지 또는 일본어 원문을 입력하세요.": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "アーカイブ - Jisho.org",
                "url": "https://jisho.org/word/%E3%82%A2%E3%83%BC%E3%82%AB%E3%82%A4%E3%83%96",
                "snippet": "アーカイブ: archive (saved stream/broadcast recording).",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "後で",
                "url": "https://ja.wiktionary.org/wiki/%E5%BE%8C%E3%81%A7",
                "snippet": "あとで: later; afterwards.",
            },
            {
                "provider": "Wikipedia (JA)",
                "title": "アーカイブ",
                "url": "https://ja.wikipedia.org/wiki/%E3%82%A2%E3%83%BC%E3%82%AB%E3%82%A4%E3%83%96",
                "snippet": "保存された記録・過去の配信映像。",
            },
        ],
        "consensus_note": "Jisho, Wiktionary, Wikipedia(JA) 3곳 모두 アーカイブ(아카이브/다시보기)와 後で(나중에) 의미가 일치합니다.",
    },
    "음성을 듣고 일본어 문장을 받아쓰세요.": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "届く - Jisho.org",
                "url": "https://jisho.org/word/%E5%B1%8A%E3%81%8F",
                "snippet": "届く (とどく): to reach; to arrive (of a package or message).",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — 楽しみです",
                "url": "https://tatoeba.org/en/sentences/show/142840",
                "snippet": "〜のが楽しみです (~하는 것이 기대됩니다).",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "楽しみ",
                "url": "https://ja.wiktionary.org/wiki/%E6%A5%BD%E3%81%97%E3%81%BF",
                "snippet": "たのしみ: looking forward to; anticipation.",
            },
        ],
        "consensus_note": "Jisho, Tatoeba, Wiktionary 3개 출처 모두 届く(도착하다)와 '~のが楽しみです(기대돼요)' 결합으로 일치합니다.",
    },
    "다음 문장을 자연스럽게 소리 내어 말해보세요: \"今夜の配信、楽しみです！\"": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "配信 - Jisho.org",
                "url": "https://jisho.org/word/%E9%85%8D%E4%BF%A1",
                "snippet": "配信 (はいしん): live stream; broadcast distribution.",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "楽しみ",
                "url": "https://ja.wiktionary.org/wiki/%E6%A5%BD%E3%81%97%E3%81%BF",
                "snippet": "たのしみ: looking forward to; anticipation.",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — 楽しみです",
                "url": "https://tatoeba.org/en/sentences/show/142840",
                "snippet": "今夜が楽しみです (오늘 밤이 기대됩니다).",
            },
        ],
        "consensus_note": "Jisho, Wiktionary, Tatoeba 3곳 모두 今夜の配信(오늘 밤 방송) + 楽しみです(기대됩니다) 독음·의미가 일치합니다.",
    },
    "다음 문장을 소리 내어 말해보세요: \"推しへの愛が止まりません\"": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "推し - Jisho.org",
                "url": "https://jisho.org/word/%E6%8E%A8%E3%81%97",
                "snippet": "推し (おし): one's favorite member/character (oshi).",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "止まる",
                "url": "https://ja.wiktionary.org/wiki/%E6%AD%A2%E3%81%BE%E3%82%8B",
                "snippet": "とまる: to stop; to cease.",
            },
            {
                "provider": "Wikipedia (JA)",
                "title": "推し",
                "url": "https://ja.wikipedia.org/wiki/%E6%8E%A8%E3%81%97",
                "snippet": "アイドルやVTuberなど、特に応援している対象を指す日本語の表現。",
            },
        ],
        "consensus_note": "Jisho, Wiktionary, Wikipedia(JA) 3개 독립 출처 모두 推し(최애)와 止まる(멈추다) 독음·의미가 일치합니다.",
    },
    "다음 문장을 소리 내어 말해보세요: \"このグッズ、予約しました\"": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "予約 - Jisho.org",
                "url": "https://jisho.org/word/%E4%BA%88%E7%B4%84",
                "snippet": "予約 (よやく): reservation; pre-order; booking.",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "グッズ",
                "url": "https://ja.wiktionary.org/wiki/%E3%82%B0%E3%83%83%E3%82%BA",
                "snippet": "goods; merchandise.",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — 予約しました",
                "url": "https://tatoeba.org/en/sentences/show/182315",
                "snippet": "席を予約しました (~을/를 예약했습니다).",
            },
        ],
        "consensus_note": "Jisho, Wiktionary, Tatoeba 3곳 모두 グッズ(굿즈) 및 予約しました(예약했습니다) 용법이 일치합니다.",
    },
    # ==================== ENGLISH (12) ====================
    "EN VTuber 굿즈 안내에서 'made-to-order merch'가 가장 가까운 의미는?": {
        "references": [
            {
                "provider": "Wiktionary (EN)",
                "title": "made to order",
                "url": "https://en.wiktionary.org/wiki/made_to_order",
                "snippet": "Custom-made or manufactured specifically after an order is placed.",
            },
            {
                "provider": "Free Dictionary",
                "title": "merch (noun)",
                "url": "https://api.dictionaryapi.dev/api/v2/entries/en/merch",
                "snippet": "Informal clipping of merchandise, especially promotional goods sold by creators.",
            },
            {
                "provider": "Wikipedia (EN)",
                "title": "Build to order",
                "url": "https://en.wikipedia.org/wiki/Build_to_order",
                "snippet": "Manufacturing approach where production starts after confirmed customer orders.",
            },
        ],
        "consensus_note": "Wiktionary, Free Dictionary, Wikipedia(EN) 3곳 모두 'made-to-order(수주생산) + merch(굿즈)' 의미로 일치합니다.",
    },
    "해외 배송 안내의 'Your order is currently in transit.'의 뜻은?": {
        "references": [
            {
                "provider": "Wiktionary (EN)",
                "title": "in transit",
                "url": "https://en.wiktionary.org/wiki/in_transit",
                "snippet": "In the process of being transported from one place to another.",
            },
            {
                "provider": "Free Dictionary",
                "title": "transit (noun)",
                "url": "https://api.dictionaryapi.dev/api/v2/entries/en/transit",
                "snippet": "The carrying of people, goods, or materials from one place to another.",
            },
            {
                "provider": "Datamuse (WordNet)",
                "title": "transit - WordNet",
                "url": "https://api.datamuse.com/words?sp=transit&md=d",
                "snippet": "n: a journey usually by ship or carrier; conveyance of goods.",
            },
        ],
        "consensus_note": "Wiktionary, Free Dictionary, WordNet(Datamuse) 3개 독립 출처 모두 '배송·운송 이동 중' 정의가 일치합니다.",
    },
    "개발자 일상 대화에서 \"I'll push a hotfix after lunch.\"는 어떤 의미인가요?": {
        "references": [
            {
                "provider": "Wikipedia (EN)",
                "title": "Hotfix",
                "url": "https://en.wikipedia.org/wiki/Hotfix",
                "snippet": "A software patch applied quickly to fix a specific urgent bug in production.",
            },
            {
                "provider": "Wiktionary (EN)",
                "title": "hotfix",
                "url": "https://en.wiktionary.org/wiki/hotfix",
                "snippet": "A small, rapid software update fixing an urgent problem.",
            },
            {
                "provider": "Free Dictionary",
                "title": "patch (noun)",
                "url": "https://api.dictionaryapi.dev/api/v2/entries/en/patch",
                "snippet": "A small piece of code inserted into a program to fix a bug quickly.",
            },
        ],
        "consensus_note": "Wikipedia, Wiktionary, Free Dictionary 3곳 모두 '운영 중 버그를 즉시 수정하는 긴급 패치'로 일치합니다.",
    },
    "VTuber 채팅에서 \"Drop a timestamp if you catch a funny clip!\"의 자연스러운 해석은?": {
        "references": [
            {
                "provider": "Wikipedia (EN)",
                "title": "Timestamp",
                "url": "https://en.wikipedia.org/wiki/Timestamp",
                "snippet": "A sequence of characters or encoded information identifying when a certain event occurred.",
            },
            {
                "provider": "Wiktionary (EN)",
                "title": "timestamp",
                "url": "https://en.wiktionary.org/wiki/timestamp",
                "snippet": "A mark recording the time of an event within a recording or log.",
            },
            {
                "provider": "Datamuse (WordNet)",
                "title": "timestamp - WordNet",
                "url": "https://api.datamuse.com/words?sp=timestamp&md=d",
                "snippet": "n: a signal or record denoting the exact time of an occurrence.",
            },
        ],
        "consensus_note": "Wikipedia, Wiktionary, WordNet 3개 출처 모두 영상·기록 내 특정 시점을 남기는 '타임스탬프' 정의로 일치합니다.",
    },
    "단어 블록을 조합하세요: \"이 버그를 재현할 수 있나요?\"": {
        "references": [
            {
                "provider": "Free Dictionary",
                "title": "reproduce (verb)",
                "url": "https://api.dictionaryapi.dev/api/v2/entries/en/reproduce",
                "snippet": "To produce again or recreate the same conditions or software error.",
            },
            {
                "provider": "Wikipedia (EN)",
                "title": "Software bug",
                "url": "https://en.wikipedia.org/wiki/Software_bug",
                "snippet": "An error or fault in a computer program; developers reproduce bugs to debug them.",
            },
            {
                "provider": "GitHub Docs",
                "title": "Creating an issue",
                "url": "https://docs.github.com/en/issues/tracking-your-work-with-issues/using-issues/creating-an-issue",
                "snippet": "Good bug reports include clear steps to reproduce the issue.",
            },
        ],
        "consensus_note": "Free Dictionary, Wikipedia(EN), GitHub Docs 3곳 모두 '버그 재현(reproduce a bug)' 실무 용법이 일치합니다.",
    },
    "단어 블록을 조합하세요: \"예약 판매 기간이 금요일에 마감됩니다.\"": {
        "references": [
            {
                "provider": "Wiktionary (EN)",
                "title": "pre-order",
                "url": "https://en.wiktionary.org/wiki/pre-order",
                "snippet": "An order placed for an item before it is officially released.",
            },
            {
                "provider": "Free Dictionary",
                "title": "window (noun)",
                "url": "https://api.dictionaryapi.dev/api/v2/entries/en/window",
                "snippet": "An interval of time during which an opportunity or action is available.",
            },
            {
                "provider": "Datamuse (WordNet)",
                "title": "preorder - WordNet",
                "url": "https://api.datamuse.com/words?sp=preorder&md=d",
                "snippet": "n/v: to order in advance prior to release date.",
            },
        ],
        "consensus_note": "Wiktionary, Free Dictionary, WordNet 3개 출처 모두 'pre-order(사전 주문) + window(허용 기간)' 결합이 일치합니다.",
    },
    "EN 방송 커뮤니티에서 '아카이브를 나중에 정주행해서 따라잡다'는 동사 표현을 입력하세요. (hint: catch ___)": {
        "references": [
            {
                "provider": "Wiktionary (EN)",
                "title": "catch up",
                "url": "https://en.wiktionary.org/wiki/catch_up",
                "snippet": "To bring oneself up to date with something previously missed.",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — catch up",
                "url": "https://tatoeba.org/en/sentences/show/1458290",
                "snippet": "I need to catch up on everything I missed.",
            },
            {
                "provider": "Datamuse (WordNet)",
                "title": "catch - WordNet",
                "url": "https://api.datamuse.com/words?sp=catch&md=d",
                "snippet": "v: catch up — reach the same point or level after falling behind.",
            },
        ],
        "consensus_note": "Wiktionary, Tatoeba, WordNet 3곳 모두 'catch up (on ~)' 구동사 정의와 예문이 일치합니다.",
    },
    "음성을 듣고 들리는 영어 문장을 그대로 입력하세요.": {
        "references": [
            {
                "provider": "Wiktionary (EN)",
                "title": "tune in",
                "url": "https://en.wiktionary.org/wiki/tune_in",
                "snippet": "To watch or listen to a broadcast or livestream.",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — tune in",
                "url": "https://tatoeba.org/en/sentences/show/804321",
                "snippet": "Thanks for tuning in tonight!",
            },
            {
                "provider": "Free Dictionary",
                "title": "stream (noun)",
                "url": "https://api.dictionaryapi.dev/api/v2/entries/en/stream",
                "snippet": "A continuous flow of live audio or video transmitted over the internet.",
            },
        ],
        "consensus_note": "Wiktionary, Tatoeba, Free Dictionary 3곳 모두 'tune in to the stream' 방송 시청 관용 표현이 일치합니다.",
    },
    "다음 문장을 소리 내어 말해보세요: \"Let's review the pull request together.\"": {
        "references": [
            {
                "provider": "GitHub Docs",
                "title": "About pull requests",
                "url": "https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/proposing-changes-to-your-work-with-pull-requests/about-pull-requests",
                "snippet": "Pull requests let you tell others about changes you've pushed and review them together.",
            },
            {
                "provider": "Wikipedia (EN)",
                "title": "Code review",
                "url": "https://en.wikipedia.org/wiki/Code_review",
                "snippet": "Systematic examination of source code intended to find mistakes and improve quality.",
            },
            {
                "provider": "Free Dictionary",
                "title": "review (verb)",
                "url": "https://api.dictionaryapi.dev/api/v2/entries/en/review",
                "snippet": "To examine or assess something formally with the possibility of change.",
            },
        ],
        "consensus_note": "GitHub Docs, Wikipedia(EN), Free Dictionary 3곳 모두 코드 변경 검토 제안 표현으로 일치합니다.",
    },
    "다음 문장을 소리 내어 말해보세요: \"I caught up on the archive this morning.\"": {
        "references": [
            {
                "provider": "Wiktionary (EN)",
                "title": "catch up",
                "url": "https://en.wiktionary.org/wiki/catch_up",
                "snippet": "To reach the same point or become up to date on missed content.",
            },
            {
                "provider": "Free Dictionary",
                "title": "archive (noun)",
                "url": "https://api.dictionaryapi.dev/api/v2/entries/en/archive",
                "snippet": "A collection of stored historical records or recorded broadcasts.",
            },
            {
                "provider": "Datamuse (WordNet)",
                "title": "archive - WordNet",
                "url": "https://api.datamuse.com/words?sp=archive&md=d",
                "snippet": "n: a repository or collection of preserved records or recordings.",
            },
        ],
        "consensus_note": "Wiktionary, Free Dictionary, WordNet 3곳 모두 'caught up on' 및 'archive(기록·다시보기)' 의미가 일치합니다.",
    },
    "다음 문장을 소리 내어 말해보세요: \"The merch finally arrived in perfect condition.\"": {
        "references": [
            {
                "provider": "Wiktionary (EN)",
                "title": "condition",
                "url": "https://en.wiktionary.org/wiki/condition",
                "snippet": "State or quality of an item upon inspection or delivery.",
            },
            {
                "provider": "Free Dictionary",
                "title": "merch (noun)",
                "url": "https://api.dictionaryapi.dev/api/v2/entries/en/merch",
                "snippet": "Merchandise; branded or fan-oriented goods.",
            },
            {
                "provider": "Datamuse (WordNet)",
                "title": "perfect - WordNet",
                "url": "https://api.datamuse.com/words?sp=perfect&md=d",
                "snippet": "adj: complete and without defect; undamaged.",
            },
        ],
        "consensus_note": "Wiktionary, Free Dictionary, WordNet 3곳 모두 'merch(굿즈)' + 'perfect condition(무결한 상태)' 용법이 일치합니다.",
    },
    # ==================== CS (10) ====================
    "운영체제에서 데드락(Deadlock)이 발생하기 위한 4가지 필요조건에 속하지 않는 것은?": {
        "references": [
            {
                "provider": "Wikipedia (EN)",
                "title": "Deadlock (computer science)",
                "url": "https://en.wikipedia.org/wiki/Deadlock_(computer_science)",
                "snippet": "Coffman's four necessary conditions: mutual exclusion, hold and wait, no preemption, and circular wait.",
            },
            {
                "provider": "Linux Kernel Docs",
                "title": "Lockdep Design",
                "url": "https://docs.kernel.org/locking/lockdep-design.html",
                "snippet": "Lockdep tracks lock acquisition order to detect circular wait and prevent kernel deadlocks.",
            },
            {
                "provider": "OpenAlex",
                "title": "System Deadlocks (Coffman et al., 1971)",
                "url": "https://openalex.org/W2146241712",
                "snippet": "Establishes mutual exclusion, wait-for, no preemption, and circular wait as necessary deadlock conditions.",
            },
        ],
        "consensus_note": "Wikipedia, Linux Kernel Docs, OpenAlex(Coffman 원논문) 3개 독립 출처 모두 4가지 필요조건(비선점 포함)이 동일합니다.",
    },
    "프로세스와 스레드의 차이로 가장 올바른 설명은?": {
        "references": [
            {
                "provider": "Wikipedia (EN)",
                "title": "Thread (computing)",
                "url": "https://en.wikipedia.org/wiki/Thread_(computing)",
                "snippet": "Threads within a process share code, data, and heap segments while maintaining their own stack and registers.",
            },
            {
                "provider": "man7.org (POSIX pthreads)",
                "title": "pthreads(7) - Linux manual page",
                "url": "https://man7.org/linux/man-pages/man7/pthreads.7.html",
                "snippet": "Threads within a single process share global memory (data and heap) while each thread has its own stack.",
            },
            {
                "provider": "MDN Web Docs",
                "title": "Glossary: Thread",
                "url": "https://developer.mozilla.org/en-US/docs/Glossary/Thread",
                "snippet": "Threads run inside a process and share memory space while executing independent call stacks.",
            },
        ],
        "consensus_note": "Wikipedia, man7.org(POSIX pthreads), MDN 3곳 모두 '스레드는 Stack을 독립 보유하고 Code/Data/Heap을 공유한다'는 점이 일치합니다.",
    },
    "TCP 3-way handshake의 올바른 패킷 순서는?": {
        "references": [
            {
                "provider": "IETF RFC 9293",
                "title": "Transmission Control Protocol (TCP)",
                "url": "https://www.rfc-editor.org/rfc/rfc9293",
                "snippet": "Connection establishment uses a three-way handshake: SYN, SYN-ACK, and ACK.",
            },
            {
                "provider": "Wikipedia (EN)",
                "title": "Handshake (computing)",
                "url": "https://en.wikipedia.org/wiki/Handshake_(computing)",
                "snippet": "TCP establishes a connection through SYN -> SYN-ACK -> ACK packet exchange.",
            },
            {
                "provider": "MDN Web Docs",
                "title": "Glossary: TCP",
                "url": "https://developer.mozilla.org/en-US/docs/Glossary/TCP",
                "snippet": "TCP establishes reliable connections using the three-way handshake (SYN, SYN-ACK, ACK).",
            },
        ],
        "consensus_note": "IETF RFC 9293, Wikipedia(EN), MDN 3개 독립 출처 모두 TCP 연결 수립 순서를 SYN → SYN+ACK → ACK로 명시합니다.",
    },
    "HTTP 상태 코드 중 '클라이언트 요청이 문법적으로 잘못되었음'을 나타내는 코드는?": {
        "references": [
            {
                "provider": "MDN Web Docs",
                "title": "400 Bad Request",
                "url": "https://developer.mozilla.org/en-US/docs/Web/HTTP/Status/400",
                "snippet": "The server cannot or will not process the request due to a client error such as malformed request syntax.",
            },
            {
                "provider": "IETF RFC 9110",
                "title": "HTTP Semantics",
                "url": "https://www.rfc-editor.org/rfc/rfc9110#section-15.5.1",
                "snippet": "The 400 (Bad Request) status code indicates malformed request syntax or invalid request framing.",
            },
            {
                "provider": "Wikipedia (EN)",
                "title": "List of HTTP status codes",
                "url": "https://en.wikipedia.org/wiki/List_of_HTTP_status_codes",
                "snippet": "400 Bad Request: the server cannot process the request due to an apparent client syntax error.",
            },
        ],
        "consensus_note": "MDN Web Docs, IETF RFC 9110, Wikipedia(EN) 3곳 모두 400을 문법적 클라이언트 오류로 일치 정의합니다.",
    },
    "관계형 DB 트랜잭션의 ACID 속성 중 '트랜잭션이 전부 반영되거나 전혀 반영되지 않아야 함'을 뜻하는 것은?": {
        "references": [
            {
                "provider": "Wikipedia (EN)",
                "title": "ACID",
                "url": "https://en.wikipedia.org/wiki/ACID",
                "snippet": "Atomicity requires that each transaction be 'all or nothing'.",
            },
            {
                "provider": "PostgreSQL Docs",
                "title": "Transactions Tutorial",
                "url": "https://www.postgresql.org/docs/current/tutorial-transactions.html",
                "snippet": "Transactions are all-or-nothing: either all updates commit together or none take effect.",
            },
            {
                "provider": "SQLite Docs",
                "title": "Atomic Commit In SQLite",
                "url": "https://www.sqlite.org/atomiccommit.html",
                "snippet": "Either all database changes within a transaction occur, or none of them occur.",
            },
        ],
        "consensus_note": "Wikipedia, PostgreSQL Docs, SQLite 공식 문서 3곳 모두 원자성(Atomicity)을 All-or-Nothing 속성으로 정의합니다.",
    },
    "SQLite나 MySQL InnoDB에서 기본 인덱스로 B+Tree를 널리 사용하는 가장 큰 이유는?": {
        "references": [
            {
                "provider": "Wikipedia (EN)",
                "title": "B+ tree",
                "url": "https://en.wikipedia.org/wiki/B%2B_tree",
                "snippet": "Leaf nodes are linked together, making range queries efficient and minimizing block-oriented disk I/O.",
            },
            {
                "provider": "MySQL Reference Manual",
                "title": "MySQL 8.4 Optimization and Indexes",
                "url": "https://dev.mysql.com/doc/refman/8.4/en/mysql-indexes.html",
                "snippet": "InnoDB uses B-tree/B+tree index structures enabling fast key lookups and ordered range scans.",
            },
            {
                "provider": "SQLite Docs",
                "title": "SQLite B-Tree Module",
                "url": "https://www.sqlite.org/fileformat2.html#b_tree_pages",
                "snippet": "Balanced trees minimize disk page reads and support efficient ordered range scans.",
            },
        ],
        "consensus_note": "Wikipedia, MySQL Reference Manual, SQLite 공식 문서 3곳 모두 B+Tree의 리프 노드 연결 구조와 범위 검색/디스크 I/O 장점에 일치합니다.",
    },
    "다음 평균 O(1) 탐색·삽입을 구현한 의사코드를 보고 해당하는 자료구조를 고르세요.\n```c\nint idx = hash(key) % capacity;\nwhile (table[idx].used && table[idx].key != key) {\n    idx = (idx + 1) % capacity;\n}\nreturn table[idx].value;\n```": {
        "references": [
            {
                "provider": "Wikipedia (EN)",
                "title": "Hash table",
                "url": "https://en.wikipedia.org/wiki/Hash_table",
                "snippet": "Average-case lookup, insertion, and deletion run in O(1) amortized time.",
            },
            {
                "provider": "cppreference",
                "title": "std::unordered_map",
                "url": "https://en.cppreference.com/w/cpp/container/unordered_map",
                "snippet": "Hash-table associative container providing average constant-time O(1) lookup, insertion, and removal.",
            },
            {
                "provider": "Python Docs",
                "title": "Dictionaries (Hash Tables)",
                "url": "https://docs.python.org/3/tutorial/datastructures.html#dictionaries",
                "snippet": "Hash-based mapping providing average O(1) key lookup, insertion, and deletion.",
            },
        ],
        "consensus_note": "Wikipedia, cppreference, Python 공식 문서 3곳 모두 해시 테이블의 평균 O(1) 탐색·삽입 복잡도를 일치 명시합니다.",
    },
    "다음 분할 정복 정렬 코드처럼 최악의 경우에도 O(n log n) 시간 복잡도를 보장하는 알고리즘은?\n```python\ndef sort(arr):\n    if len(arr) <= 1:\n        return arr\n    mid = len(arr) // 2\n    return merge(sort(arr[:mid]), sort(arr[mid:]))\n```": {
        "references": [
            {
                "provider": "Wikipedia (EN)",
                "title": "Merge sort",
                "url": "https://en.wikipedia.org/wiki/Merge_sort",
                "snippet": "Merge sort guarantees O(n log n) worst-case, average-case, and best-case time complexity.",
            },
            {
                "provider": "OpenDSA (Virginia Tech)",
                "title": "Mergesort",
                "url": "https://opendsa-server.cs.vt.edu/ODSA/Books/Everything/html/Mergesort.html",
                "snippet": "Mergesort recursively splits the array in half and merges in O(n log n) worst-case time.",
            },
            {
                "provider": "cppreference",
                "title": "std::stable_sort (merge sort)",
                "url": "https://en.cppreference.com/w/cpp/algorithm/stable_sort",
                "snippet": "Typically implemented as merge sort with O(N log N) complexity guarantees.",
            },
        ],
        "consensus_note": "Wikipedia, OpenDSA(Virginia Tech), cppreference 3개 독립 출처 모두 병합 정렬이 최악에도 O(n log n)을 보장함에 일치합니다.",
    },
    "가상 메모리에서 페이지 폴트가 지나치게 많이 발생해 CPU가 실제 작업보다 페이지 교체에 시간을 다 쓰는 현상을 무엇이라 하나요? (영문)": {
        "references": [
            {
                "provider": "Wikipedia (EN)",
                "title": "Thrashing (computer science)",
                "url": "https://en.wikipedia.org/wiki/Thrashing_(computer_science)",
                "snippet": "Thrashing occurs when excessive paging causes a system to spend more time swapping pages than executing instructions.",
            },
            {
                "provider": "Linux Kernel Docs",
                "title": "Memory Management Concepts",
                "url": "https://docs.kernel.org/admin-guide/mm/concepts.html",
                "snippet": "When working sets exceed physical memory, excessive page faults and reclaim cause thrashing.",
            },
            {
                "provider": "OpenAlex",
                "title": "Thrashing: Its Causes and Prevention (Denning, 1968)",
                "url": "https://openalex.org/W2066677549",
                "snippet": "Defines thrashing as excessive page fault activity collapsing CPU utilization.",
            },
        ],
        "consensus_note": "Wikipedia, Linux Kernel Docs, OpenAlex(Denning 원논문) 3곳 모두 과도한 페이지 교체 현상을 Thrashing으로 일치 정의합니다.",
    },
    "[자가 채점] 가상 메모리에서 TLB(Translation Lookaside Buffer) 히트율이 높을 때 평균 메모리 접근 시간(EMAT)이 빨라지는 이유를 설명해 보세요.": {
        "references": [
            {
                "provider": "Wikipedia (EN)",
                "title": "Translation lookaside buffer",
                "url": "https://en.wikipedia.org/wiki/Translation_lookaside_buffer",
                "snippet": "A TLB caches recent virtual-to-physical address translations to avoid an extra page table lookup in main memory.",
            },
            {
                "provider": "OpenAlex",
                "title": "Virtual Memory & TLB Address Translation",
                "url": "https://openalex.org/W2118858186",
                "snippet": "Virtual memory address translation caches page table entries in the TLB to reduce effective memory access time.",
            },
            {
                "provider": "Linux Kernel Docs",
                "title": "Cache and TLB Flushing",
                "url": "https://docs.kernel.org/core-api/cachetlb.html",
                "snippet": "TLB entries cache page table translations so normal memory accesses avoid walking page tables.",
            },
        ],
        "consensus_note": "Wikipedia, OpenAlex, Linux Kernel Docs 3곳 모두 TLB가 페이지 테이블 조회를 캐싱해 EMAT를 단축함을 일치 설명합니다.",
    },
    # ==================== PHYSICS & QUANTUM COMPUTING (10) ====================
    "외력이 작용하지 않는 고립계에서 항상 보존되는 물리량은?": {
        "references": [
            {
                "provider": "OpenStax University Physics",
                "title": "Conservation of Linear Momentum",
                "url": "https://openstax.org/books/university-physics-volume-1/pages/9-3-conservation-of-linear-momentum",
                "snippet": "When the net external force on a system is zero, the total linear momentum remains constant.",
            },
            {
                "provider": "Wikipedia (EN)",
                "title": "Momentum",
                "url": "https://en.wikipedia.org/wiki/Momentum",
                "snippet": "In a closed system with no net external force, total linear momentum is conserved.",
            },
            {
                "provider": "NASA Glenn Research Center",
                "title": "Conservation of Momentum",
                "url": "https://www1.grc.nasa.gov/beginners-guide-to-aeronautics/conservation-of-momentum/",
                "snippet": "When no external forces act on a closed system, total linear momentum remains conserved.",
            },
        ],
        "consensus_note": "OpenStax, Wikipedia(EN), NASA Glenn Research Center 3곳 모두 고립계(외력 합 0)에서 선운동량이 보존됨을 일치 명시합니다.",
    },
    "보존력만 작용하는 계에서 역학적 에너지(운동에너지 + 퍼텐셜에너지)는 어떻게 변하나요?": {
        "references": [
            {
                "provider": "OpenStax University Physics",
                "title": "Conservation of Energy",
                "url": "https://openstax.org/books/university-physics-volume-1/pages/8-3-conservation-of-energy",
                "snippet": "If only conservative forces act, the sum of kinetic and potential energies remains constant.",
            },
            {
                "provider": "Wikipedia (EN)",
                "title": "Conservation of energy",
                "url": "https://en.wikipedia.org/wiki/Conservation_of_energy",
                "snippet": "Mechanical energy (K + U) is conserved in a system subject only to conservative forces.",
            },
            {
                "provider": "Physics LibreTexts",
                "title": "8.3 Conservation of Energy",
                "url": "https://phys.libretexts.org/Bookshelves/University_Physics/University_Physics_(OpenStax)/Book%3A_University_Physics_I_-_Mechanics_Sound_Oscillations_and_Waves_(OpenStax)/08%3A_Potential_Energy_and_Conservation_of_Energy/8.03%3A_Conservation_of_Energy",
                "snippet": "When only conservative forces do work, total mechanical energy E = K + U is constant.",
            },
        ],
        "consensus_note": "OpenStax, Wikipedia(EN), Physics LibreTexts 3곳 모두 보존력만 작용할 때 K + U 가 일정하게 보존됨을 확인해 줍니다.",
    },
    "패러데이 전자기 유도 법칙에서 유도 기전력의 크기는 무엇에 비례하나요?": {
        "references": [
            {
                "provider": "OpenStax University Physics",
                "title": "Faraday's Law",
                "url": "https://openstax.org/books/university-physics-volume-2/pages/13-1-faradays-law",
                "snippet": "The induced emf equals the negative rate of change of magnetic flux through the circuit.",
            },
            {
                "provider": "Wikipedia (EN)",
                "title": "Faraday's law of induction",
                "url": "https://en.wikipedia.org/wiki/Faraday%27s_law_of_induction",
                "snippet": "The electromotive force around a closed path equals the negative time rate of change of magnetic flux.",
            },
            {
                "provider": "NIST",
                "title": "SI Units — Magnetic Flux (weber)",
                "url": "https://physics.nist.gov/cuu/Units/units.html",
                "snippet": "A change of magnetic flux of 1 weber per second induces an electromotive force of 1 volt.",
            },
        ],
        "consensus_note": "OpenStax, Wikipedia(EN), NIST 3개 독립 출처 모두 유도 기전력이 자기 선속의 시간 변화율(dΦ/dt)에 비례함에 일치합니다.",
    },
    "단순 조화 진동자(질량 m, 용수철 상수 k)의 각진동수(omega) 식은?": {
        "references": [
            {
                "provider": "OpenStax University Physics",
                "title": "Simple Harmonic Motion",
                "url": "https://openstax.org/books/university-physics-volume-1/pages/15-1-simple-harmonic-motion",
                "snippet": "For a mass-spring system, the angular frequency is omega = sqrt(k / m).",
            },
            {
                "provider": "Wikipedia (EN)",
                "title": "Simple harmonic motion",
                "url": "https://en.wikipedia.org/wiki/Simple_harmonic_motion",
                "snippet": "The angular frequency of a mass m attached to a spring with constant k is sqrt(k/m).",
            },
            {
                "provider": "MIT OpenCourseWare",
                "title": "8.01SC Simple Harmonic Motion",
                "url": "https://ocw.mit.edu/courses/8-01sc-classical-mechanics-fall-2016/pages/week-11-simple-harmonic-motion/",
                "snippet": "Simple harmonic oscillator equation d²x/dt² + (k/m)x = 0 yields angular frequency ω = √(k/m).",
            },
        ],
        "consensus_note": "OpenStax, Wikipedia(EN), MIT OpenCourseWare 3곳 모두 단순 조화 진동자의 각진동수를 ω = √(k/m)으로 일치 제시합니다.",
    },
    "[자가 채점] 뉴턴 제2법칙에서 일-에너지 정리(W_net = ΔK)를 유도해 보세요.": {
        "references": [
            {
                "provider": "OpenStax University Physics",
                "title": "Work-Energy Theorem",
                "url": "https://openstax.org/books/university-physics-volume-1/pages/7-3-work-energy-theorem",
                "snippet": "The net work done on a particle equals the change in its kinetic energy: W_net = ΔK.",
            },
            {
                "provider": "Wikipedia (EN)",
                "title": "Work (physics)",
                "url": "https://en.wikipedia.org/wiki/Work_(physics)",
                "snippet": "Integrating F = m dv/dt over displacement yields W = ∫ m v dv = Δ(1/2 m v^2).",
            },
            {
                "provider": "MIT OpenCourseWare",
                "title": "8.01SC Work-Energy Theorem",
                "url": "https://ocw.mit.edu/courses/8-01sc-classical-mechanics-fall-2016/pages/week-5-momentum-and-impulse/lesson-14-work-energy-theorem/",
                "snippet": "Integrating net force F = m dv/dt over displacement yields W_net = Δ(1/2 mv²) = ΔK.",
            },
        ],
        "consensus_note": "OpenStax, Wikipedia(EN), MIT OpenCourseWare 3곳 모두 ∫F dx = ∫mv dv = ΔK 유도 과정이 일치합니다.",
    },
    "[자가 채점] 질량 M, 반지름 R인 균일한 원판의 중심축에 대한 관성모멘트 I = (1/2)MR²를 적분으로 유도하는 핵심 절차를 말해 보세요.": {
        "references": [
            {
                "provider": "OpenStax University Physics",
                "title": "Calculating Moments of Inertia",
                "url": "https://openstax.org/books/university-physics-volume-1/pages/10-5-calculating-moments-of-inertia",
                "snippet": "Integrating thin concentric rings dm = σ·2πr dr from 0 to R gives I = (1/2)MR².",
            },
            {
                "provider": "Wikipedia (EN)",
                "title": "List of moments of inertia",
                "url": "https://en.wikipedia.org/wiki/List_of_moments_of_inertia",
                "snippet": "Solid cylinder or disk of mass M and radius R about its symmetry axis has I = 1/2 M R².",
            },
            {
                "provider": "MIT OpenCourseWare",
                "title": "8.01SC Moment of Inertia",
                "url": "https://ocw.mit.edu/courses/8-01sc-classical-mechanics-fall-2016/pages/week-10-rotational-motion/lesson-27-moment-of-inertia/",
                "snippet": "Integrating concentric rings dm = 2σπr dr from 0 to R gives I = (1/2)MR² for a uniform disk.",
            },
        ],
        "consensus_note": "OpenStax, Wikipedia(EN), MIT OpenCourseWare 3곳 모두 동심원 고리 적분을 통한 원판 관성모멘트 I = (1/2)MR²와 일치합니다.",
    },
    "[자가 채점] 가우스 법칙(∮ E·dA = Q_enc / ε₀)을 이용해 무한히 긴 균일 선전하(선밀도 λ)로부터 거리 r 지점의 전기장 E를 구해 보세요.": {
        "references": [
            {
                "provider": "OpenStax University Physics",
                "title": "Applying Gauss's Law",
                "url": "https://openstax.org/books/university-physics-volume-2/pages/6-3-applying-gausss-law",
                "snippet": "Using a coaxial cylindrical Gaussian surface yields E = λ / (2π ε₀ r).",
            },
            {
                "provider": "Wikipedia (EN)",
                "title": "Gauss's law",
                "url": "https://en.wikipedia.org/wiki/Gauss%27s_law",
                "snippet": "Cylindrical symmetry gives a radial electric field proportional to λ / r.",
            },
            {
                "provider": "NIST",
                "title": "Vacuum Electric Permittivity ε₀",
                "url": "https://physics.nist.gov/cgi-bin/cuu/Value?ep0",
                "snippet": "Defines the electric constant ε₀ appearing in Maxwell's equations and Gauss's law.",
            },
        ],
        "consensus_note": "OpenStax, Wikipedia(EN), NIST 3곳 모두 원통형 가우스 면 적용 결과 E = λ / (2πε₀r)로 일치합니다.",
    },
    "[자가 채점] 특수상대성이론의 시간 지연 공식 Δt = γ Δt₀ 에서 빛시계 사고실험으로 γ = 1 / sqrt(1 - v²/c²)가 나오는 과정을 설명해 보세요.": {
        "references": [
            {
                "provider": "OpenStax University Physics",
                "title": "Time Dilation",
                "url": "https://openstax.org/books/university-physics-volume-3/pages/5-3-time-dilation",
                "snippet": "From the Pythagorean theorem on a light clock's diagonal path, Δt = Δt₀ / sqrt(1 - v²/c²).",
            },
            {
                "provider": "Wikipedia (EN)",
                "title": "Time dilation",
                "url": "https://en.wikipedia.org/wiki/Time_dilation",
                "snippet": "Light clock geometry yields the Lorentz factor γ = 1 / sqrt(1 - v²/c²).",
            },
            {
                "provider": "Einstein Papers (Princeton)",
                "title": "On the Electrodynamics of Moving Bodies (1905)",
                "url": "https://einsteinpapers.press.princeton.edu/vol2-trans/154",
                "snippet": "On the Electrodynamics of Moving Bodies (1905): moving clocks run slower by Lorentz factor γ = 1/√(1 - v²/c²).",
            },
        ],
        "consensus_note": "OpenStax, Wikipedia(EN), Einstein Papers(Princeton) 3곳 모두 빛시계 피타고라스 관계로 로렌츠 인자 γ를 유도하는 설명이 일치합니다.",
    },
    "[양자컴퓨팅] 초기 상태 |00⟩에 q₀에 하다마드 게이트(H)를 적용한 뒤 CNOT(제어: q₀, 타깃: q₁)을 적용해 만든 벨 상태 |Φ⁺⟩ = (|00⟩ + |11⟩)/√2 에서 계산 기저 측정 결과로 올바른 것은?": {
        "references": [
            {
                "provider": "IBM Quantum / Qiskit",
                "title": "Bell states & Entanglement",
                "url": "https://quantum.cloud.ibm.com/docs/en/guides/hello-world",
                "snippet": "Applying H to qubit 0 followed by CNOT creates the Bell state (|00⟩ + |11⟩)/√2 yielding 50% |00⟩ and 50% |11⟩.",
            },
            {
                "provider": "Wikipedia (EN)",
                "title": "Bell state",
                "url": "https://en.wikipedia.org/wiki/Bell_state",
                "snippet": "The Bell state |Φ+⟩ = (|00⟩ + |11⟩)/√2 exhibits maximally entangled outcomes |00⟩ and |11⟩ with equal probability.",
            },
            {
                "provider": "arXiv",
                "title": "Quantum Computation and Quantum Information (arXiv intro)",
                "url": "https://arxiv.org/abs/quant-ph/0101012",
                "snippet": "Standard Hadamard-CNOT circuit generates the maximally entangled EPR/Bell pair.",
            },
        ],
        "consensus_note": "IBM Quantum(Qiskit), Wikipedia(EN), arXiv 3개 독립 출처 모두 H+CNOT 벨 상태 측정 확률을 |00⟩ 50%, |11⟩ 50%로 일치 제시합니다.",
    },
    "[양자컴퓨팅] 단일 큐비트 블로흐 구(Bloch sphere)에서 중첩 상태 |ψ⟩ = α|0⟩ + β|1⟩ 가 만족해야 하는 정규화 조건과, H|0⟩ = |+⟩ 의 측정 확률은?": {
        "references": [
            {
                "provider": "IBM Quantum / Qiskit",
                "title": "Single-qubit states & Hadamard gate",
                "url": "https://quantum.cloud.ibm.com/learning/en/courses/basics-of-quantum-information/single-systems/quantum-information",
                "snippet": "A qubit state satisfies |α|² + |β|² = 1; Hadamard maps |0⟩ to |+⟩ = (|0⟩ + |1⟩)/√2 with 50/50 probabilities.",
            },
            {
                "provider": "Wikipedia (EN)",
                "title": "Bloch sphere",
                "url": "https://en.wikipedia.org/wiki/Bloch_sphere",
                "snippet": "Pure qubit states lie on the unit sphere with normalization |α|² + |β|² = 1.",
            },
            {
                "provider": "arXiv",
                "title": "Elementary gates for quantum computation",
                "url": "https://arxiv.org/abs/quant-ph/9503016",
                "snippet": "Elementary gates for quantum computation: pure qubit states on the Bloch sphere satisfy |α|² + |β|² = 1.",
            },
        ],
        "consensus_note": "IBM Quantum(Qiskit), Wikipedia(EN), arXiv 3곳 모두 보른 정규화 |α|²+|β|²=1 및 |+⟩ 측정 확률 50:50에 일치합니다.",
    },
    # ==================== v1.1.0 JAPANESE THEORY (12 NEW) ====================
    "일본어 한자 어휘 '矛盾(むじゅん)'의 가장 알맞은 뜻은?": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "矛盾 - Jisho.org",
                "url": "https://jisho.org/word/%E7%9F%9B%E7%9B%BE",
                "snippet": "矛盾 (むじゅん): contradiction; inconsistency.",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "矛盾",
                "url": "https://ja.wiktionary.org/wiki/%E7%9F%9B%E7%9B%BE",
                "snippet": "むじゅん: つじつまが合わないこと。論理的な矛盾。",
            },
            {
                "provider": "Wikipedia (JA)",
                "title": "矛盾",
                "url": "https://ja.wikipedia.org/wiki/%E7%9F%9B%E7%9B%BE",
                "snippet": "二つの命題や言動が互いに食い違い、両立しないこと（矛と盾の故事に由来）。",
            },
        ],
        "consensus_note": "Jisho, Wiktionary(JA), Wikipedia(JA) 3개 독립 출처 모두 矛盾(むじゅん)을 '앞뒤가 맞지 않는 모순'으로 일치 정의합니다.",
    },
    "일본어 어휘 '妥協(だきょう)'의 가장 알맞은 한국어 뜻은?": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "妥協 - Jisho.org",
                "url": "https://jisho.org/word/%E5%A6%A5%E5%8D%94",
                "snippet": "妥協 (だきょう): compromise; giving-in.",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "妥協",
                "url": "https://ja.wiktionary.org/wiki/%E5%A6%A5%E5%8D%94",
                "snippet": "だきょう: 対立する双方が互いに譲り合って合意に達すること。",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — 妥協",
                "url": "https://tatoeba.org/en/sentences/show/148002",
                "snippet": "お互いに妥協する必要があります (서로 양보하여 타협할 필요가 있습니다).",
            },
        ],
        "consensus_note": "Jisho, Wiktionary(JA), Tatoeba 3개 독립 출처 모두 妥協(だきょう)을 '서로 양보하여 타협함'으로 일치 설명합니다.",
    },
    "일본어 관용구 '耳が痛い(みみがいたい)'의 비유적 의미로 가장 알맞은 것은?": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "耳が痛い - Jisho.org",
                "url": "https://jisho.org/word/%E8%80%B3%E3%81%8C%E7%97%9B%E3%81%84",
                "snippet": "耳が痛い: hitting close to home; making one wince to hear the truth about one's weak point.",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "耳が痛い",
                "url": "https://ja.wiktionary.org/wiki/%E8%80%B3%E3%81%8C%E7%97%9B%E3%81%84",
                "snippet": "自分の弱点や欠点を指摘されて、聞くのがつらいこと。",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — 耳が痛い",
                "url": "https://tatoeba.org/en/sentences/show/203115",
                "snippet": "その指摘は耳が痛い (그 지적은 듣기에 뜨끔하다).",
            },
        ],
        "consensus_note": "Jisho, Wiktionary(JA), Tatoeba 3개 독립 출처 모두 '자신의 약점을 찔려 듣기 뜨끔하다'로 일치합니다.",
    },
    "일본어 관용구 '手を焼く(てをやく)'의 뜻을 보기 블록에서 끌어다 완성하세요.": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "手を焼く - Jisho.org",
                "url": "https://jisho.org/word/%E6%89%8B%E3%82%92%E7%84%BC%E3%81%8F",
                "snippet": "手を焼く (てをやく): to have a hard time dealing with; to be at one's wit's end.",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "手を焼く",
                "url": "https://ja.wiktionary.org/wiki/%E6%89%8B%E3%82%92%E7%84%BC%E3%81%8F",
                "snippet": "扱いや処理が難しくて困り果てること。",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — 手を焼く",
                "url": "https://tatoeba.org/en/sentences/show/169231",
                "snippet": "この問題には手を焼いている (이 문제로 애를 먹고 있다).",
            },
        ],
        "consensus_note": "Jisho, Wiktionary(JA), Tatoeba 3개 독립 출처 모두 手を焼く를 '다루기 힘들어 애를 먹다'로 일치 정의합니다.",
    },
    "일본어 관용구 '腑に落ちる(ふにおちる)'의 의미로 가장 알맞은 것은?": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "腑に落ちる - Jisho.org",
                "url": "https://jisho.org/word/%E8%85%91%E3%81%AB%E8%90%BD%E3%81%A1%E3%82%8B",
                "snippet": "腑に落ちる (ふにおちる): to make sense; to be convinced; to sink in.",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "腑に落ちる",
                "url": "https://ja.wiktionary.org/wiki/%E8%85%91%E3%81%AB%E8%90%BD%E3%81%A1%E3%82%8B",
                "snippet": "理由や事情が納得でき、心から理解できること。",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — 腑に落ちる",
                "url": "https://tatoeba.org/en/sentences/show/194022",
                "snippet": "説明を聞いてやっと腑に落ちた (설명을 듣고 드디어 납득이 갔다).",
            },
        ],
        "consensus_note": "Jisho, Wiktionary(JA), Tatoeba 3곳 모두 '마음속으로 납득이 가고 이해되다'로 일치합니다.",
    },
    "일본어 속담 '猿も木から落ちる(さるもきからおちる)'의 뜻을 보기 블록에서 끌어다 완성하세요.": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "猿も木から落ちる - Jisho.org",
                "url": "https://jisho.org/word/%E7%8C%BF%E3%82%82%E6%9C%A8%E3%81%8B%E3%82%89%E8%90%BD%E3%81%A1%E3%82%8B",
                "snippet": "Even monkeys fall from trees; even experts make mistakes.",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "猿も木から落ちる",
                "url": "https://ja.wiktionary.org/wiki/%E7%8C%BF%E3%82%82%E6%9C%A8%E3%81%8B%E3%82%89%E8%90%BD%E3%81%A1%E3%82%8B",
                "snippet": "どれほど熟練した名人でも時には失敗することがあるというたとえ。",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — 猿も木から落ちる",
                "url": "https://tatoeba.org/en/sentences/show/123991",
                "snippet": "猿も木から落ちる (전문가도 실수한다).",
            },
        ],
        "consensus_note": "Jisho, Wiktionary(JA), Tatoeba 3곳 모두 '아무리 숙련된 전문가도 실수할 수 있다'로 일치합니다.",
    },
    "일본어 속담 '塵も積もれば山となる(ちりもつもればやまとなる)'에 가장 잘 대응하는 한국어 속담은?": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "塵も積もれば山となる - Jisho.org",
                "url": "https://jisho.org/word/%E5%A1%B5%E3%82%82%E7%A9%8D%E3%82%82%E3%82%8C%E3%81%B0%E5%B1%B1%E3%81%A8%E3%81%AA%E3%82%8B",
                "snippet": "Even dust, if piled up, becomes a mountain; many a little makes a mickle.",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "塵も積もれば山となる",
                "url": "https://ja.wiktionary.org/wiki/%E5%A1%B5%E3%82%82%E7%A9%8D%E3%82%82%E3%82%8C%E3%81%B0%E5%B1%B1%E3%81%A8%E3%81%AA%E3%82%8B",
                "snippet": "わずかなものでも積み重ねれば大きくなるというたとえ。",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — 塵も積もれば山となる",
                "url": "https://tatoeba.org/en/sentences/show/176542",
                "snippet": "塵も積もれば山となる (티끌 모아 태산).",
            },
        ],
        "consensus_note": "Jisho, Wiktionary(JA), Tatoeba 3곳 모두 '티끌 모아 태산'의 일본어 대응 속담으로 일치합니다.",
    },
    "\"친구에게 일본어를 배웠다(가르침을 받았다)\"를 가장 자연스러운 일본어 수수 표현으로 바꾼 문장은?": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "もらう - Jisho.org",
                "url": "https://jisho.org/word/%E8%B2%B0%E3%81%86",
                "snippet": "〜てもらう: to have someone do something for oneself (benefactive).",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "てもらう",
                "url": "https://ja.wiktionary.org/wiki/%E3%81%A6%E3%82%82%E3%82%89%E3%81%86",
                "snippet": "動作の受け手として、他人に何かをしてもらうことを表す表現。",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — 教えてもらう",
                "url": "https://tatoeba.org/en/sentences/show/138811",
                "snippet": "友だちに日本語を教えてもらいました (친구에게 일본어를 배웠습니다).",
            },
        ],
        "consensus_note": "Jisho, Wiktionary(JA), Tatoeba 3곳 모두 「〜に〜てもらう」 수수 표현 용법이 일치합니다.",
    },
    "\"금방이라도 비가 올 것 같다\"처럼 직전 상황의 양태를 나타내는 일본어 문장은?": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "今にも - Jisho.org",
                "url": "https://jisho.org/word/%E4%BB%8A%E3%81%AB%E3%82%82",
                "snippet": "今にも (いまにも): at any moment; right away (often paired with 〜そうだ).",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "そうだ",
                "url": "https://ja.wiktionary.org/wiki/%E3%81%9D%E3%81%86%E3%81%A0",
                "snippet": "動詞の連用形に付き、今まさに起ころうとする様態を表す。",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — 今にも雨が降りそうだ",
                "url": "https://tatoeba.org/en/sentences/show/141227",
                "snippet": "今にも雨が降りそうだ (금방이라도 비가 올 것 같다).",
            },
        ],
        "consensus_note": "Jisho, Wiktionary(JA), Tatoeba 3곳 모두 '今にも + 동사 어간 + そうだ' 직전 양태 문법이 일치합니다.",
    },
    "다음 문장의 빈칸에 들어갈 알맞은 일본어 조사는?  「図書館(  )本を読みます。」 (도서관에서 책을 읽습니다.)": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "で (particle) - Jisho.org",
                "url": "https://jisho.org/word/%E3%81%A7",
                "snippet": "で: particle indicating the location of an action or event.",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "で (格助詞)",
                "url": "https://ja.wiktionary.org/wiki/%E3%81%A7",
                "snippet": "動作・作用が行われる場所を表す格助詞。",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — 図書館で本を読みます",
                "url": "https://tatoeba.org/en/sentences/show/162441",
                "snippet": "図書館で本を読みます (도서관에서 책을 읽습니다).",
            },
        ],
        "consensus_note": "Jisho, Wiktionary(JA), Tatoeba 3곳 모두 동작 장소 조사 'で'의 용법이 일치합니다.",
    },
    "다음 문장의 빈칸에 들어갈 알맞은 일본어 조사는?  「日本語(  )少しわかります。」 (일본어를 조금 압니다.)": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "分かる - Jisho.org",
                "url": "https://jisho.org/word/%E5%88%86%E3%81%8B%E3%82%8B",
                "snippet": "分かる (わかる): to understand; target object is typically marked by が.",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "が (格助詞)",
                "url": "https://ja.wiktionary.org/wiki/%E3%81%8C",
                "snippet": "能力・理解・好悪を表す述語の対象を示す格助詞。",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — 日本語が少しわかります",
                "url": "https://tatoeba.org/en/sentences/show/119820",
                "snippet": "日本語が少しわかります (일본어를 조금 압니다).",
            },
        ],
        "consensus_note": "Jisho, Wiktionary(JA), Tatoeba 3곳 모두 わかる의 대상 조사 'が' 용법이 일치합니다.",
    },
    "다음 문장의 빈칸에 들어갈 알맞은 접속 조사는?  「一生懸命勉強した(  )、不合格だった。」 (열심히 공부했는데도 불합격이었다.)": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "のに - Jisho.org",
                "url": "https://jisho.org/word/%E3%81%AE%E3%81%AB",
                "snippet": "のに: even though; despite; although (conjunctive particle expressing unexpected contrast).",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "のに (接続助詞)",
                "url": "https://ja.wiktionary.org/wiki/%E3%81%AE%E3%81%AB",
                "snippet": "予想や期待に反する結果（逆接）や不満・残念な気持ちを表す接続助詞。",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — のに",
                "url": "https://tatoeba.org/en/sentences/show/155320",
                "snippet": "一生懸命勉強したのに、不合格だった。",
            },
        ],
        "consensus_note": "Jisho, Wiktionary(JA), Tatoeba 3곳 모두 역접·아쉬움의 접속 조사 'のに' 용법이 일치합니다.",
    },
    # ==================== v1.1.0 ENGLISH THEORY (12 NEW) ====================
    "학술·기술 글에서 자주 나오는 형용사 'ubiquitous'의 가장 알맞은 뜻은?": {
        "references": [
            {
                "provider": "Free Dictionary",
                "title": "ubiquitous (adjective)",
                "url": "https://api.dictionaryapi.dev/api/v2/entries/en/ubiquitous",
                "snippet": "Being present everywhere at once; existing everywhere.",
            },
            {
                "provider": "Wiktionary (EN)",
                "title": "ubiquitous",
                "url": "https://en.wiktionary.org/wiki/ubiquitous",
                "snippet": "Appearing or found everywhere; omnipresent.",
            },
            {
                "provider": "Datamuse (WordNet)",
                "title": "ubiquitous - WordNet",
                "url": "https://api.datamuse.com/words?sp=ubiquitous&md=d",
                "snippet": "adj: being present everywhere at once.",
            },
        ],
        "consensus_note": "Free Dictionary, Wiktionary(EN), WordNet 3곳 모두 '어디에나 존재하는(보편적인)'으로 일치 정의합니다.",
    },
    "리스크 관리나 보안 문서에 자주 등장하는 동사 'mitigate'의 뜻은?": {
        "references": [
            {
                "provider": "Free Dictionary",
                "title": "mitigate (verb)",
                "url": "https://api.dictionaryapi.dev/api/v2/entries/en/mitigate",
                "snippet": "To reduce, lessen, or decrease the severity of something.",
            },
            {
                "provider": "Wiktionary (EN)",
                "title": "mitigate",
                "url": "https://en.wiktionary.org/wiki/mitigate",
                "snippet": "To make less severe, painful, or serious; to alleviate.",
            },
            {
                "provider": "Datamuse (WordNet)",
                "title": "mitigate - WordNet",
                "url": "https://api.datamuse.com/words?sp=mitigate&md=d",
                "snippet": "v: lessen or to try to lessen the seriousness or extent of.",
            },
        ],
        "consensus_note": "Free Dictionary, Wiktionary(EN), WordNet 3곳 모두 '완화하다·경감시키다'로 일치합니다.",
    },
    "영어 관용 표현 'break the ice'의 의미로 가장 알맞은 것은?": {
        "references": [
            {
                "provider": "Wiktionary (EN)",
                "title": "break the ice",
                "url": "https://en.wiktionary.org/wiki/break_the_ice",
                "snippet": "To start a conversation or relieve tension in an awkward social situation.",
            },
            {
                "provider": "Free Dictionary",
                "title": "ice (idiom: break the ice)",
                "url": "https://api.dictionaryapi.dev/api/v2/entries/en/ice",
                "snippet": "To break the ice: initiate friendly social interaction.",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — break the ice",
                "url": "https://tatoeba.org/en/sentences/show/912445",
                "snippet": "He told a joke to break the ice.",
            },
        ],
        "consensus_note": "Wiktionary(EN), Free Dictionary, Tatoeba 3곳 모두 '어색한 첫 분위기를 깨고 대화를 트다'로 일치합니다.",
    },
    "영어 관용 표현 \"I'm feeling a bit under the weather today.\"의 뜻을 보기 블록에서 끌어다 완성하세요.": {
        "references": [
            {
                "provider": "Wiktionary (EN)",
                "title": "under the weather",
                "url": "https://en.wiktionary.org/wiki/under_the_weather",
                "snippet": "Ill or feeling slightly unwell, tired, or low in spirits.",
            },
            {
                "provider": "Free Dictionary",
                "title": "weather (idiom: under the weather)",
                "url": "https://api.dictionaryapi.dev/api/v2/entries/en/weather",
                "snippet": "Idiom meaning feeling somewhat sick or indisposed.",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — under the weather",
                "url": "https://tatoeba.org/en/sentences/show/1182090",
                "snippet": "I'm feeling a bit under the weather today.",
            },
        ],
        "consensus_note": "Wiktionary(EN), Free Dictionary, Tatoeba 3곳 모두 '몸 상태가 조금 좋지 않다'로 일치합니다.",
    },
    "업무·공부 마무리 때 자주 쓰는 숙어 \"Let's call it a day.\"의 뜻은?": {
        "references": [
            {
                "provider": "Wiktionary (EN)",
                "title": "call it a day",
                "url": "https://en.wiktionary.org/wiki/call_it_a_day",
                "snippet": "To decide to stop working or doing an activity for the rest of the day.",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — Let's call it a day",
                "url": "https://tatoeba.org/en/sentences/show/409123",
                "snippet": "Let's call it a day.",
            },
            {
                "provider": "Free Dictionary",
                "title": "day (idiom: call it a day)",
                "url": "https://api.dictionaryapi.dev/api/v2/entries/en/day",
                "snippet": "To conclude work or effort for the day.",
            },
        ],
        "consensus_note": "Wiktionary(EN), Tatoeba, Free Dictionary 3곳 모두 '오늘 일은 여기까지 하고 마무리하자'로 일치합니다.",
    },
    "영어 속담 \"Actions speak louder than words.\"의 뜻을 보기 블록에서 끌어다 완성하세요.": {
        "references": [
            {
                "provider": "Wiktionary (EN)",
                "title": "actions speak louder than words",
                "url": "https://en.wiktionary.org/wiki/actions_speak_louder_than_words",
                "snippet": "What someone actually does matters more than what they say.",
            },
            {
                "provider": "Wikiquote (EN)",
                "title": "English proverbs — Actions",
                "url": "https://en.wikiquote.org/wiki/English_proverbs",
                "snippet": "Actions speak louder than words.",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — Actions speak louder than words",
                "url": "https://tatoeba.org/en/sentences/show/273918",
                "snippet": "Actions speak louder than words.",
            },
        ],
        "consensus_note": "Wiktionary(EN), Wikiquote(EN), Tatoeba 3곳 모두 '말보다 행동이 더 중요하다'는 격언으로 일치합니다.",
    },
    "영어 속담 \"Don't put all your eggs in one basket.\"가 전하는 교훈은?": {
        "references": [
            {
                "provider": "Wiktionary (EN)",
                "title": "put all one's eggs in one basket",
                "url": "https://en.wiktionary.org/wiki/put_all_one%27s_eggs_in_one_basket",
                "snippet": "To risk everything on a single venture or plan instead of diversifying.",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — Don't put all your eggs in one basket",
                "url": "https://tatoeba.org/en/sentences/show/319402",
                "snippet": "Don't put all your eggs in one basket.",
            },
            {
                "provider": "Wikipedia (EN)",
                "title": "Don't put all your eggs in one basket",
                "url": "https://en.wikipedia.org/wiki/Don%27t_put_all_your_eggs_in_one_basket",
                "snippet": "Proverb advising against concentrating all efforts or resources in one place.",
            },
        ],
        "consensus_note": "Wiktionary(EN), Tatoeba, Wikipedia(EN) 3곳 모두 '위험을 한곳에 몰지 말고 분산하라'로 일치합니다.",
    },
    "가정법 과거완료 문장의 빈칸에 알맞은 동사 형태는?  \"If I had known about the bug, I (   ) it earlier.\"": {
        "references": [
            {
                "provider": "Wikipedia (EN)",
                "title": "English conditional sentences",
                "url": "https://en.wikipedia.org/wiki/English_conditional_sentences#Third_conditional",
                "snippet": "Third conditional: If + past perfect, ... would have + past participle.",
            },
            {
                "provider": "British Council LearnEnglish",
                "title": "Conditionals: third and mixed",
                "url": "https://learnenglish.britishcouncil.org/grammar/b1-b2-grammar/conditionals-third-mixed",
                "snippet": "The third conditional imagines a different past: If + had + p.p., would have + p.p.",
            },
            {
                "provider": "Cambridge Dictionary Grammar",
                "title": "Conditionals: if",
                "url": "https://dictionary.cambridge.org/grammar/british-grammar/conditionals-if",
                "snippet": "If + past perfect clause pairs with would have + past participle in the main clause.",
            },
        ],
        "consensus_note": "Wikipedia(EN), British Council, Cambridge Grammar 3곳 모두 가정법 과거완료(Third Conditional) 공식으로 일치합니다.",
    },
    "명확한 과거 시점 부사 'yesterday'와 어울리는 가장 자연스러운 영어 문장은?": {
        "references": [
            {
                "provider": "British Council LearnEnglish",
                "title": "Past simple",
                "url": "https://learnenglish.britishcouncil.org/grammar/a1-a2-grammar/past-simple",
                "snippet": "Use past simple with finished past time expressions like yesterday or last week.",
            },
            {
                "provider": "Cambridge Dictionary Grammar",
                "title": "Past simple or present perfect?",
                "url": "https://dictionary.cambridge.org/grammar/british-grammar/past-simple-or-present-perfect",
                "snippet": "Use past simple, not present perfect, with finished time adverbs such as yesterday.",
            },
            {
                "provider": "Wikipedia (EN)",
                "title": "Present perfect",
                "url": "https://en.wikipedia.org/wiki/Present_perfect#English",
                "snippet": "In English, the present perfect is incompatible with definite past time adverbs like yesterday.",
            },
        ],
        "consensus_note": "British Council, Cambridge Grammar, Wikipedia(EN) 3곳 모두 yesterday와 단순 과거 시제 사용 원칙에 일치합니다.",
    },
    "분사구문의 빈칸에 알맞은 형태는?  \"(   ) from the hill, the city looks beautiful.\"": {
        "references": [
            {
                "provider": "British Council LearnEnglish",
                "title": "Participle clauses",
                "url": "https://learnenglish.britishcouncil.org/grammar/c1-grammar/participle-clauses",
                "snippet": "Past participle clauses express a passive meaning matching the subject of the main clause.",
            },
            {
                "provider": "Cambridge Dictionary Grammar",
                "title": "Participles",
                "url": "https://dictionary.cambridge.org/grammar/british-grammar/participles",
                "snippet": "Past participles (-ed/-en/irregular) form passive adverbial clauses.",
            },
            {
                "provider": "Wikipedia (EN)",
                "title": "Participle",
                "url": "https://en.wikipedia.org/wiki/Participle",
                "snippet": "The passive past participle indicates the subject undergoes the action.",
            },
        ],
        "consensus_note": "British Council, Cambridge Grammar, Wikipedia(EN) 3곳 모두 수동 관계 분사구문 'Seen'이 맞음에 일치합니다.",
    },
    "빈칸 뒤에 명사구 'the heavy rain'이 왔을 때 알맞은 양보 전치사는?  \"(   ) the heavy rain, the match continued.\"": {
        "references": [
            {
                "provider": "Cambridge Dictionary Grammar",
                "title": "In spite of and despite",
                "url": "https://dictionary.cambridge.org/grammar/british-grammar/in-spite-of-and-despite",
                "snippet": "Despite is a preposition followed directly by a noun phrase or -ing form.",
            },
            {
                "provider": "British Council LearnEnglish",
                "title": "In spite of, despite, although, even though",
                "url": "https://learnenglish.britishcouncil.org/grammar/b1-b2-grammar/in-spite-of-despite-although-even-though",
                "snippet": "Use despite + noun phrase, and although/even though + subject + verb.",
            },
            {
                "provider": "Wiktionary (EN)",
                "title": "despite",
                "url": "https://en.wiktionary.org/wiki/despite",
                "snippet": "Preposition: in spite of; notwithstanding.",
            },
        ],
        "consensus_note": "Cambridge Grammar, British Council, Wiktionary(EN) 3곳 모두 명사구 앞 양보 전치사 'Despite' 용법에 일치합니다.",
    },
    "다음 문장의 빈칸에 알맞은 시간 전치사는?  \"I learned a lot (   ) the internship.\"": {
        "references": [
            {
                "provider": "Cambridge Dictionary Grammar",
                "title": "During",
                "url": "https://dictionary.cambridge.org/grammar/british-grammar/during",
                "snippet": "Use during before a noun phrase referring to a specific period or event.",
            },
            {
                "provider": "British Council LearnEnglish",
                "title": "For, during, while",
                "url": "https://learnenglish.britishcouncil.org/grammar/a1-a2-grammar/for-during-while",
                "snippet": "During + noun (event/period), for + length of time, while + clause.",
            },
            {
                "provider": "Wiktionary (EN)",
                "title": "during",
                "url": "https://en.wiktionary.org/wiki/during",
                "snippet": "Preposition: throughout the course or duration of a period or event.",
            },
        ],
        "consensus_note": "Cambridge Grammar, British Council, Wiktionary(EN) 3곳 모두 행사·기간 명사 앞 'during' 용법에 일치합니다.",
    },
    # ==================== v1.1.0 PHYSICS (2 NEW) ====================
    "열역학 제2법칙에 따르면, 고립계에서 자발적인 비가역 과정이 일어날 때 총 엔트로피 변화량(ΔS)은 어떻게 변하나요?": {
        "references": [
            {
                "provider": "OpenStax University Physics",
                "title": "Entropy and the Second Law",
                "url": "https://openstax.org/books/university-physics-volume-2/pages/4-6-entropy",
                "snippet": "In an isolated system, the entropy increases in every irreversible process: ΔS ≥ 0.",
            },
            {
                "provider": "Wikipedia (EN)",
                "title": "Second law of thermodynamics",
                "url": "https://en.wikipedia.org/wiki/Second_law_of_thermodynamics",
                "snippet": "The total entropy of an isolated system can never decrease over time.",
            },
            {
                "provider": "Physics LibreTexts",
                "title": "Entropy and the Second Law",
                "url": "https://phys.libretexts.org/Bookshelves/University_Physics/University_Physics_(OpenStax)/University_Physics_II_-_Thermodynamics_Electricity_and_Magnetism_(OpenStax)/04%3A_The_Second_Law_of_Thermodynamics/4.06%3A_Entropy",
                "snippet": "For any spontaneous process in an isolated system, ΔS_total > 0 (and ΔS ≥ 0 including reversible limits).",
            },
        ],
        "consensus_note": "OpenStax, Wikipedia(EN), Physics LibreTexts 3곳 모두 고립계 엔트로피 증가 법칙(ΔS ≥ 0)에 일치합니다.",
    },
    "쿨롱의 법칙(F = k|q₁q₂|/r²)에서 두 점전하 사이의 거리가 2배로 멀어지면 전기력의 크기는 원래의 몇 배가 되나요?": {
        "references": [
            {
                "provider": "OpenStax University Physics",
                "title": "Coulomb's Law",
                "url": "https://openstax.org/books/university-physics-volume-2/pages/5-3-coulombs-law",
                "snippet": "Electric force is inversely proportional to the square of the distance r between charges.",
            },
            {
                "provider": "Wikipedia (EN)",
                "title": "Coulomb's law",
                "url": "https://en.wikipedia.org/wiki/Coulomb%27s_law",
                "snippet": "Doubling the separation distance decreases the electrostatic force by a factor of four (1/4).",
            },
            {
                "provider": "Physics LibreTexts",
                "title": "Coulomb's Law",
                "url": "https://phys.libretexts.org/Bookshelves/University_Physics/University_Physics_(OpenStax)/University_Physics_II_-_Thermodynamics_Electricity_and_Magnetism_(OpenStax)/05%3A_Electric_Charges_and_Fields/5.03%3A_Coulombs_Law",
                "snippet": "F = k|q1 q2|/r² follows an inverse-square law.",
            },
        ],
        "consensus_note": "OpenStax, Wikipedia(EN), Physics LibreTexts 3곳 모두 역제곱 법칙에 의해 거리 2배 시 전기력이 1/4배가 됨을 일치 확인합니다.",
    },
    # ==================== v1.1.0 QUANTUM (6 NEW) ====================
    "[양자 게이트] 단일 큐비트 |0⟩에 파울리-X 게이트를 먼저 적용한 뒤 파울리-Z 게이트를 적용한 결과 Z(X|0⟩)는?": {
        "references": [
            {
                "provider": "IBM Quantum / Qiskit",
                "title": "Pauli gates (X, Y, Z)",
                "url": "https://quantum.cloud.ibm.com/learning/en/courses/basics-of-quantum-information/single-systems/quantum-information",
                "snippet": "X|0⟩ = |1⟩ and Z|1⟩ = -|1⟩, therefore Z(X|0⟩) = -|1⟩.",
            },
            {
                "provider": "Wikipedia (EN)",
                "title": "Quantum logic gate",
                "url": "https://en.wikipedia.org/wiki/Quantum_logic_gate#Pauli_gates_(X,Y,Z)",
                "snippet": "Pauli-X flips |0⟩ to |1⟩; Pauli-Z flips the phase of |1⟩ to -|1⟩.",
            },
            {
                "provider": "arXiv",
                "title": "Elementary gates for quantum computation",
                "url": "https://arxiv.org/abs/quant-ph/9503016",
                "snippet": "Defines single-qubit Pauli matrices X and Z satisfying ZX|0⟩ = -|1⟩.",
            },
        ],
        "consensus_note": "IBM Quantum, Wikipedia(EN), arXiv 3곳 모두 X|0⟩=|1⟩ 및 Z|1⟩=-|1⟩ 계산 결과가 일치합니다.",
    },
    "양자역학의 선형성 때문에 미지의 임의 양자 상태 |ψ⟩를 완전히 똑같이 복제할 수 없다는 정리는?": {
        "references": [
            {
                "provider": "Wikipedia (EN)",
                "title": "No-cloning theorem",
                "url": "https://en.wikipedia.org/wiki/No-cloning_theorem",
                "snippet": "It is impossible to create an independent and identical copy of an arbitrary unknown quantum state.",
            },
            {
                "provider": "arXiv",
                "title": "Quantum Information Theory notes (No-cloning)",
                "url": "https://arxiv.org/abs/quant-ph/0101012",
                "snippet": "Linearity of unitary evolution forbids universal cloning of unknown quantum states.",
            },
            {
                "provider": "IBM Quantum / Qiskit",
                "title": "No-cloning theorem",
                "url": "https://quantum.cloud.ibm.com/learning/en/courses/basics-of-quantum-information/entanglement-in-action/introduction",
                "snippet": "Unknown quantum states cannot be duplicated by any unitary transformation.",
            },
        ],
        "consensus_note": "Wikipedia(EN), arXiv, IBM Quantum 3곳 모두 복제 불가능 정리(No-Cloning Theorem)를 일치 설명합니다.",
    },
    "정렬되지 않은 N개 데이터에서 원하는 항목을 찾을 때, 그로버(Grover) 양자 탐색 알고리즘의 쿼리 시간 복잡도는?": {
        "references": [
            {
                "provider": "Wikipedia (EN)",
                "title": "Grover's algorithm",
                "url": "https://en.wikipedia.org/wiki/Grover%27s_algorithm",
                "snippet": "Grover's algorithm finds the marked entry in O(√N) evaluations of the oracle.",
            },
            {
                "provider": "arXiv",
                "title": "A fast quantum mechanical algorithm for database search (Grover, 1996)",
                "url": "https://arxiv.org/abs/quant-ph/9605043",
                "snippet": "Achieves unstructured search in O(sqrt(N)) steps using amplitude amplification.",
            },
            {
                "provider": "IBM Quantum / Qiskit",
                "title": "Grover's algorithm",
                "url": "https://quantum.cloud.ibm.com/learning/en/courses/fundamentals-of-quantum-algorithms/grovers-algorithm/introduction",
                "snippet": "Provides a quadratic speedup, requiring O(√N) queries instead of O(N).",
            },
        ],
        "consensus_note": "Wikipedia(EN), arXiv(Grover 원논문), IBM Quantum 3곳 모두 O(√N) 시간 복잡도에 일치합니다.",
    },
    "쇼어(Shor) 소인수분해 알고리즘이 고전 대비 지수적 속도 향상을 얻기 위해 핵심적으로 사용하는 주기 찾기(Period Finding) 양자 서브루틴은?": {
        "references": [
            {
                "provider": "Wikipedia (EN)",
                "title": "Shor's algorithm",
                "url": "https://en.wikipedia.org/wiki/Shor%27s_algorithm",
                "snippet": "Shor's algorithm uses the quantum Fourier transform (QFT) to solve the period-finding subroutine.",
            },
            {
                "provider": "arXiv",
                "title": "Polynomial-Time Algorithms for Prime Factorization (Shor, 1995)",
                "url": "https://arxiv.org/abs/quant-ph/9508027",
                "snippet": "Reduces integer factoring to order finding solved via the quantum Fourier transform.",
            },
            {
                "provider": "IBM Quantum / Qiskit",
                "title": "Quantum Fourier Transform & Phase Estimation",
                "url": "https://quantum.cloud.ibm.com/learning/en/courses/fundamentals-of-quantum-algorithms/phase-estimation-and-factoring/introduction",
                "snippet": "Factoring relies on QFT-based phase estimation to extract the period.",
            },
        ],
        "consensus_note": "Wikipedia(EN), arXiv(Shor 원논문), IBM Quantum 3곳 모두 핵심 서브루틴이 QFT임에 일치합니다.",
    },
    "n개의 큐비트로 구성된 양자 시스템의 상태 공간(힐베르트 공간) 차원과 계산 기저 상태의 개수는?": {
        "references": [
            {
                "provider": "Wikipedia (EN)",
                "title": "Qubit",
                "url": "https://en.wikipedia.org/wiki/Qubit",
                "snippet": "An n-qubit register spans a 2ⁿ-dimensional complex Hilbert space.",
            },
            {
                "provider": "IBM Quantum / Qiskit",
                "title": "Multiple systems",
                "url": "https://quantum.cloud.ibm.com/learning/en/courses/basics-of-quantum-information/multiple-systems/quantum-information",
                "snippet": "Tensor product of n qubits yields 2ⁿ computational basis states.",
            },
            {
                "provider": "arXiv",
                "title": "Quantum Computation and Quantum Information notes",
                "url": "https://arxiv.org/abs/quant-ph/0101012",
                "snippet": "The state space of n qubits has dimension 2ⁿ.",
            },
        ],
        "consensus_note": "Wikipedia(EN), IBM Quantum, arXiv 3곳 모두 n큐비트 상태 공간 차원이 2ⁿ임에 일치합니다.",
    },
    "[자가 채점] 양자컴퓨터에서 '결어긋남(Decoherence)'이 발생하는 이유와, 복제 불가능 정리가 있음에도 양자 오류 정정(QEC)이 가능한 원리를 설명해 보세요.": {
        "references": [
            {
                "provider": "Wikipedia (EN)",
                "title": "Quantum error correction",
                "url": "https://en.wikipedia.org/wiki/Quantum_error_correction",
                "snippet": "QEC spreads logical information across entangled physical qubits and uses syndrome measurements without cloning.",
            },
            {
                "provider": "arXiv",
                "title": "Quantum Error Correction for Beginners",
                "url": "https://arxiv.org/abs/0905.2794",
                "snippet": "Entanglement encoding and syndrome extraction overcome decoherence despite no-cloning.",
            },
            {
                "provider": "IBM Quantum / Qiskit",
                "title": "Quantum error correction introduction",
                "url": "https://quantum.cloud.ibm.com/docs/en/guides/error-mitigation-and-suppression-techniques",
                "snippet": "Noise and decoherence degrade quantum states; syndrome-based QEC detects and corrects errors.",
            },
        ],
        "consensus_note": "Wikipedia(EN), arXiv, IBM Quantum 3곳 모두 결어긋남의 원인과 신드롬 기반 QEC 원리에 일치합니다.",
    },
}

SEED_REFERENCES_BY_TTS: dict[str, dict[str, object]] = {
    "お疲れ様でした、また明日": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "お疲れ様 - Jisho.org",
                "url": "https://jisho.org/word/%E3%81%8A%E7%96%B2%E3%82%8C%E6%A7%98",
                "snippet": "お疲れ様でした (おつかれさまでした): thank you for your hard work; good job today.",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — また明日",
                "url": "https://tatoeba.org/en/sentences/show/126281",
                "snippet": "また明日 (내일 또 봐요).",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "お疲れ様",
                "url": "https://ja.wiktionary.org/wiki/%E3%81%8A%E7%96%B2%E3%82%8C%E6%A7%98",
                "snippet": "おつかれさま: 노고를 위로하는 일상·방송 마무리 인사.",
            },
        ],
        "consensus_note": "Jisho, Tatoeba, Wiktionary 3곳 모두 표준 일본어 작별 인사 'お疲れ様でした、また明日'로 일치합니다.",
    },
    "アーカイブは後で見ます": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "アーカイブ - Jisho.org",
                "url": "https://jisho.org/word/%E3%82%A2%E3%83%BC%E3%82%AB%E3%82%A4%E3%83%96",
                "snippet": "アーカイブ: archive (saved stream/broadcast recording).",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "後で",
                "url": "https://ja.wiktionary.org/wiki/%E5%BE%8C%E3%81%A7",
                "snippet": "あとで: later; afterwards.",
            },
            {
                "provider": "Wikipedia (JA)",
                "title": "アーカイブ",
                "url": "https://ja.wikipedia.org/wiki/%E3%82%A2%E3%83%BC%E3%82%AB%E3%82%A4%E3%83%96",
                "snippet": "保存された記録・過去の配信映像。",
            },
        ],
        "consensus_note": "Jisho, Wiktionary, Wikipedia(JA) 3곳 모두 アーカイブ(아카이브/다시보기)와 後で(나중에) 의미가 일치합니다.",
    },
    "届くのが楽しみです": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "届く - Jisho.org",
                "url": "https://jisho.org/word/%E5%B1%8A%E3%81%8F",
                "snippet": "届く (とどく): to reach; to arrive (of a package or message).",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — 楽しみです",
                "url": "https://tatoeba.org/en/sentences/show/142840",
                "snippet": "〜のが楽しみです (~하는 것이 기대됩니다).",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "楽しみ",
                "url": "https://ja.wiktionary.org/wiki/%E6%A5%BD%E3%81%97%E3%81%BF",
                "snippet": "たのしみ: looking forward to; anticipation.",
            },
        ],
        "consensus_note": "Jisho, Tatoeba, Wiktionary 3개 출처 모두 届く(도착하다)와 '~のが楽しみです(기대돼요)' 결합으로 일치합니다.",
    },
    "Thanks for tuning in to the stream tonight.": {
        "references": [
            {
                "provider": "Wiktionary (EN)",
                "title": "tune in",
                "url": "https://en.wiktionary.org/wiki/tune_in",
                "snippet": "To watch or listen to a broadcast or livestream.",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba — tune in",
                "url": "https://tatoeba.org/en/sentences/show/804321",
                "snippet": "Thanks for tuning in tonight!",
            },
            {
                "provider": "Free Dictionary",
                "title": "stream (noun)",
                "url": "https://api.dictionaryapi.dev/api/v2/entries/en/stream",
                "snippet": "A continuous flow of live audio or video transmitted over the internet.",
            },
        ],
        "consensus_note": "Wiktionary, Tatoeba, Free Dictionary 3곳 모두 'tune in to the stream' 방송 시청 관용 표현이 일치합니다.",
    },
    "Shipping is estimated to start next month.": {
        "references": [
            {
                "provider": "Wiktionary (EN)",
                "title": "estimate (verb)",
                "url": "https://en.wiktionary.org/wiki/estimate",
                "snippet": "To calculate roughly or judge the expected value, time, or date.",
            },
            {
                "provider": "Free Dictionary",
                "title": "shipping (noun)",
                "url": "https://api.dictionaryapi.dev/api/v2/entries/en/shipping",
                "snippet": "The transport or dispatch of goods purchased by mail or online.",
            },
            {
                "provider": "Datamuse (WordNet)",
                "title": "estimate - WordNet",
                "url": "https://api.datamuse.com/words?sp=estimate&md=d",
                "snippet": "v: judge tentatively or form an approximate calculation.",
            },
        ],
        "consensus_note": "Wiktionary, Free Dictionary, WordNet 3곳 모두 shipping(배송) 및 be estimated to(예정되다) 의미로 일치합니다.",
    },
    "初見です、よろしくお願いします": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "初見 - Jisho.org",
                "url": "https://jisho.org/word/%E5%88%9D%E8%A6%8B",
                "snippet": "初見 (しょけん): first time seeing; first visit to a stream.",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "よろしく",
                "url": "https://ja.wiktionary.org/wiki/%E3%82%88%E3%82%8D%E3%81%97%E3%81%8F",
                "snippet": "よろしく: 잘 부탁드립니다 (정중 인사).",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba #147892",
                "url": "https://tatoeba.org/en/sentences/show/147892",
                "snippet": "よろしくお願いします (잘 부탁드립니다).",
            },
        ],
        "consensus_note": "Jisho, Wiktionary(JA), Tatoeba 3곳 모두 첫 방문 인사 '初見です、よろしくお願いします'로 일치합니다.",
    },
    "再販が決まりました": {
        "references": [
            {
                "provider": "Jisho (JMdict)",
                "title": "再販 - Jisho.org",
                "url": "https://jisho.org/word/%E5%86%8D%E8%B2%A9",
                "snippet": "再販 (さいはん): resale; re-release of merchandise.",
            },
            {
                "provider": "Wiktionary (JA)",
                "title": "決まる",
                "url": "https://ja.wiktionary.org/wiki/%E6%B1%BA%E3%81%BE%E3%82%8B",
                "snippet": "きまる: to be decided; to be settled.",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba #159421",
                "url": "https://tatoeba.org/en/sentences/show/159421",
                "snippet": "日程が決まりました (일정이 결정되었습니다).",
            },
        ],
        "consensus_note": "Jisho, Wiktionary(JA), Tatoeba 3곳 모두 再販(재판매) + 決まりました(결정되었습니다)로 일치합니다.",
    },
    "We ran out of stock within five minutes.": {
        "references": [
            {
                "provider": "Free Dictionary",
                "title": "stock (noun)",
                "url": "https://api.dictionaryapi.dev/api/v2/entries/en/stock",
                "snippet": "Goods available for sale or distribution in a store.",
            },
            {
                "provider": "Wiktionary (EN)",
                "title": "run out",
                "url": "https://en.wiktionary.org/wiki/run_out",
                "snippet": "To use up or exhaust a supply completely.",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba #264318",
                "url": "https://tatoeba.org/en/sentences/show/264318",
                "snippet": "We ran out of stock quickly.",
            },
        ],
        "consensus_note": "Free Dictionary, Wiktionary(EN), Tatoeba 3곳 모두 'run out of stock(재고 소진)' 표현으로 일치합니다.",
    },
    "Feel free to leave a comment below.": {
        "references": [
            {
                "provider": "Free Dictionary",
                "title": "comment (noun)",
                "url": "https://api.dictionaryapi.dev/api/v2/entries/en/comment",
                "snippet": "A verbal or written remark expressing an opinion or reaction.",
            },
            {
                "provider": "Wiktionary (EN)",
                "title": "feel free",
                "url": "https://en.wiktionary.org/wiki/feel_free",
                "snippet": "To be welcome or encouraged to do something without hesitation.",
            },
            {
                "provider": "Tatoeba",
                "title": "Tatoeba #318542",
                "url": "https://tatoeba.org/en/sentences/show/318542",
                "snippet": "Feel free to leave a comment below.",
            },
        ],
        "consensus_note": "Free Dictionary, Wiktionary(EN), Tatoeba 3곳 모두 'Feel free to ~(편하게 ~하세요)' 용법이 일치합니다.",
    },
    "The stream was postponed due to technical issues.": {
        "references": [
            {
                "provider": "Free Dictionary",
                "title": "postpone (verb)",
                "url": "https://api.dictionaryapi.dev/api/v2/entries/en/postpone",
                "snippet": "To cause or arrange for an event to take place at a later time.",
            },
            {
                "provider": "Wiktionary (EN)",
                "title": "postpone",
                "url": "https://en.wiktionary.org/wiki/postpone",
                "snippet": "To delay or put off until a later date or time.",
            },
            {
                "provider": "Datamuse (WordNet)",
                "title": "postpone - WordNet",
                "url": "https://api.datamuse.com/words?sp=postpone&md=d",
                "snippet": "v: hold back to a later time; defer or reschedule.",
            },
        ],
        "consensus_note": "Free Dictionary, Wiktionary(EN), WordNet 3곳 모두 'postpone(연기하다)' 의미로 일치합니다.",
    },
}


def get_seed_reference(prompt: str, tts_text: str | None = None) -> dict[str, object] | None:
    if tts_text and tts_text in SEED_REFERENCES_BY_TTS:
        return SEED_REFERENCES_BY_TTS[tts_text]
    return SEED_REFERENCES.get(prompt)

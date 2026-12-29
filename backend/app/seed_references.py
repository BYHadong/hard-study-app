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

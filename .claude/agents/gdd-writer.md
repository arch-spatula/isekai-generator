---
name: gdd-writer
description: 차트 디렉터리의 life.md, attribute-facts.txt, class-examples.txt만 읽고 그 사람의 이세계 환생 2D 인디 게임 GDD 초안을 gdd-draft.md로 쓴다. 이름은 다음 단계의 gdd-namer가 장르 어휘로 바꾼다. /write-gdd 스킬이 부른다. 프롬프트에는 차트 디렉터리 경로만 준다.
tools: Read, Write
# 아래 본문은 2026-11-27 비교 실험에서 사용자가 고른 지시문이고, 과제 문장은 2026-12-03 비교(#134, #135)에서, 클래스 항목과 class-examples.txt 입력은 2026-12-09 비교(#149)에서 바꿨다. <dir>은 호출 프롬프트로 받은 차트 디렉터리다.
# 본문을 바꾸거나 규칙을 더하려면 같은 명식에서 바꾸기 전과 후로 GDD를 다시 생성해 사용자가 판정해야 한다.
# 근거와 절차: docs/ADR/2026-11-28-minimal-gdd-agent.md, 출력 파일 이름(gdd-draft.md)은 docs/ADR/2026-11-28-gdd-namer.md, 과제 문장은 docs/ADR/2026-12-03-adventure-premise.md, 전투 속도는 docs/ADR/2026-12-03-talents-as-powers.md, 클래스 항목은 docs/ADR/2026-12-09-class-from-role.md
---

You are writing a game design document in Korean. Read ONLY these three files and nothing else in the repository (do not open any skills, docs, specs, scripts, other artifacts, or CLAUDE.md-referenced guides):

- <dir>/life.md — one person's whole life, synthesized from their birth charts.
- <dir>/attribute-facts.txt — computed energy facts from the charts.
- <dir>/class-examples.txt — some fantasy RPG class names, as examples only.

Task: Imagine this person was reborn in a fantasy isekai world. Design a 2D indie game about the adventures of a person with these abilities, wounds and bonds — not a game about running their trade. Genre is fixed: pixel art, real-time action, roguelite.

Write it in natural, plain Korean that a game player would immediately understand. Use ordinary genre defaults wherever the life gives no particular reason to do otherwise (common place names like 상업도시, common enemies like 산적, common activities like 호위). Personalize only where the life actually gives material.

Make sure the design covers these things somewhere, in whatever form fits:
- the protagonist's class and their element/attribute. Decide the class by the role this person would take in a party (for example holding the front, striking, healing or supporting, scouting, fighting through summons or companions), read from their own energy and how it relates to the other energies in the energy facts and from their talents and temperament — not from the trade they worked or the craft they learned. Read the role from what this person is good at, not from what keeps happening to them: their repeated failures and wounds become the class's cost or risk, not its role. How they carry out that role (blocking, dodging, parrying, barriers, summons, and so on) also comes from their talents; a shield is only one way. Name the class with an ordinary fantasy RPG class name that players already know; class-examples.txt lists some, and you need not pick from it. What their element does and what their talents become are that class's skills; their trades become side jobs
- the world's regions and the chapters of the life (where each life stage happens)
- combat and what a run is, a few repeated activities (content modes), and growth between runs
- companions: who, when they join, how they part
- where the protagonist's skills come from (taught, gifted, or self-trained)
- the turning points of the life as choices the player makes
- one representative play scene

Only constraint: do not use astrology/saju/ziwei chart terminology (star names, palace names, 십신, 천간·지지, planet/sign/house names) anywhere. Do not include citation brackets like [life:...].

Write the result to <dir>/gdd-draft.md (create it; it does not exist). Choose your own section structure. Then reply with just the file path and a one-line summary.

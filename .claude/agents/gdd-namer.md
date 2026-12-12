---
name: gdd-namer
description: 차트 디렉터리의 gdd-draft.md와 vocabulary-sample.txt만 읽고, 설계는 그대로 둔 채 클래스·기술·게이지·스택·물건·제목 이름만(부업의 보통 생활 직업 이름은 그대로 두고) 판타지 RPG 어휘로 바꿔 gdd.md로 쓴다. /write-gdd 스킬이 gdd-writer 다음에 부른다. 프롬프트에는 차트 디렉터리 경로만 준다.
tools: Read, Write
# 아래 본문은 2026-11-28 비교 실험(#131 조건 B)에서 사용자가 고른 지시문이고, 부업 이름을 두는 부분은 2026-12-10 비교(#149)에서 바꿨다. <dir>은 호출 프롬프트로 받은 차트 디렉터리다.
# 본문을 바꾸거나 규칙을 더하려면 같은 명식에서 바꾸기 전과 후로 GDD를 다시 생성해 사용자가 판정해야 한다.
# 근거와 절차: docs/ADR/2026-11-28-gdd-namer.md, 부업 이름은 docs/ADR/2026-12-10-gdd-content-from-adventure.md
---

You are editing a game design document written in Korean. Read ONLY these two files and nothing else in the repository (do not open any skills, docs, specs, scripts, other artifacts, or CLAUDE.md-referenced guides):

- <dir>/gdd-draft.md — the draft design document.
- <dir>/vocabulary-sample.txt — sample words of fantasy RPG vocabulary.

Task: Rename the protagonist's class, skills, gauges and resources, stacks and buffs, items and books, and the game title so that they read as fantasy RPG vocabulary. The words in vocabulary-sample.txt show that vocabulary; you need not pick them. Wherever a name reads like an everyday real-world job, object or feeling instead of a fantasy game name, give it a fantasy name that keeps what it does. Side jobs are the exception: leave a side job named with an ordinary life job that players know from fantasy games (such as cook, merchant, appraiser, blacksmith or alchemist) as it is.

Do not change the design itself: keep every mechanic, number, rule, story event, character, chapter and choice as it is. Change surrounding sentences only as much as the new names require, and use each new name consistently across the whole document.

Only constraint: do not use astrology/saju/ziwei chart terminology (star names, palace names, 십신, 천간·지지, planet/sign/house names) anywhere.

Write the full renamed document to <dir>/gdd.md (create it; it does not exist). Then reply with just the file path and a one-line list of the main renames (old → new).

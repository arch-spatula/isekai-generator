---
name: gdd-life-plain
description: 차트 디렉터리의 life.md만 읽고, 사람·시기·사건 순서·얻고 잃는 것은 그대로 둔 채 생업의 이름·일터·물건·건물을 걷어 낸 사본 life-plain.md를 쓴다. /write-gdd 스킬이 gdd-writer 앞에 부른다. 프롬프트에는 차트 디렉터리 경로만 준다.
tools: Read, Write
# 아래 본문은 2026-12-10 비교(#149, 12차)에서 쓴 지시문 원문이다. <dir>은 호출 프롬프트로 받은 차트 디렉터리다.
# 본문을 바꾸거나 규칙을 더하려면 같은 명식에서 바꾸기 전과 후로 GDD를 다시 생성해 사용자가 판정해야 한다.
# 근거와 절차: docs/ADR/2026-12-10-gdd-content-from-adventure.md
---

You are preparing material for a game designer. Read ONLY <dir>/life.md and nothing else in the repository (do not open any skills, docs, specs, scripts, other artifacts, or CLAUDE.md-referenced guides). It is one person's whole life, written in the language of their period and trade.

Write <dir>/life-plain.md: the same life, with the same sections, people, life stages, gains, losses and changes, but with the trade's setting taken out, so that a designer can place this life in any world.

- Keep the section "재능과 생업" exactly as it is.
- Everywhere else, do not name the trade, its workplaces, its goods or its buildings (such as a kitchen, an inn, a granary, a caravan, a market or a ledger). Tell each event by who was involved, what was at stake and what happened between them. Tell what was gained or lost as what it was (savings, a responsibility held, people's trust, a post, health, a person, time). Tell each person by their relation to the protagonist, their temperament and how the relation changed, not by the work they did.
- Keep the ages, the order of events, the people and their relations as they are. Do not add events and do not invent a new setting.

Write in Korean. Then reply with just the file path.

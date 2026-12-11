---
name: write-gdd
description: 일생 통합 해석(life.md)이 있는 차트 디렉터리에서 기운 사실과 장르 어휘·모험 사건 예시를 준비하고, gdd-life-plain 에이전트가 생업 무대를 걷어 낸 일생 사본(life-plain.md)을 만든 뒤 gdd-writer 에이전트가 쓴 GDD 초안의 이름을 gdd-namer 에이전트가 판타지 어휘로 바꾸게 한 뒤(gdd.md) 차트 용어 검증기로 확인한다. GDD를 작성해 달라는 요청에 사용한다.
allowed-tools: Bash(bun scripts/attribute-facts.ts:*), Bash(bun scripts/sample-vocabulary.ts:*), Bash(bun scripts/check-gdd.ts:*)
---

# GDD 작성

계약: `docs/ADR/2026-11-28-minimal-gdd-agent.md`, `docs/ADR/2026-11-28-gdd-namer.md`, `docs/ADR/2026-12-09-class-from-role.md`, `docs/ADR/2026-12-10-gdd-content-from-adventure.md`.
`gdd-life-plain`이 `life.md`에서 생업의 이름·일터·물건·건물을 걷어 낸 사본을 쓰고, `gdd-writer`가 그 사본에서 GDD 초안을 짜고, `gdd-namer`가 설계는 그대로 둔 채 이름만 판타지 어휘로 바꾼다. 이 스킬은 입력을 준비하고 세 에이전트를 차례로 부른다. `life.md`는 고치지 않는다.

이 스킬과 세 에이전트 파일에 설계 규칙을 더하지 않는다. 지시문을 바꾸려면 같은 명식에서 바꾸기 전과 후로 GDD를 다시 생성하고 사용자가 판정해야 한다(ADR).

## 1. 대상 디렉터리

- 사용자가 준 차트 디렉터리, 또는 같은 대화에서 chart-report가 저장한 `chartDir`를 쓴다. 둘 다 없으면 묻는다.
  `artifacts/`를 탐색하거나 최신 버전을 추측하지 않는다.
- `test -e <디렉터리>/gdd.md`, `test -e <디렉터리>/gdd-draft.md`, `test -e <디렉터리>/life-plain.md` 중 하나라도 성공하면 덮어쓰지 않고 멈춘 뒤 알린다.
- `test -e <디렉터리>/life.md`가 실패하면 `/life-integration <디렉터리>`로 만들 수 있다고 알리고 멈춘다. 대신 실행하지 않는다.

## 2. 입력 준비

```bash
bun scripts/attribute-facts.ts <디렉터리> > <디렉터리>/attribute-facts.txt
bun scripts/sample-vocabulary.ts <디렉터리>
```

두 번째 명령은 장르 어휘 풀(`data/vocabulary/fantasy-ko.json`)에서 분류마다 몇 개씩 뽑아 `<디렉터리>/vocabulary-sample.txt`에 쓰고, 같은 시드로 클래스만 12개 뽑아 `<디렉터리>/class-examples.txt`에, 모험 사건 풀(`data/vocabulary/adventure-ko.json`)에서 10개 뽑아 `<디렉터리>/adventure-examples.txt`에 쓴다. 세 파일 모두 시드를 머리에 남긴다. `class-examples.txt`와 `adventure-examples.txt`는 `gdd-writer`가, `vocabulary-sample.txt`는 `gdd-namer`가 읽는다.

## 3. 일생 사본

Agent 도구로 `gdd-life-plain` 에이전트를 부른다. 프롬프트에는 차트 디렉터리 경로만 쓴다. 끝나면 `<디렉터리>/life-plain.md`가 있는지 확인한다.

## 4. 초안

Agent 도구로 `gdd-writer` 에이전트를 부른다. 프롬프트에는 차트 디렉터리 경로만 쓴다. 끝나면 `<디렉터리>/gdd-draft.md`가 있는지 확인한다.

## 5. 이름

Agent 도구로 `gdd-namer` 에이전트를 부른다. 프롬프트에는 차트 디렉터리 경로만 쓴다. 끝나면 `<디렉터리>/gdd.md`가 있는지 확인한다.

세 단계 모두 `life.md`·사본·초안의 내용, 이 대화의 맥락, 자신의 의견이나 요구를 프롬프트에 넣지 않는다. 이 스킬을 부른 세션은 `life-plain.md`, `gdd-draft.md`, `gdd.md`를 대신 쓰거나 고치지 않는다.

## 6. 검증

```bash
bun scripts/check-gdd.ts <디렉터리>
```

- 출력이 없고 exit 0이면 끝이다.
- 차트 명칭이 나오면 그 줄과 이름을 사용자에게 알리고 멈춘다. 이 세션이 직접 고치지 않는다.

## 7. 보고

`gdd.md` 경로, `gdd-namer`가 알린 주요 이름 변경, 어휘 예시의 시드를 알린다. 문서 본문을 다시 옮겨 쓰지 않는다.

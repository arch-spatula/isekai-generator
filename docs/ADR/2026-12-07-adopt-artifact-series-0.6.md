# ADR: 최소 지시 GDD 흐름을 생성 기준선 0.6으로 채택

* **Status:** Accepted
* **Date:** 2026-12-07
* **Decision Owners:** Project Owner

## 결정

프로젝트 소유자의 요청에 따라 생성 기준선을 `0.5`에서 `0.6`으로 승격한다. 이
결정을 먼저 commit하고, 그 commit을 기준 revision으로 기록한 설정을 별도 commit한다.

승격만으로 실행이나 버전 디렉터리를 예약하지 않는다. 다음 생성 요청의 첫 예약은
`v0.6.0`부터 시작하며 기존 `v0.5.x` 결과를 이동·재번호 부여하지 않는다.

## 근거

`0.5` 채택 당시에는 새 에이전트·생성 단계의 도입이 범위 밖이었다. 그 뒤 다음
변화가 쌓여 `0.5.x` 실행과 이후 실행의 생성 흐름이 같다고 보기 어렵다.

- 세 체계 일생 해석을 하나로 합친 `life.md` 단계
- 다섯 단계 게임 설계를 지운 최소 지시 GDD 에이전트(`gdd-writer`)
- 초안의 이름을 장르 어휘로 바꾸는 2차 에이전트(`gdd-namer`)
- 모험 전제와 재능에서 정하는 클래스로 바꾼 GDD 지시
- SQLite 상태 저장소 제거와 파일 기반 진행 상태

## 남은 한계

[버전 관리 ADR](2026-11-04-artifact-generation-versioning.md)의 승격 조건 중 대표
입력 회귀 생성과 `0.5` 기준선 비교는 이 승격을 위해 따로 수행하지 않았다. 최소
지시 GDD의 우위 판정은 표본 하나에 근거한다. 기존 두 incident는 `knownIssues`에
그대로 둔다.

## 관련 문서

- [최소 지시 GDD 에이전트](2026-11-28-minimal-gdd-agent.md)
- [GDD 이름 바꾸기 에이전트](2026-11-28-gdd-namer.md)
- [모험 전제](2026-12-03-adventure-premise.md)
- [재능에서 정하는 클래스](2026-12-03-talents-as-powers.md)
- [파일 기반 진행 상태](2026-11-21-drop-sqlite-file-derived-progress.md)

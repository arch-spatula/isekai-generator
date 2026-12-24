# ADR

아키텍처 결정과 그 배경을 기록합니다.

결정 기록의 파일명에는 `YYYY-MM-DD-주제.md` 형식으로 날짜 접두어를 붙입니다. 예: `2026-09-20-love2d.md`

## 결정 목록

- [개인화 이세계 Action RPG 생성 프롬프트 설계](2026-09-24-personalized-action-rpg-concept-prompt.md)
- [게임 개발 결과물의 아티팩트 정의](2026-11-02-game-development-artifacts.md)
- [Orrery 계산 엔진의 단계적 Lua 포팅](2026-11-02-orrery-core-lua-port.md) — 2026-12-03 Godot 채택으로 대체
- [게임 핵심 서사의 8단계 구조 채택](2026-11-03-eight-stage-story-structure.md)
- [게임을 개인화된 서사 전달 매체로 정의](2026-11-03-game-as-narrative-medium.md)
- [개인화 전투 원형을 후보 비교로 선택](2026-11-03-personalized-combat-archetype-selection.md)
- [생성 아티팩트 버전을 기준선과 실행 이력으로 구분](2026-11-04-artifact-generation-versioning.md)
- [전투 선택과 세계 구조 선택을 분리](2026-11-04-independent-world-concept-selection.md)
- [생성 아티팩트 기준선 0.2 채택](2026-11-05-adopt-artifact-series-0.2.md)
- [진행 기록을 포함한 생성 기준선 0.3 채택](2026-11-05-adopt-artifact-series-0.3.md)
- [고정 GDD 출력 템플릿 기준선 0.4 채택](2026-11-08-adopt-artifact-series-0.4.md)
- [책임별 게시 폴더를 포함한 생성 기준선 0.5 채택](2026-11-15-adopt-artifact-series-0.5.md)
- [최소 지시 GDD 흐름을 생성 기준선 0.6으로 채택](2026-12-07-adopt-artifact-series-0.6.md)
- [Pixelbolt를 활용한 코드 기반 이펙트 제작 계획](2026-11-09-pixelbolt-vfx-plan.md)
- [LibreSprite를 게임 이미지 생성 도구로 활용](2026-11-09-libresprite-image-generation.md)
- [Godot과 PixelFX를 이용한 게임 제작 경로 평가](2026-11-11-godot-pixelfx-evaluation.md) — 엔진은 2026-12-03 Godot 채택으로 확정
- [Claude Code Game Studios의 게임 제작 워크플로 선택적 활용 검토](2026-11-10-claude-code-game-studios-evaluation.md)
- [인물과 주변 환경의 해석을 구분해 세계관과 스토리 설정에 활용](2026-11-10-person-environment-world-story.md)
- [SQLite와 목적별 CLI를 통한 에이전트 상태 관리 평가](2026-11-12-sqlite-agent-state-evaluation.md) — 2026-11-21 파일 기반 진행 상태 결정으로 대체
- [게임 효과음 제작 도구 후보 정리](2026-11-17-game-sound-effect-tool-candidates.md)
- [실행 상태 SQLite를 각 버전 폴더 루트에 둔다](2026-11-21-per-version-sqlite-state.md) — 같은 날 파일 기반 진행 상태 결정으로 대체
- [실행 상태 저장소를 없애고 진행 상태를 버전 폴더의 파일에서 계산한다](2026-11-21-drop-sqlite-file-derived-progress.md)
- [차트부터 GDD까지 하나의 Claude 흐름으로 만든다](2026-11-23-claude-gdd-flow.md) — 게임 설계 단계는 2026-11-28 결정으로 대체
- [옮겨 적기 흐름에 생업·이세계 정체성 설계·검토 단계를 둔다](2026-11-24-isekai-identity-design.md) — 2026-11-28 최소 지시 GDD 에이전트로 대체
- [주인공의 배경은 차트 해석 층이 환경 자리에서 읽는다](2026-11-24-chart-background-interpretation.md)
- [게임 설계 단계의 검토를 한 번으로 줄이고 재료 없는 요구를 없앤다](2026-11-25-single-pass-review.md) — 2026-11-28 최소 지시 GDD 에이전트로 대체
- [재능과 기질을 나누고 기질이 능력이 되지 않게 한다](2026-11-25-talent-temperament.md)
- [재료 지도가 드러낸 재료 부족을 정리한다](2026-11-25-material-gaps.md) — 2026-11-28 최소 지시 GDD 에이전트로 대체
- [클래스를 정하기 전에 영역을 이세계의 힘으로 옮긴 후보를 견준다](2026-11-25-class-candidates.md) — 2026-11-28 최소 지시 GDD 에이전트로 대체
- [게임 설계의 칸 목록과 재료 배정 규칙을 정한다](2026-11-26-game-slots.md) — 2026-11-28 최소 지시 GDD 에이전트로 대체
- [반복되는 실패를 플레이 시스템으로 옮기고 플레이어용 이름을 따로 둔다](2026-11-26-draw-system-and-player-names.md) — 2026-11-28 최소 지시 GDD 에이전트로 대체
- [장르의 흔한 이름과 여러 부직업을 허용하고 클래스 하나에 독창성을 몰지 않는다](2026-11-26-genre-names-and-sub-jobs.md) — 2026-11-28 최소 지시 GDD 에이전트로 대체
- [출신지를 도시로 못 박지 않고 권력·역사와 지역마다의 전장을 강제하지 않는다](2026-11-26-open-origin.md) — 2026-11-28 최소 지시 GDD 에이전트로 대체
- [배경은 조건으로 쓰고 집안의 생업을 쓰지 않으며, 배경과 재능은 같은 자리를 쓰지 않는다](2026-11-26-background-conditions.md)
- [세계를 생애의 장과 따로 먼저 세우고, 장은 그 안에서 일어날 지역을 고른다](2026-11-27-world-before-chapters.md) — 2026-11-28 최소 지시 GDD 에이전트로 대체
- [속성은 세 체계의 기운 사실과 하는 일을 함께 읽어 정체성에서 정한다](2026-11-27-attribute.md) — 2026-11-28 최소 지시 GDD 에이전트로 대체
- [콘텐츠 모드는 전투 단계가 세계의 지역·세력에서 지어내고 GDD 런과 성장이 잇는다](2026-11-27-content-modes.md) — 2026-11-28 최소 지시 GDD 에이전트로 대체
- [동료의 합류와 이별을 번역 브리프에서 사건으로 정하고 GDD가 장면으로 잇는다](2026-11-27-companion-events.md) — 2026-11-28 최소 지시 GDD 에이전트로 대체
- [힘의 출처를 번역 브리프의 능력마다 정하고 전투가 그에 맞는 기술 획득 방식을 쓴다](2026-11-27-power-source.md) — 2026-11-28 최소 지시 GDD 에이전트로 대체
- [갈림길을 번역 브리프에서 주인공의 행동으로 갈리는 선택으로 옮기고 GDD가 선택 장면으로 쓴다](2026-11-27-choice-scenes.md) — 2026-11-28 최소 지시 GDD 에이전트로 대체
- [영웅의 여정을 장 안과 일생에 두 겹으로 두고, 국면은 번역 브리프에서 처음 정한다](2026-11-27-hero-journey.md) — 2026-11-28 최소 지시 GDD 에이전트로 대체
- [다섯 단계 게임 설계를 지우고 life.md만 읽는 최소 지시 GDD 에이전트 하나로 쓴다](2026-11-28-minimal-gdd-agent.md)
- [GDD 초안의 이름을 2차 에이전트가 실행마다 뽑은 장르 어휘를 보며 판타지 어휘로 바꾼다](2026-11-28-gdd-namer.md)
- [GDD의 전제를 일생이 아니라 그 능력·상처·인연을 가진 사람의 모험으로 둔다](2026-12-03-adventure-premise.md)
- [GDD의 전투 속도를 고정하지 않고 클래스를 재능이 그 세계에서 될 힘에서 정한다](2026-12-03-talents-as-powers.md) — 클래스 항목(결정 2)은 2026-12-09 역할에서 정하는 클래스로 대체
- [생성 게임의 엔진으로 Godot을 쓴다](2026-12-03-adopt-godot.md)
- [GDD 클래스를 생업이 아니라 파티에서 맡을 역할에서 정하고 장르 클래스 이름으로 부른다](2026-12-09-class-from-role.md)
- [GDD의 장 사건·이름·부업을 생업이 아니라 모험과 장르에서 정하고, writer는 생업 무대를 걷어 낸 일생 사본을 읽는다](2026-12-10-gdd-content-from-adventure.md)
- [신살과 보조성 중 역마·화개·天馬만 골라 놓인 자리의 시기와 영역에서 읽는다](2026-12-16-yeokma-hwagae-cheonma.md) — 화개는 효과를 판정하지 못함
- [네이탈은 Chiron과 North Node만 놓인 하우스의 영역에서 읽고, 자미두수 잡요는 계산하지 않는다](2026-12-18-natal-chiron-node.md)
- [스토리 영감용 해석의 방어 문구를 생성 지시와 사후 편집에서 제거](2026-11-09-interpretation-defensive-wording-editing.md) — 2026-11-09 결정 기록

# isekai-generator

~~오픈소스로 공개하는 내가 부끄럽다.~~

> 본인의 생년월일 + 태어난 시간 + 태어난 도시(사주팔자, 자미두수, 네이탈 차트)를 활용해서 본인만이 경험할 수 있는 이세계 게임 생성기

multi agent workflow라고 불러야 할지 multi agent orchestration라고 불러야 할지는 잘 모르겠지만 어째는 본인만이 경험할 수 있는 게임을 생성해주는 레포입니다. 사실 가능할지도 잘 모르겠습니다. 거의 AI 프롬프트질 차력쇼 레포라고 말 할 수 있을 것 같습니다.

## 개발 환경

차트 계산과 GDD 생성은 Bun/TypeScript 스크립트와 Claude Code 스킬로, 생성 게임은 Godot 4.7과 GDScript로 만듭니다([결정](docs/ADR/2026-12-03-adopt-godot.md)). 필요한 도구는 Nix 개발 셸(x86_64 Linux)에서 제공합니다. `just`가 설치되어 있다면 저장소 루트에서 의존성을 설치하고 셸에 진입합니다.

```bash
just install
just shell
```

개발 셸에는 Claude Code, Codex CLI, Node.js 24, npm, Bun, just, Godot 4.7, Python 3, Lua 5.1, LÖVE2D가 포함되어 있습니다. Claude Code 버전은 `flake.nix`에, 나머지 도구의 버전은 `flake.lock`에 고정됩니다. `just versions`로 주요 도구의 실제 버전을 확인할 수 있습니다. Lua와 LÖVE2D는 [이펙트 실험](experiments/love-vfx/README.md)에 사용합니다.

전역으로 설치된 Claude Code나 Codex 대신 저장소에 고정된 버전을 사용하려면 개발 셸 안에서 `claude` 또는 `codex`를 실행합니다. 셸에 진입하지 않고 바로 실행할 수도 있습니다.

```bash
nix develop 'path:.' --command claude
nix develop 'path:.' --command codex
```

인증 정보는 실행 파일과 별개로 사용자 홈에 저장되므로, 같은 사용자 계정에서는 기존 로그인을 그대로 사용합니다.

반복해서 사용하는 프로젝트 명령은 루트 `justfile`에서 관리합니다. `just shell`로 먼저 진입하지 않아도 각 명령이 필요한 도구를 Nix 개발 셸 안에서 자동으로 실행합니다.

```bash
just          # 사용 가능한 명령 보기
just help     # 사용 가능한 명령과 설명 보기
just shell    # Nix 개발 셸 진입
just install  # JavaScript 의존성 설치
just versions # 개발 도구 버전 확인
just report   # 전달한 출생정보의 전체 명식 보고서 출력
just test     # 자동화 테스트와 문서 검사 실행
```

`just`가 설치되어 있지 않은 환경에서는 `nix develop 'path:.'`로 직접 진입한 뒤 `bun install`을 실행합니다.

명식 보고서는 저장소에 고정된 개인 프로필을 사용하지 않습니다. 생년월일시, 성별, 좌표와
타임존을 실행할 때 전달해야 합니다.

```bash
just report -- \
  --year <year> --month <month> --day <day> \
  --hour <hour> --minute <minute> --gender <M|F> \
  --latitude <latitude> --longitude <longitude> \
  --timezone <IANA timezone> [--flow-year <year>]
```

## 스킬 호출 예시

아래 예시는 저장소를 연 에이전트의 채팅 입력입니다. 터미널 명령이 아니며,
`<...>`는 실제 입력이나 경로로 바꿉니다.

일반 수정이나 spec 구현은 단일 에이전트로 요청합니다.

```text
docs/spec/<명세 파일>.md를 구현해줘.
```

구현·테스트 작성·테스트 리뷰를 별도 에이전트로 진행하려면 Codex에서
[implement-with-test-review](.agents/skills/implement-with-test-review/SKILL.md)를 명시적으로 호출합니다.
일반 구현 요청이나 spec의 참조만으로 이 방식을 자동 실행하지 않습니다.

```text
$implement-with-test-review docs/spec/<명세 파일>.md를 구현해줘.
```

명식 계산과 일생 해석은 Claude Code의 스킬로 요청합니다. 각 스킬은 같은 차트 폴더에 파일 하나를 쓰고, 앞 단계 파일이 없으면
만드는 방법을 알린 뒤 멈춥니다. 달력 구분을 생략한 생년월일은 **양력**으로 처리하며, 시간대는 출생지에서 정합니다.

```text
/chart-report <생년월일> <시:분> <도시> <성별>, 파일로 저장해줘
/saju-judgment <차트 폴더>
/ziwei-judgment <차트 폴더>
/natal-judgment <차트 폴더>
/saju-life <차트 폴더>
/ziwei-life <차트 폴더>
/natal-life <차트 폴더>
/life-integration <차트 폴더>
```

일생 해석 사이에는 스크립트 단계가 있습니다. `/<체계>-life` 앞에 `bun scripts/derive-judgment-facts.ts <saju|ziwei> <차트 폴더>`,
`/life-integration` 앞에 `bun scripts/assemble-life-material.ts <차트 폴더>`를 실행합니다. 스킬이 필요한 시점에 알려 줍니다.

`life.md` 다음은 GDD입니다. `/write-gdd`가 기운 사실과 장르 어휘 예시를 준비합니다. `life.md`와 기운 사실만 읽는 [gdd-writer](.claude/agents/gdd-writer.md)가 초안을 쓰고, [gdd-namer](.claude/agents/gdd-namer.md)가 설계는 그대로 둔 채 이름만 판타지 어휘로 바꿉니다([결정](docs/ADR/2026-11-28-minimal-gdd-agent.md), [이름](docs/ADR/2026-11-28-gdd-namer.md)). GDD는 생업을 운영하는 게임이 아니라 그 사람의 능력·상처·인연을 가진 주인공의 모험을 다루고([전제](docs/ADR/2026-12-03-adventure-premise.md)), 클래스는 재능이 이세계에서 될 힘에서 정합니다([클래스](docs/ADR/2026-12-03-talents-as-powers.md)).

```text
/write-gdd <차트 폴더>
```

| 스킬 | 용도 |
| --- | --- |
| [chart-report](.claude/skills/chart-report/SKILL.md) | 출생정보로 사주·자미두수·네이탈 차트와 판단 근거 사실 계산 |
| [saju-judgment](.claude/skills/saju-judgment/SKILL.md) 외 2개 | 체계별 1차 판단 |
| [saju-life](.claude/skills/saju-life/SKILL.md) 외 2개 | 체계별 일생 해석 |
| [life-integration](.claude/skills/life-integration/SKILL.md) | 세 체계 일생 해석을 하나의 일생 통합 해석(`life.md`)으로 합침 |
| [write-gdd](.claude/skills/write-gdd/SKILL.md) | `life.md`와 기운 사실로 이세계 환생 게임의 GDD 초안을 쓰고 이름을 판타지 어휘로 바꿈(`gdd.md`) |

## 게임 만들기

GDD를 게임으로 자동 생성하는 스킬은 아직 없습니다. 대신 방 하나에서 싸우는 액션 게임을 시작할 때 복사해서 쓰는 Godot 프로젝트 [전투 방 토대](experiments/arena-base/README.md)가 있습니다. 이동, 3연타, 회피와 적이 들어 있고, 게임마다 다른 핵심 규칙은 복사한 프로젝트에 코드로 짭니다.

개발 셸 안에서 토대를 바로 플레이하거나 새 게임으로 복사합니다.

```bash
godot --headless --path experiments/arena-base --import  # 처음 한 번
godot --path experiments/arena-base

experiments/arena-base/new_game.sh <새 폴더>
```

## 크레딧

이 프로젝트의 사주팔자·자미두수·네이탈 차트 계산에는 [Orrery의 `@orrery/core`](https://github.com/rath/orrery/tree/main/packages/core)를 사용합니다. Orrery가 밝힌 계산 엔진의 계보와 기반 기술은 다음과 같습니다.

- 사주 만세력: 고영창님의 Perl [진짜만세력](https://afnmp3.homeip.net/~kohyc/calendar/cal20000.html)을 김정균님이 [PHP로 포팅](https://github.com/OOPS-ORG-PHP/Lunar)하고, 황장호가 2018년 11월 Java와 Python으로 옮겨 사용하다가 2026년 2월 Claude Code(Opus 4.6)를 통해 TypeScript로 포팅했습니다.
- 자미두수 명반: [`lunar-javascript`](https://www.npmjs.com/package/lunar-javascript)를 기반으로 Claude(Opus 4.5)가 중국어 문헌을 조사하며 구현했습니다.
- 점성술 출생차트: [Swiss Ephemeris](https://www.astro.com/swisseph/)의 Moshier 이론을 순수 TypeScript로 포팅했습니다.

## 라이선스

Copyright (C) 2026 김상현

이 프로젝트는 [GNU Affero General Public License v3.0 only](LICENSE)에 따라 배포됩니다.

### 쉽게 설명하면

할 수 있는 일:

- 개인적으로 자유롭게 사용하고 수정할 수 있습니다.
- 소스 코드를 읽고 공부할 수 있습니다.
- 수정한 버전을 다른 사람에게 배포할 수 있습니다.

지켜야 할 일:

- 수정하거나 이 코드를 포함한 프로그램을 배포할 때는 전체를 AGPL-3.0으로 공개해야 합니다.
- 웹 서비스처럼 네트워크를 통해 제공하는 경우에도 이용자가 해당 버전의 소스 코드를 받을 수 있어야 합니다.
- 변경한 사실을 표시하고 기존 저작권 및 라이선스 고지를 유지해야 합니다.

할 수 없는 일:

- 이 코드를 포함하거나 수정한 서비스를 소스 비공개 상태로 제공할 수 없습니다.
- AGPL 코드를 MIT나 Apache 같은 더 허용적인 라이선스로 바꾸어 배포할 수 없습니다.

한 줄로 말하면, 자유롭게 사용하고 고칠 수 있지만 배포하거나 서비스로 제공하는 버전의 소스도 같은 AGPL-3.0 조건으로 공개해야 합니다.

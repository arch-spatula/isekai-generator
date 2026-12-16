# 전투 방 토대

방 하나에서 싸우는 액션 게임을 시작할 때 **복사해서 쓰는** Godot 프로젝트다. 그대로 실행하면 이동, 3연타, 회피로 싸우는 작은 싸움이 나온다.
무엇이 들어 있고 무엇을 넣지 않는지는 [명세](../../docs/spec/arena-base.md)에 있다.

## 실행

개발 셸(`just shell`)에서 이 디렉터리를 기준으로 실행한다.

```bash
godot --headless --path . --import                       # 가져오기, 처음과 에셋·스크립트 추가 후
godot --headless --path . -s res://tools/godot-parse-check.gd -- \
  $(find scripts tests -name '*.gd' | sed 's#^#res://#')  # 파싱 검사
godot --headless --path . -s res://tests/smoke_test.gd   # 스모크 테스트, 실패 시 종료 코드 1
godot --headless --path . -s res://tests/room_run_test.gd  # 방 단위 런 테스트
godot --path .                                           # 직접 플레이 (방 하나)
godot --path . scenes/rooms.tscn                         # 직접 플레이 (방 단위 런)
```

| 동작 | 키보드 | 게임패드 |
| --- | --- | --- |
| 이동 | 방향키 | 십자키, 왼쪽 스틱 |
| 공격 (연타로 3타) | X | X |
| 회피 | C | A |
| 물약 (방 단위 런) | Q | LB |
| 일시정지 | Esc | Start |
| 다시 시작 (끝났거나 일시정지 중) | R | Back |

오른손은 방향키, 왼손은 아래 두 줄에 둔다. 왼손을 아래 줄에 얹으면 새끼 Z, 약지 X, 중지 C다. 게임이 기술을 더할 때도 이 규칙을 따른다.

| 줄 | 키 | 무엇을 두나 |
| --- | --- | --- |
| 아래 | X, C, Z | 가장 자주 누르는 것. 연타하는 공격은 X, 보고 바로 피하는 회피는 강한 중지의 C, 이 주인공의 핵심 동작 하나는 새끼손가락의 Z |
| 위 | A, S, D, F | 기술. 성장해서 얻는 것은 오른쪽으로 붙인다 |

화면 아래 아이콘도 키보드 모양대로 두 줄로 놓인다. `ArenaHud._place()`에 키 이름을 주면 그 자리에 놓인다. 윗줄은 바닥 맨 아래에 겹치므로 그 밑에 누가 있으면 흐려진다.
Space는 쓰지 않는다. 엄지로 누르는 키라 다른 키와 감각이 달라 헷갈렸다.

## 새 게임 시작하기

```bash
./new_game.sh <새 폴더>
cd <새 폴더>
godot --headless --path . --import
godot --headless --path . -s res://tests/smoke_test.gd
```

1. `data/balance.json`의 값을 바꾼다. 데미지 폭과 크리티컬은 플레이어와 적마다 `spread`, `critChance`, `critScale`로 준다(없으면 고정 데미지). 연타 항목의 `step`(전진 px)과 `moveScale`(공격 중 걷는 속도 비율, 0이면 서서 친다)으로 공격의 움직임을 정하고, `aimAssist`(각도)를 주면 그 각도 안의 적에게 공격이 돌아간다. 원거리 공격은 `aim_direction()` 방향으로 쏜다. 데미지 숫자의 생김새는 연타 항목과 적의 `damageType`(`physical`, `magic`, `fire`, `ice`, `poison`, `bleed`, 없으면 `physical`)으로 고른다.
2. `Arena`, `ArenaPlayer`, `ArenaEnemy`, `ArenaHud`를 잇는 클래스를 `scripts/game/`에 만들고, `scenes/main.tscn`이 새 `Arena`를 쓰게 한다. 바꿀 수 있는 함수에는 `Game:`이라고 적혀 있다.
3. 방을 지나는 런이면 `Arena` 대신 `RoomRun`을, `ArenaHud` 대신 `RunHud`를 잇는다. `_layouts()`에 방 배치를 차례로 두고(크기 자유, 출구는 어느 벽에든 `A`·`B`), `data/balance.json`의 `run`·`potion`·`bigCoin`과 적의 `gold` 범위를 채운다. 방 사이에 이어 갈 게임의 것은 `_carry()`에서 `Run.carried`에 넣고 `_restore()`에서 꺼낸다. 방을 정리했을 때 놓을 보상은 `_on_cleared()`, 게임의 줍는 것을 주웠을 때 할 일은 `take_pickup()`에 둔다.
4. 동료나 지켜야 할 것이 있으면 그 노드를 `Arena.FRIEND_GROUP` 그룹에 넣는다. 적이 그것도 노리고 때린다. 싸우지 않는 것은 `Protected`를 잇는다.
5. 끝 화면에 보일 기록은 `result_lines()`로 준다. 런의 랭크는 `run.ranks`에 기준선을 두고 `score()`(0~100)를 바꾸면 된다.
6. 먼저 `scripts/game/`에서 해결해 보고, 어색하게 돌아가야 하면 복사한 `scripts/base/`를 고친다. 무엇을 왜 고쳤는지 적어 두면 이 토대를 고칠 근거가 된다.

## 소리 다시 만들기

`tools/sfx/sounds.json`을 고친 뒤 다시 렌더한다. 같은 원본에서는 같은 파일이 나온다.

```bash
cd tools/sfx && npm ci && node render.mjs   # assets/sfx/*.wav, 44.1kHz 16bit 모노
```

## 출처

- `assets/effects/impacts/hit-spark`는 PixelFX 커밋 `5294518ce7c72e48b6100a744596e0acf57f2826`에서 `node tools/render.mjs impacts/hit-spark --sheet --no-actor --seed 1 --out <dir>`로 렌더했다. 같은 명령으로 다시 렌더하면 바이트 단위로 같다. 라이선스는 `assets/effects/PIXELFX-LICENSE`(MIT)와 `PIXELFX-NOTICE.md`에 있다.
- `assets/sfx/*.wav`는 [jsfxr](https://github.com/chr15m/jsfxr) 1.4.1(Unlicense)로 `tools/sfx/sounds.json`에서 렌더했다. jsfxr는 임시 도구이고, 이 소리는 나중에 더 좋은 소재로 바꾸거나 고도화할 임시 소리다.
- `tools/godot-parse-check.gd`는 [claude-code-game-studios](https://github.com/donchitos/claude-code-game-studios) 커밋 `abc0de79d6ceb0b5d7aa693945849b3937afbe6a`에서 복사했다. 라이선스는 `tools/GODOT-PARSE-CHECK-LICENSE`(MIT)에 있다.

## PixelFX를 쓸 때 주의할 것

PixelFX 시트는 옆에서 본 그림이고 기준점이 발밑이다. 위에서 보는 화면에서는 약 20px 떠 보이므로 `EffectPlayer.spawn`의 `lift`로 내린다.
근접 공격 시트는 판정보다 훨씬 길어서(창은 46px 판정에 약 118px 그림) 쓰지 않고, `melee_swing.gd`가 판정 범위를 그대로 그린다.

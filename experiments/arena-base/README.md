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
godot --path .                                           # 직접 플레이
```

| 동작 | 방향키 이동 | WASD 이동 | 게임패드 |
| --- | --- | --- | --- |
| 공격 (연타로 3타) | Z | J | X |
| 회피 | X | K | A |
| 일시정지 | Esc | Esc | Start |
| 다시 시작 (끝났거나 일시정지 중) | R | R | Back |

기술에는 왼손의 C, V, Space(오른손은 L, U, I)를 쓴다. 방향키에서 손을 떼지 않고 모두 누를 수 있어야 한다.

## 새 게임 시작하기

```bash
./new_game.sh <새 폴더>
cd <새 폴더>
godot --headless --path . --import
godot --headless --path . -s res://tests/smoke_test.gd
```

1. `data/balance.json`의 값을 바꾼다.
2. `Arena`, `ArenaPlayer`, `ArenaEnemy`, `ArenaHud`를 잇는 클래스를 `scripts/game/`에 만들고, `scenes/main.tscn`이 새 `Arena`를 쓰게 한다. 바꿀 수 있는 함수에는 `Game:`이라고 적혀 있다.
3. 먼저 `scripts/game/`에서 해결해 보고, 어색하게 돌아가야 하면 복사한 `scripts/base/`를 고친다. 무엇을 왜 고쳤는지 적어 두면 이 토대를 고칠 근거가 된다.

## 출처

- `assets/effects/impacts/hit-spark`는 PixelFX 커밋 `5294518ce7c72e48b6100a744596e0acf57f2826`에서 `node tools/render.mjs impacts/hit-spark --sheet --no-actor --seed 1 --out <dir>`로 렌더했다. 같은 명령으로 다시 렌더하면 바이트 단위로 같다. 라이선스는 `assets/effects/PIXELFX-LICENSE`(MIT)와 `PIXELFX-NOTICE.md`에 있다.
- `tools/godot-parse-check.gd`는 [claude-code-game-studios](https://github.com/donchitos/claude-code-game-studios) 커밋 `abc0de79d6ceb0b5d7aa693945849b3937afbe6a`에서 복사했다. 라이선스는 `tools/GODOT-PARSE-CHECK-LICENSE`(MIT)에 있다.

## PixelFX를 쓸 때 주의할 것

PixelFX 시트는 옆에서 본 그림이고 기준점이 발밑이다. 위에서 보는 화면에서는 약 20px 떠 보이므로 `EffectPlayer.spawn`의 `lift`로 내린다.
근접 공격 시트는 판정보다 훨씬 길어서(창은 46px 판정에 약 118px 그림) 쓰지 않고, `melee_swing.gd`가 판정 범위를 그대로 그린다.

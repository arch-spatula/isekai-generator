# 결속술사 전투 방 (임시)

[임시 명세](../../docs/spec/binder-combat-room.md)의 1~4단계 구현이다. 사슬로 적을 묶는 싸움이 재미있는지 해 보려고 만들었다.
다른 게임이 복사해 쓸 토대도 여기 있다.

## 실행

개발 셸(`just shell`)에서 이 디렉터리를 기준으로 실행한다.

```bash
godot --headless --path . --import                       # 가져오기, 처음과 에셋 변경 후
godot --headless --path . -s res://tools/godot-parse-check.gd -- \
  $(find scripts tests -name '*.gd' | sed 's#^#res://#')  # 파싱 검사
godot --headless --path . -s res://tests/smoke_test.gd   # 스모크 테스트, 실패 시 종료 코드 1
godot --path .                                           # 직접 플레이
```

## 조작

| 동작 | 방향키 이동 | WASD 이동 | 게임패드 |
| --- | --- | --- | --- |
| 공격 (연타로 3타) | Z | J | X |
| 회피 | X | K | A |
| 사슬 | C | L | Y |
| 방패 | V | U | B |
| 정화 | Space | I | RB |
| 일시정지 | Esc | Esc | Start |
| 다시 시작 (끝났거나 일시정지 중) | R | R | Back |

화면 아래 아이콘은 대기 중이면 어두운 덮개가 시계 방향으로 걷히고, 다시 쓸 수 있으면 하얗게 깜박인 뒤 색이 든다.
쓰는 중이면 남은 시간만큼 색 덮개가 줄어든다. 사슬 옆에는 지금 누르면 나갈 동작이 보인다.

| 표시 | 동작 |
| --- | --- |
| `HOOK` | 표시된 대상에 고리를 건다 |
| `BIND` | 걸린 대상과 표시된 대상을 묶는다 |
| `PULL` | 걸린 고블린을 내 앞으로 당긴다 |
| `LEAP` | 걸린 병사나 기둥으로 날아간다 |
| `-` | 대상이 없어 빗나간다 |

오른쪽 위 업화는 때리고 묶을수록 오른다. 눈금(60)을 넘으면 피해가 1.3배가 되고 사슬에 걸린 적이 탄다. 다 차면 5초 동안
피해가 2배가 되지만 정화할 수 없고, 끝나면 최대 체력이 20 줄어든다. 정화하면 업화를 비우고 회복한다. 눈금을 넘겨 정화하면 훨씬 많이 회복한다.

방패는 앞에서 오는 공격과 불덩이를 막는다. 막은 뒤 0.8초 동안 몸이 빛나고, 그때 공격하면 강한 **응보의 일격**이 나간다.
주황색 잿불 마물을 연격으로 때리면 업화가 크게 오르지만, 응보로 때리면 오르지 않는다.

수치는 모두 `data/balance.json`에 있다. 고치고 다시 실행하면 반영된다.

## 구성

| 폴더 | 내용 |
| --- | --- |
| `scripts/base/` | 다른 게임이 복사해 쓸 토대. `scripts/game/`의 것을 부르지 않는다 |
| `scripts/game/` | 결속술사만의 것: 사슬, 업화, 방패, 정화, 갑옷, 잿불 마물 |
| `starter/` | 토대만 담은 새 프로젝트를 만드는 스크립트와 최소 데이터 |

### 토대로 새 게임 시작하기

```bash
starter/new_game.sh <새 폴더>
cd <새 폴더>
godot --headless --path . --import
godot --headless --path . -s res://tests/smoke_test.gd
godot --path .
```

이동, 3연타, 회피만 있는 작은 싸움이 바로 실행된다. 그다음 `data/balance.json`을 바꾸고, `Arena`, `ArenaPlayer`, `ArenaEnemy`, `ArenaHud`를
잇는 클래스를 `scripts/game/`에 만든다. 바꿀 수 있는 함수에는 `Game:`이라고 적혀 있다. 이 폴더의 `scripts/game/`이 예시다.
토대를 고쳤으면 이 방법으로 새 프로젝트를 만들어 테스트한다.

## 출처

- `assets/effects/impacts/hit-spark`는 PixelFX 커밋 `5294518ce7c72e48b6100a744596e0acf57f2826`에서 `node tools/render.mjs impacts/hit-spark --sheet --no-actor --seed 1 --out <dir>`로 렌더했다. 같은 명령으로 다시 렌더하면 바이트 단위로 같다. 라이선스는 `assets/effects/PIXELFX-LICENSE`(MIT)와 `PIXELFX-NOTICE.md`에 있다.
- `tools/godot-parse-check.gd`는 [claude-code-game-studios](https://github.com/donchitos/claude-code-game-studios) 커밋 `abc0de79d6ceb0b5d7aa693945849b3937afbe6a`에서 복사했다. 라이선스는 `tools/GODOT-PARSE-CHECK-LICENSE`(MIT)에 있다.

## PixelFX를 쓸 때 주의할 것

PixelFX 시트는 옆에서 본 그림이고 기준점이 발밑이다. 위에서 보는 화면에서는 약 20px 떠 보이므로 `EffectPlayer.spawn`의 `lift`로 내린다.
근접 공격 시트는 판정보다 훨씬 길어서(창은 46px 판정에 약 118px 그림) 쓰지 않고, `melee_swing.gd`가 판정 범위를 그대로 그린다.

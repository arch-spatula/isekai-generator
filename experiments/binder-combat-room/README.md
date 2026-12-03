# 결속술사 전투 방 (임시)

[임시 명세](../../docs/spec/binder-combat-room.md)의 1~2단계 구현이다. 사슬로 적을 묶는 싸움이 재미있는지 해 보려고 만들었다.
플레이로 검증한 뒤 슬롯으로 고정할 요소만 남길 예정이다. [최소 전투 방 템플릿](../godot-combat-room/README.md)을 복사해 시작했다.

업화, 정화, 방패, 잿불 마물은 아직 없다.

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
| 일시정지 | Esc | Esc | Start |
| 다시 시작 (끝났거나 일시정지 중) | R | R | Back |

화면 왼쪽 아래에 지금 사슬 버튼을 누르면 나갈 동작이 보인다.

| 표시 | 동작 |
| --- | --- |
| `HOOK` | 표시된 대상에 고리를 건다 |
| `BIND` | 걸린 대상과 표시된 대상을 묶는다 |
| `PULL` | 걸린 고블린을 내 앞으로 당긴다 |
| `LEAP` | 걸린 병사나 기둥으로 날아간다 |
| `-` | 대상이 없어 빗나간다 |

수치는 모두 `data/balance.json`에 있다. 고치고 다시 실행하면 반영된다.

## 출처

- `assets/effects/impacts/hit-spark`는 PixelFX 커밋 `5294518ce7c72e48b6100a744596e0acf57f2826`에서 렌더했다. 라이선스는 `assets/effects/PIXELFX-LICENSE`(MIT)와 `PIXELFX-NOTICE.md`에 있다.
- `tools/godot-parse-check.gd`는 [claude-code-game-studios](https://github.com/donchitos/claude-code-game-studios) 커밋 `abc0de79d6ceb0b5d7aa693945849b3937afbe6a`에서 복사했다. 라이선스는 `tools/GODOT-PARSE-CHECK-LICENSE`(MIT)에 있다.

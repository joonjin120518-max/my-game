# 🦖 공룡 키우기 시뮬레이터 (로블록스)

먹이를 모아 공룡에게 주고, 크게 키워서 새 알과 새 지역을 여는 게임이에요.

## 노는 방법
1. 땅에 있는 먹이에 닿으면 가방에 담겨요.
2. 노란 **먹이통**에 올라가면 공룡이 먹고 자라요. 코인도 받아요.
3. 코인으로 가방과 속도를 올리고, 알을 뽑고, 정글과 화산을 열어요.
4. 공룡이 레벨 20이 되면 **환생**해서 코인을 더 많이 벌 수 있어요.

## 바꾸고 싶을 때
- 가격, 확률, 공룡 능력: `src/shared/Config.luau`
- 공룡 모양: `src/shared/DinoBuilder.luau`
- 맵: `tools/make_map.py`를 고친 뒤 `python3 tools/make_map.py`

## 파일 만들기와 검사 (개발용)
[Rojo](https://rojo.space)와 [Lune](https://github.com/lune-org/lune)이 필요해요.

```
mkdir -p build
rojo build -o build/DinoSimulator.rbxlx
lune run tests/run.luau
```

기록 저장은 로블록스에 게시한 게임에서만 돼요. 스튜디오에서 시험할 때도 저장하려면 게시한 뒤 게임 설정의 보안에서 "Enable Studio Access to API Services"를 켜 주세요.

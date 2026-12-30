"""맵(땅, 벽, 나무, 화산)을 만들어 src/map.model.json 으로 저장한다."""
import json, math, random
from pathlib import Path

rng = random.Random(7)
HALF, ZONE = 100, 200  # 지역 하나는 200 x 200


def part(name, size, pos, color, material="SmoothPlastic", cls="Part", rot=0, **props):
    c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    p = {
        "Size": [round(v, 2) for v in size],
        "CFrame": [round(v, 4) for v in [*pos, c, 0, s, 0, 1, 0, -s, 0, c]],
        "Color": [round(v / 255, 4) for v in color],
        "Material": material,
        "Anchored": True,
        "TopSurface": "Smooth",
        "BottomSurface": "Smooth",
        **props,
    }
    return {"name": name, "className": cls, "properties": p}


def folder(name, children):
    return {"name": name, "className": "Folder", "children": children}


ground, walls, decor, pads, gates, areas = [], [], [], [], [], []
themes = [
    ("Grass", (105, 175, 80), (120, 130, 110)),
    ("Grass", (50, 115, 60), (75, 95, 70)),
    ("Basalt", (75, 60, 60), (60, 45, 45)),
]


def tree(x, z, zone):
    h = rng.uniform(9, 13) if zone == 0 else rng.uniform(15, 22)
    leaf = (80, 160, 70) if zone == 0 else (35, 120, 55)
    decor.append(part("Trunk", (2, h, 2), (x, h / 2, z), (110, 80, 55), "Wood"))
    for i, w in enumerate((10, 7, 4)):
        decor.append(part("Leaves", (w, 3, w), (x, h + i * 2.6, z), leaf, "Grass", rot=rng.uniform(0, 90)))


def rock(x, z, color):
    s = rng.uniform(4, 9)
    decor.append(part("Rock", (s, s * 0.8, s * 1.1), (x, s * 0.3, z), color, "Slate", rot=rng.uniform(0, 90)))


for i, (mat, color, wall) in enumerate(themes):
    cz = -i * ZONE
    ground.append(part(f"Ground{i+1}", (ZONE, 4, ZONE), (0, -2, cz), color, mat))
    for side in (-1, 1):
        walls.append(part("Wall", (6, 26, ZONE), (side * (HALF + 3), 11, cz), wall, "Rock"))
    # 먹이는 가운데 구역에만, 나무와 돌은 양쪽 가장자리에만 둔다
    if i == 0:
        areas.append(part("Zone1", (130, 1, 105), (0, 2, -33), (255, 255, 255)))
    else:
        areas.append(part(f"Zone{i+1}", (130, 1, 145), (0, 2, cz - 15), (255, 255, 255)))
    for side in (-1, 1):
        for k in range(9):
            x, z = side * rng.uniform(76, 92), cz - 88 + k * 22 + rng.uniform(-4, 4)
            if i < 2 and k % 3 != 2:
                tree(x, z, i)
            else:
                rock(x, z, wall)
for a in areas:
    a["properties"].update(Transparency=1, CanCollide=False, CanTouch=False, CanQuery=False)

# 앞뒤 벽과 지역 사이의 문 (문 폭 30)
walls.append(part("Wall", (212, 26, 6), (0, 11, HALF + 3), themes[0][2], "Rock"))
walls.append(part("Wall", (212, 26, 6), (0, 11, -2 * ZONE - HALF - 3), themes[2][2], "Rock"))
for g in (1, 2):
    z = -HALF - (g - 1) * ZONE
    for side in (-1, 1):
        walls.append(part("Wall", (85, 26, 6), (side * 57.5, 11, z), themes[g][2], "Rock"))
    walls.append(part("GateTop", (30, 2, 6), (0, 23, z), themes[g][2], "Rock"))
    gates.append(part(f"Gate{g+1}", (30, 22, 2), (0, 11, z), [(60, 200, 110), (255, 100, 40)][g - 1], "Glass", Transparency=0.4))

# 시작 장소
decor.append(part("Plaza", (90, 0.4, 50), (0, 0.2, 65), (215, 195, 150), "Sand"))
spawn = part("Spawn", (12, 1, 12), (0, 0.5, 78), (240, 240, 240), cls="SpawnLocation", Neutral=True, Duration=0)


def feed_pad(name, x, z):
    pads.append(part(name, (14, 1, 14), (x, 0.5, z), (255, 200, 60), "Neon"))
    decor.append(part("Bowl", (6, 2, 6), (x, 2, z), (150, 90, 60), "Wood"))
    decor.append(part("Meat", (3.6, 1.6, 3.6), (x, 3.4, z), (200, 90, 80), rot=30))


feed_pad("Pad1", 0, 48)
feed_pad("Pad2", 40, -ZONE + 80)
feed_pad("Pad3", 40, -2 * ZONE + 80)

# 커다란 알 장식
for x, col in ((-30, (190, 230, 170)), (-38, (170, 200, 240)), (30, (250, 190, 140)), (38, (240, 220, 130))):
    decor.append(part("Nest", (7, 1.4, 7), (x, 0.9, 72), (130, 95, 60), "Wood", rot=20))
    decor.append(part("Egg", (5, 5, 5), (x, 3.6, 72), col, Shape="Ball"))

# 화산: 뒤쪽 벽 바깥에 쌓은 계단 모양 산
for k in range(9):
    w = 150 - k * 14
    decor.append(part("Volcano", (w, 12, w), (0, 4 + k * 12, -590), (70 + k * 3, 50, 48), "Basalt", rot=k * 7))
decor.append(part("Lava", (30, 3, 30), (0, 112, -590), (255, 90, 20), "Neon", rot=56))
decor.append(part("LavaFall", (12, 104, 3), (0, 56, -512), (255, 110, 20), "Neon"))
for x, z, w, l in ((-68, -380, 8, 50), (68, -440, 8, 60), (-68, -460, 8, 30)):
    decor.append(part("LavaPool", (w, 0.3, l), (x, 0.15, z), (255, 90, 20), "Neon"))

model = {"className": "Folder", "children": [
    spawn, folder("Ground", ground), folder("Walls", walls), folder("Decor", decor),
    folder("FeedPads", pads), folder("Gates", gates), folder("FoodAreas", areas)]}
out = Path(__file__).resolve().parent.parent / "src" / "map.model.json"
out.write_text(json.dumps(model, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print("parts:", sum(len(f) for f in (ground, walls, decor, pads, gates, areas)) + 1)

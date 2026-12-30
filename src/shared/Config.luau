-- 게임의 숫자를 모아 둔 곳이에요. 여기 숫자만 바꿔도 게임이 달라져요!
local Config = {}

-- 플레이어
Config.BaseSpeed = 20 -- 처음 달리기 속도
Config.SpeedPerUpgrade = 2
Config.MaxSpeedUpgrade = 10
Config.SpeedCost = 40
Config.SpeedCostGrowth = 1.6

Config.BaseBag = 10 -- 처음 가방 크기
Config.BagPerUpgrade = 5
Config.MaxBagUpgrade = 20
Config.BagCost = 30
Config.BagCostGrowth = 1.45

-- 공룡 성장
Config.MaxLevel = 50
Config.BonusPerLevel = 0.1 -- 레벨마다 코인 +10%
Config.DuplicateLevels = 3 -- 이미 있는 공룡이 또 나오면 오르는 레벨

-- 환생
Config.RebirthLevel = 20 -- 데리고 있는 공룡이 이 레벨이면 환생 가능
Config.RebirthBonus = 0.5 -- 환생할 때마다 코인 +50%

-- 먹이
Config.FoodPerZone = 45
Config.FoodRespawnSeconds = 5

-- 지역. Cost는 여는 값, FoodValue는 먹이 하나의 영양
Config.Zones = {
	{ Name = "초원", Cost = 0, FoodName = "열매", FoodValue = 1, FoodColor = Color3.fromRGB(230, 50, 70) },
	{ Name = "정글", Cost = 100, FoodName = "고기", FoodValue = 5, FoodColor = Color3.fromRGB(190, 95, 60) },
	{ Name = "화산", Cost = 1500, FoodName = "불꽃 고기", FoodValue = 20, FoodColor = Color3.fromRGB(255, 150, 20) },
}

-- 공룡. Mult는 코인 배수
-- Shape는 "Four"(네 발) 또는 "Two"(두 발), Parts는 꾸미기 부품이에요.
Config.Dinos = {
	Triceratops = { Name = "트리케라톱스", Mult = 1, Shape = "Four", Neck = 0, Parts = { "Frill", "Horns" }, Color = Color3.fromRGB(110, 170, 90), Accent = Color3.fromRGB(240, 200, 120) },
	Stegosaurus = { Name = "스테고사우루스", Mult = 1.3, Shape = "Four", Neck = 0, Parts = { "Plates" }, Color = Color3.fromRGB(90, 150, 170), Accent = Color3.fromRGB(240, 130, 70) },
	Parasaurolophus = { Name = "파라사우롤로푸스", Mult = 1.8, Shape = "Two", Neck = 0.6, Parts = { "Crest" }, Color = Color3.fromRGB(200, 150, 90), Accent = Color3.fromRGB(200, 70, 70) },
	Brachiosaurus = { Name = "브라키오사우루스", Mult = 2.5, Shape = "Four", Neck = 3.5, Parts = {}, Color = Color3.fromRGB(120, 140, 200), Accent = Color3.fromRGB(200, 210, 240) },
	Ankylosaurus = { Name = "안킬로사우루스", Mult = 3.2, Shape = "Four", Neck = 0, Parts = { "Plates", "Club" }, Color = Color3.fromRGB(150, 110, 80), Accent = Color3.fromRGB(90, 70, 60) },
	Raptor = { Name = "랩터", Mult = 4.5, Shape = "Two", Neck = 0.8, Parts = { "Crest" }, Color = Color3.fromRGB(70, 160, 150), Accent = Color3.fromRGB(250, 220, 60) },
	Tyrannosaurus = { Name = "티라노사우루스", Mult = 6, Shape = "Two", Neck = 0.3, Parts = { "BigHead" }, Color = Color3.fromRGB(150, 70, 60), Accent = Color3.fromRGB(230, 190, 150) },
	Spinosaurus = { Name = "스피노사우루스", Mult = 8, Shape = "Two", Neck = 0.5, Parts = { "Sail" }, Color = Color3.fromRGB(80, 90, 150), Accent = Color3.fromRGB(240, 90, 60) },
	GoldenRex = { Name = "황금 티라노", Mult = 15, Shape = "Two", Neck = 0.3, Parts = { "BigHead", "Horns" }, Color = Color3.fromRGB(255, 200, 40), Accent = Color3.fromRGB(255, 245, 180) },
}
Config.StarterDino = "Triceratops"

-- 알. Zone은 이 알을 사려면 열려 있어야 하는 지역, Chance는 확률(%)이고 더해서 100이어야 해요.
Config.Eggs = {
	{ Name = "초원 알", Zone = 1, Cost = 50, Drops = {
		{ Dino = "Triceratops", Chance = 60 },
		{ Dino = "Stegosaurus", Chance = 30 },
		{ Dino = "Parasaurolophus", Chance = 10 },
	} },
	{ Name = "정글 알", Zone = 2, Cost = 400, Drops = {
		{ Dino = "Brachiosaurus", Chance = 60 },
		{ Dino = "Ankylosaurus", Chance = 30 },
		{ Dino = "Raptor", Chance = 10 },
	} },
	{ Name = "화산 알", Zone = 3, Cost = 3000, Drops = {
		{ Dino = "Tyrannosaurus", Chance = 60 },
		{ Dino = "Spinosaurus", Chance = 30 },
		{ Dino = "GoldenRex", Chance = 10 },
	} },
}

return Config

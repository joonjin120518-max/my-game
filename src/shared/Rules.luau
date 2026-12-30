-- 게임 규칙 계산. 화면이나 맵과 상관없는 순수한 계산만 있어요.
local Config = require(script.Parent.Config)

local Rules = {}

function Rules.newData()
	return {
		Coins = 0,
		BagUpgrade = 0,
		SpeedUpgrade = 0,
		Zone = 1, -- 열린 지역 중 가장 높은 번호
		Rebirths = 0,
		Equipped = Config.StarterDino,
		Dinos = { [Config.StarterDino] = { Level = 1, XP = 0 } },
		FoodCount = 0,
		FoodValue = 0,
	}
end

local function whole(value, low, high, default)
	if type(value) ~= "number" or value ~= value then
		return default
	end
	return math.clamp(math.floor(value), low, high)
end

-- 저장된 데이터를 불러올 때 빠지거나 이상한 값을 고쳐요.
function Rules.cleanData(saved)
	local data = Rules.newData()
	if type(saved) ~= "table" then
		return data
	end
	data.Coins = whole(saved.Coins, 0, 1e15, 0)
	data.BagUpgrade = whole(saved.BagUpgrade, 0, Config.MaxBagUpgrade, 0)
	data.SpeedUpgrade = whole(saved.SpeedUpgrade, 0, Config.MaxSpeedUpgrade, 0)
	data.Zone = whole(saved.Zone, 1, #Config.Zones, 1)
	data.Rebirths = whole(saved.Rebirths, 0, 1e6, 0)
	if type(saved.Dinos) == "table" then
		for id, dino in saved.Dinos do
			if Config.Dinos[id] and type(dino) == "table" then
				data.Dinos[id] = {
					Level = whole(dino.Level, 1, Config.MaxLevel, 1),
					XP = whole(dino.XP, 0, 1e9, 0),
				}
			end
		end
	end
	if type(saved.Equipped) == "string" and data.Dinos[saved.Equipped] then
		data.Equipped = saved.Equipped
	end
	return data
end

function Rules.bagSize(data)
	return Config.BaseBag + data.BagUpgrade * Config.BagPerUpgrade
end

function Rules.walkSpeed(data)
	return Config.BaseSpeed + data.SpeedUpgrade * Config.SpeedPerUpgrade
end

-- 다음 가격. 끝까지 올렸으면 nil
function Rules.bagCost(data)
	if data.BagUpgrade >= Config.MaxBagUpgrade then
		return nil
	end
	return math.floor(Config.BagCost * Config.BagCostGrowth ^ data.BagUpgrade)
end

function Rules.speedCost(data)
	if data.SpeedUpgrade >= Config.MaxSpeedUpgrade then
		return nil
	end
	return math.floor(Config.SpeedCost * Config.SpeedCostGrowth ^ data.SpeedUpgrade)
end

function Rules.xpNeeded(level)
	return math.floor(8 * level ^ 1.4)
end

function Rules.coinMult(data)
	local id = data.Equipped
	local level = data.Dinos[id].Level
	return Config.Dinos[id].Mult * (1 + Config.BonusPerLevel * (level - 1)) * (1 + Config.RebirthBonus * data.Rebirths)
end

function Rules.stageName(level)
	if level >= 20 then
		return "거대"
	elseif level >= 10 then
		return "어른"
	elseif level >= 5 then
		return "청소년"
	end
	return "아기"
end

function Rules.dinoScale(level)
	return 0.5 + 0.05 * level
end

function Rules.pickFood(data, zone)
	if zone > data.Zone then
		return false, "아직 열리지 않은 지역이에요!"
	end
	if data.FoodCount >= Rules.bagSize(data) then
		return false, "가방이 가득 찼어요! 먹이통으로 가세요"
	end
	data.FoodCount += 1
	data.FoodValue += Config.Zones[zone].FoodValue
	return true
end

-- 가방의 먹이를 모두 공룡에게 줘요. 번 코인과 오른 레벨 수를 돌려줘요.
function Rules.feed(data)
	local value = data.FoodValue
	if value <= 0 then
		return 0, 0
	end
	local coins = math.floor(value * Rules.coinMult(data))
	data.Coins += coins
	data.FoodCount = 0
	data.FoodValue = 0

	local dino = data.Dinos[data.Equipped]
	local before = dino.Level
	dino.XP += value
	while dino.Level < Config.MaxLevel and dino.XP >= Rules.xpNeeded(dino.Level) do
		dino.XP -= Rules.xpNeeded(dino.Level)
		dino.Level += 1
	end
	if dino.Level >= Config.MaxLevel then
		dino.XP = 0
	end
	return coins, dino.Level - before
end

local function pay(data, cost)
	if data.Coins < cost then
		return false, "코인이 부족해요! (" .. cost .. " 필요)"
	end
	data.Coins -= cost
	return true
end

function Rules.buyBag(data)
	local cost = Rules.bagCost(data)
	if not cost then
		return false, "가방이 이미 최고예요!"
	end
	local ok, why = pay(data, cost)
	if ok then
		data.BagUpgrade += 1
	end
	return ok, why or "가방이 커졌어요!"
end

function Rules.buySpeed(data)
	local cost = Rules.speedCost(data)
	if not cost then
		return false, "속도가 이미 최고예요!"
	end
	local ok, why = pay(data, cost)
	if ok then
		data.SpeedUpgrade += 1
	end
	return ok, why or "더 빨라졌어요!"
end

function Rules.unlockZone(data, zone)
	if zone <= data.Zone then
		return false, "이미 열린 지역이에요!"
	end
	if zone ~= data.Zone + 1 then
		return false, "앞 지역을 먼저 열어 주세요!"
	end
	local ok, why = pay(data, Config.Zones[zone].Cost)
	if ok then
		data.Zone = zone
	end
	return ok, why or (Config.Zones[zone].Name .. " 지역이 열렸어요!")
end

-- roll은 0 이상 100 미만의 무작위 숫자
function Rules.hatch(data, eggIndex, roll)
	local egg = Config.Eggs[eggIndex]
	if not egg then
		return false, "없는 알이에요"
	end
	if egg.Zone > data.Zone then
		return false, Config.Zones[egg.Zone].Name .. " 지역을 먼저 열어 주세요!"
	end
	local ok, why = pay(data, egg.Cost)
	if not ok then
		return false, why
	end

	local picked = egg.Drops[#egg.Drops].Dino
	local total = 0
	for _, drop in egg.Drops do
		total += drop.Chance
		if roll < total then
			picked = drop.Dino
			break
		end
	end

	local name = Config.Dinos[picked].Name
	local owned = data.Dinos[picked]
	if owned then
		owned.Level = math.min(owned.Level + Config.DuplicateLevels, Config.MaxLevel)
		return true, name .. "가 또 나왔어요! 레벨 +" .. Config.DuplicateLevels
	end
	data.Dinos[picked] = { Level = 1, XP = 0 }
	return true, "새 공룡! " .. name .. " (코인 x" .. Config.Dinos[picked].Mult .. ")"
end

function Rules.equip(data, id)
	if type(id) ~= "string" or not data.Dinos[id] then
		return false, "아직 없는 공룡이에요"
	end
	data.Equipped = id
	return true, Config.Dinos[id].Name .. "와 함께해요!"
end

function Rules.rebirth(data)
	if data.Dinos[data.Equipped].Level < Config.RebirthLevel then
		return false, "공룡이 레벨 " .. Config.RebirthLevel .. "이 되면 환생할 수 있어요!"
	end
	data.Rebirths += 1
	data.Coins = 0
	data.BagUpgrade = 0
	data.SpeedUpgrade = 0
	data.FoodCount = 0
	data.FoodValue = 0
	for _, dino in data.Dinos do
		dino.Level = 1
		dino.XP = 0
	end
	return true, "환생 성공! 이제 코인을 더 많이 벌어요"
end

return Rules

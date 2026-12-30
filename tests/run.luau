-- 실행: lune run tests/run.luau  (먼저 rojo build -o build/DinoSimulator.rbxlx)
-- 로블록스 없이 규칙을 검사하고, 가짜 플레이어로 서버와 화면 스크립트를 돌려 봐요.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local task = require("@lune/task")

local place = roblox.deserializePlace(fs.readFile("build/DinoSimulator.rbxlx"))
local Workspace = place:GetService("Workspace")
local Players = place:GetService("Players")
local ReplicatedStorage = place:GetService("ReplicatedStorage")

---------------------------------------------------------------- 가짜 로블록스 기능
-- Lune은 같은 물체도 매번 새 값으로 줄 수 있어서, 처음 본 값으로 통일해요.
local known = {}
local function same(object)
	local group = known[object.Name] or {}
	known[object.Name] = group
	for _, other in group do
		if other == object then
			return other
		end
	end
	table.insert(group, object)
	return object
end
local signals = {}
local function signal(object, name)
	object = same(object)
	signals[object] = signals[object] or {}
	local list = signals[object][name]
	if not list then
		list = {}
		signals[object][name] = list
	end
	return {
		Connect = function(_, callback)
			table.insert(list, callback)
		end,
	}
end
local function fire(object, name, ...)
	object = same(object)
	for _, callback in (signals[object] and signals[object][name]) or {} do
		callback(...)
	end
end
local function event(class, name)
	roblox.implementProperty(class, name, function(object)
		return signal(object, name)
	end)
end
event("BasePart", "Touched")
event("ProximityPrompt", "Triggered")
event("RemoteEvent", "OnServerEvent")
event("RemoteEvent", "OnClientEvent")
event("Players", "PlayerAdded")
event("Players", "PlayerRemoving")
event("Player", "CharacterAdded")
event("GuiButton", "Activated")
event("RunService", "RenderStepped")

local lastState, lastNotify
roblox.implementMethod("RemoteEvent", "FireClient", function(remote, _, value)
	if remote.Name == "State" then
		lastState = value
	else
		lastNotify = value
	end
	fire(remote, "OnClientEvent", value)
end)
local player, character
roblox.implementMethod("RemoteEvent", "FireServer", function(remote, ...)
	fire(remote, "OnServerEvent", player, ...)
end)
roblox.implementMethod("Players", "GetPlayers", function()
	return if player then { player } else {}
end)
roblox.implementMethod("Players", "GetPlayerFromCharacter", function(_, model)
	return if model == character then player else nil
end)
roblox.implementMethod("Instance", "WaitForChild", function(object, name)
	return object:FindFirstChild(name)
end)
roblox.implementMethod("Instance", "GetAttributeChangedSignal", function(object, name)
	return signal(object, "attribute_" .. name)
end)
roblox.implementMethod("Instance", "GetPropertyChangedSignal", function(object, name)
	return signal(object, "property_" .. name)
end)
Workspace.CurrentCamera.ViewportSize = roblox.Vector2.new(800, 360) -- 휴대폰 크기
roblox.implementMethod("Model", "ScaleTo", function() end)
roblox.implementMethod("Model", "PivotTo", function() end)
local closers = {}
roblox.implementMethod("DataModel", "BindToClose", function(_, callback)
	table.insert(closers, callback)
end)
local disk, storeWorks = {}, true
roblox.implementMethod("DataStoreService", "GetDataStore", function()
	return {
		GetAsync = function(_, key)
			assert(storeWorks, "store offline")
			return disk[key]
		end,
		SetAsync = function(_, key, value)
			disk[key] = serde.decode("json", serde.encode("json", value))
		end,
	}
end)

local loaded = {}
local env
local function run(object)
	local globals = table.clone(env)
	globals.script = object
	return luau.load(object.Source, { debugName = object:GetFullName(), environment = globals })()
end
-- 긴 대기는 하지 않아요.
local fakeTask = setmetatable({
	wait = function(seconds)
		if seconds and seconds > 60 then
			coroutine.yield()
		end
		return task.wait(0)
	end,
	delay = function(_, callback)
		return task.delay(0.05, callback)
	end,
}, { __index = task })
local clock = 0
env = {
	game = place,
	workspace = Workspace,
	task = fakeTask,
	os = { clock = function()
		clock += 1
		return clock
	end },
	Random = { new = function()
		return { NextNumber = function(_, low, high)
			return low + math.random() * (high - low)
		end }
	end },
	require = function(object)
		object = same(object)
		if loaded[object] == nil then
			loaded[object] = run(object)
		end
		return loaded[object]
	end,
}
for _, name in { "Instance", "Vector3", "Vector2", "CFrame", "Color3", "UDim", "UDim2", "Enum" } do
	env[name] = roblox[name]
end

---------------------------------------------------------------- 1. 규칙
local Shared = ReplicatedStorage.Shared
local Config = env.require(Shared.Config)
local Rules = env.require(Shared.Rules)

for _, egg in Config.Eggs do
	local total = 0
	for _, drop in egg.Drops do
		assert(Config.Dinos[drop.Dino], drop.Dino)
		total += drop.Chance
	end
	assert(total == 100, egg.Name .. " 확률 합이 100이 아님")
end

local d = Rules.newData()
for _ = 1, 10 do
	assert(Rules.pickFood(d, 1))
end
assert(not Rules.pickFood(d, 1), "가방이 넘침")
assert(not Rules.pickFood(Rules.newData(), 2), "잠긴 지역의 먹이를 주움")
local coins, levels = Rules.feed(d)
assert(coins == 10 and levels == 1 and d.Dinos.Triceratops.XP == 2 and d.FoodCount == 0)
assert(not Rules.buyBag(d) and d.Coins == 10, "코인 없이 구매됨")
assert(not Rules.unlockZone(d, 3), "지역을 건너뜀")
d.Coins = 1e6
assert(not Rules.hatch(d, 3, 0) and d.Coins == 1e6, "잠긴 알을 뽑음")
assert(not Rules.hatch(d, 99, 0) and not Rules.hatch(d, "x", 0) and not Rules.hatch(d, nil, 0))
assert(Rules.hatch(d, 1, 59.9) and d.Dinos.Triceratops.Level == 5, "중복 보너스")
assert(Rules.hatch(d, 1, 60) and d.Dinos.Stegosaurus)
assert(Rules.hatch(d, 1, 99.99) and d.Dinos.Parasaurolophus)
assert(not Rules.equip(d, "GoldenRex") and Rules.equip(d, "Stegosaurus"))
assert(not Rules.rebirth(d))
d.Dinos.Stegosaurus.Level = 20
assert(Rules.rebirth(d) and d.Coins == 0 and d.Rebirths == 1 and d.Dinos.Stegosaurus.Level == 1)
local fixed = Rules.cleanData({ Coins = 0 / 0, Zone = 99, Equipped = "Nope", Dinos = { Nope = {}, Raptor = { Level = 999 } } })
assert(fixed.Coins == 0 and fixed.Zone == 3 and fixed.Equipped == "Triceratops" and fixed.Dinos.Raptor.Level == 50)

-- 욕심쟁이 플레이어로 진행 속도를 어림해요 (먹이 하나 1.3초, 왕복 8초).
local s, seconds, log = Rules.newData(), 0, {}
while s.Rebirths == 0 and seconds < 36000 do
	while Rules.pickFood(s, s.Zone) do
		seconds += 1.3
	end
	seconds += 8
	Rules.feed(s)
	local zone = s.Zone
	if s.Zone < 3 then
		Rules.unlockZone(s, s.Zone + 1)
	end
	if s.Zone ~= zone then
		table.insert(log, string.format("지역%d %.0f분", s.Zone, seconds / 60))
	end
	local cost = Rules.bagCost(s)
	if cost and cost < s.Coins * 0.5 then
		Rules.buyBag(s)
	end
	Rules.rebirth(s)
end
assert(s.Rebirths == 1, "환생까지 갈 수 없음")
print("진행 속도:", table.concat(log, ", "), string.format("첫 환생 %.0f분", seconds / 60))

---------------------------------------------------------------- 2. 서버와 화면
local function join(id)
	player = roblox.Instance.new("Player")
	player.Name = "Tester"
	player.UserId = id
	local gui = roblox.Instance.new("PlayerGui")
	gui.Name = "PlayerGui"
	gui.Parent = player
	player.Parent = Players
	Players.LocalPlayer = player
	character = roblox.Instance.new("Model")
	local humanoid = roblox.Instance.new("Humanoid")
	humanoid.Parent = character
	local root = roblox.Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Parent = character
	character.Parent = Workspace
	player.Character = character
	return root
end
local function leave()
	fire(Players, "PlayerRemoving", player)
	player.Parent = nil
end

local hand = join(1)
run(place:GetService("ServerScriptService").Server.Main)
task.wait(0.1)
local Client = place:GetService("StarterPlayer").StarterPlayerScripts.Client
run(Client.Hud)
run(Client.Dinos)
fire(player, "CharacterAdded", character)
assert(lastState and lastState.Coins == 0)
assert(character.Humanoid.WalkSpeed == Config.BaseSpeed)

local foods = Workspace.Food:GetChildren()
assert(#foods == Config.FoodPerZone * 3)
for _, food in foods do
	if food.Name == "열매" then
		fire(food, "Touched", hand)
	end
end
assert(lastState.FoodCount == 10, "서버에서 먹이 줍기 실패")
fire(Workspace.Map.FeedPads.Pad1, "Touched", hand)
assert(lastState.Coins == 10 and player:GetAttribute("DinoLevel") == 2)
assert(player.leaderstats["코인"].Value == 10)

local prompt = Workspace.Map.Gates.Gate2:FindFirstChildOfClass("ProximityPrompt")
fire(prompt, "Triggered", player)
assert(lastState.Zone == 1, "코인 없이 문이 열림")
lastState.Coins = 1e6 -- 가짜 연결이라 서버 데이터와 같은 표예요
fire(prompt, "Triggered", player)
assert(lastState.Zone == 2 and Workspace.Map.Gates.Gate2.CanCollide == false)

-- 화면의 모든 버튼을 눌러 봐요.
local hud = player.PlayerGui.Hud
local function press(match)
	for _, object in hud:GetDescendants() do
		if object:IsA("TextButton") and string.find(object.Text, match, 1, true) then
			fire(object, "Activated")
			return
		end
	end
	error("버튼 없음: " .. match)
end
press("상점")
press("🪙")
assert(lastState.BagUpgrade + lastState.SpeedUpgrade >= 1)
press("알 뽑기")
press("🪙")
press("내 공룡")
press("데려가기")
press("환생")
local remote = ReplicatedStorage.Remotes.Action
for _, bad in { { nil }, { "Nope" }, { "Hatch" }, { "Hatch", 1.5 }, { "Hatch", 0 / 0 }, { "Equip", {} }, { "Equip", 3 } } do
	fire(remote, "OnServerEvent", player, bad[1], bad[2])
end

for id in Config.Dinos do
	player:SetAttribute("DinoType", id)
	fire(player, "attribute_DinoType")
	fire(place:GetService("RunService"), "RenderStepped", 1 / 60)
	assert(#Workspace.DinoModels:GetChildren() == 1)
end

-- 저장했다가 다시 들어와요.
local before = lastState.Coins
leave()
assert(disk.player_1.Coins == before)
join(1)
fire(Players, "PlayerAdded", player)
assert(lastState.Coins == before and lastState.Zone == 2, "저장된 기록이 돌아오지 않음")
leave()

-- 불러오기에 실패하면 기존 기록을 덮어쓰면 안 돼요.
storeWorks = false
join(1)
task.spawn(fire, Players, "PlayerAdded", player)
task.wait(0.3)
assert(lastState.Coins == 0 and string.find(lastNotify, "연습 모드"))
leave()
assert(disk.player_1.Coins == before, "실패 후 기록을 덮어씀")
for _, close in closers do
	close()
end

---------------------------------------------------------------- 3. 그림 확인용 부품 목록 (선택)
if process.args[1] then
	local builder = env.require(Shared.DinoBuilder)
	local out = { map = {}, dinos = {} }
	local function dump(part, list)
		if part.Transparency < 1 then
			table.insert(list, {
				size = { part.Size.X, part.Size.Y, part.Size.Z },
				cf = { part.CFrame:GetComponents() },
				color = { part.Color.R, part.Color.G, part.Color.B },
				alpha = 1 - part.Transparency,
				ball = part:IsA("Part") and part.Shape == roblox.Enum.PartType.Ball,
				neon = part.Material == roblox.Enum.Material.Neon,
			})
		end
	end
	for _, group in { Workspace.Map, Workspace.Food } do
		for _, object in group:GetDescendants() do
			if object:IsA("BasePart") then
				dump(object, out.map)
			end
		end
	end
	for id in Config.Dinos do
		out.dinos[id] = {}
		for _, object in builder.build(id):GetDescendants() do
			if object:IsA("BasePart") then
				dump(object, out.dinos[id])
			end
		end
	end
	fs.writeFile(process.args[1], serde.encode("json", out))
end

print("모든 검사 통과")
process.exit(0)

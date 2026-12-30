-- 서버: 먹이, 먹이통, 지역 문, 구매, 저장을 맡아요.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Remotes = ReplicatedStorage.Remotes
local Map = workspace.Map

local random = Random.new()
local sessions = {} -- [player] = { Data, CanSave, LastTouch, LastAction }

---------------------------------------------------------------- 저장
-- 로블록스에 게시하지 않은 게임에서는 저장소를 쓸 수 없어서 pcall로 감싸요.
local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore("DinoSimulator_v1")
end)

local function load(player)
	if not storeOk then
		return false, nil
	end
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return store:GetAsync("player_" .. player.UserId)
		end)
		if ok then
			return true, result
		end
		warn("[저장] 불러오기 실패:", result)
		if attempt < 3 then
			task.wait(1)
		end
	end
	return false, nil
end

local function save(player, session)
	-- 불러오기에 실패했다면 원래 기록을 덮어쓰지 않도록 저장하지 않아요.
	if not session.CanSave then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync("player_" .. player.UserId, session.Data)
	end)
	if not ok then
		warn("[저장] 저장 실패:", err)
	end
end

---------------------------------------------------------------- 화면에 알리기
local function notify(player, text)
	Remotes.Notify:FireClient(player, text)
end

local function refresh(player)
	local data = sessions[player].Data
	local dino = data.Dinos[data.Equipped]
	player:SetAttribute("DinoType", data.Equipped)
	player:SetAttribute("DinoLevel", dino.Level)
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		stats["공룡 레벨"].Value = dino.Level
		stats["코인"].Value = data.Coins
		stats["환생"].Value = data.Rebirths
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = Rules.walkSpeed(data)
	end
	Remotes.State:FireClient(player, data)
end

---------------------------------------------------------------- 맵
local function touchingPlayer(hit)
	local character = hit:FindFirstAncestorOfClass("Model")
	local player = character and Players:GetPlayerFromCharacter(character)
	if player and sessions[player] then
		return player, sessions[player]
	end
	return nil
end

-- 같은 알림이 계속 뜨지 않도록 1.5초에 한 번만 알려요.
local function notifySlowly(player, session, text)
	if os.clock() - session.LastTouch > 1.5 then
		session.LastTouch = os.clock()
		notify(player, text)
	end
end

local function addSign(part, text, height)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Sign"
	gui.Size = UDim2.fromScale(14, 3.5)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.MaxDistance = 150
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Parent = gui
	gui.Parent = part
end

local foodFolder = Instance.new("Folder")
foodFolder.Name = "Food"
foodFolder.Parent = workspace

local function randomSpot(area)
	local x = random:NextNumber(-area.Size.X / 2, area.Size.X / 2)
	local z = random:NextNumber(-area.Size.Z / 2, area.Size.Z / 2)
	return area.CFrame * CFrame.new(x, 0, z)
end

local function spawnFood(zone, area)
	local info = Config.Zones[zone]
	local food = Instance.new("Part")
	food.Name = info.FoodName
	food.Shape = Enum.PartType.Ball
	food.Size = Vector3.new(2, 2, 2)
	food.Color = info.FoodColor
	food.Material = if zone == 3 then Enum.Material.Neon else Enum.Material.SmoothPlastic
	food.Anchored = true
	food.CanCollide = false
	food.CFrame = randomSpot(area)

	local taken = false
	food.Touched:Connect(function(hit)
		if taken then
			return
		end
		local player, session = touchingPlayer(hit)
		if not player then
			return
		end
		local ok, why = Rules.pickFood(session.Data, zone)
		if not ok then
			notifySlowly(player, session, why)
			return
		end
		taken = true
		food.Transparency = 1
		food.CanTouch = false
		refresh(player)
		task.delay(Config.FoodRespawnSeconds, function()
			food.CFrame = randomSpot(area)
			food.Transparency = 0
			food.CanTouch = true
			taken = false
		end)
	end)
	food.Parent = foodFolder
end

for zone in Config.Zones do
	local area = Map.FoodAreas["Zone" .. zone]
	for _ = 1, Config.FoodPerZone do
		spawnFood(zone, area)
	end
end

for _, pad in Map.FeedPads:GetChildren() do
	addSign(pad, "🍖 먹이통\n여기서 공룡에게 먹이를 줘요", 7)
	pad.Touched:Connect(function(hit)
		local player, session = touchingPlayer(hit)
		if not player or session.Data.FoodCount == 0 then
			return
		end
		local coins, levels = Rules.feed(session.Data)
		refresh(player)
		if levels > 0 then
			local dino = session.Data.Dinos[session.Data.Equipped]
			notify(player, "공룡이 레벨 " .. dino.Level .. "로 자랐어요! 코인 +" .. coins)
		else
			notify(player, "냠냠! 코인 +" .. coins)
		end
	end)
end

for zone = 2, #Config.Zones do
	local info = Config.Zones[zone]
	local gate = Map.Gates["Gate" .. zone]
	addSign(gate, "🔒 " .. info.Name .. "\n" .. info.Cost .. " 코인", 0)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = info.Cost .. " 코인으로 열기"
	prompt.ObjectText = info.Name
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 22
	prompt.RequiresLineOfSight = false
	prompt.Parent = gate
	prompt.Triggered:Connect(function(player)
		local session = sessions[player]
		if session then
			local _, message = Rules.unlockZone(session.Data, zone)
			refresh(player)
			notify(player, message)
		end
	end)
end

---------------------------------------------------------------- 버튼 요청
local actions = {
	Bag = function(data)
		return Rules.buyBag(data)
	end,
	Speed = function(data)
		return Rules.buySpeed(data)
	end,
	Hatch = function(data, egg)
		return Rules.hatch(data, egg, random:NextNumber(0, 100))
	end,
	Equip = function(data, id)
		return Rules.equip(data, id)
	end,
	Rebirth = function(data)
		return Rules.rebirth(data)
	end,
}

Remotes.Action.OnServerEvent:Connect(function(player, name, value)
	local session = sessions[player]
	local action = type(name) == "string" and actions[name]
	if not session or not action or os.clock() - session.LastAction < 0.15 then
		return
	end
	if value ~= nil and type(value) ~= "string" and (type(value) ~= "number" or value ~= value) then
		return
	end
	session.LastAction = os.clock()
	local _, message = action(session.Data, value)
	refresh(player)
	notify(player, message)
end)

---------------------------------------------------------------- 들어오고 나가기
local function onJoin(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in { "공룡 레벨", "코인", "환생" } do
		local value = Instance.new("NumberValue")
		value.Name = name
		value.Parent = stats
	end
	stats.Parent = player

	local loaded, saved = load(player)
	if player.Parent ~= Players then
		return -- 불러오는 동안 나갔어요
	end
	sessions[player] = { Data = Rules.cleanData(saved), CanSave = loaded, LastTouch = 0, LastAction = 0 }

	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Humanoid", 10)
		if sessions[player] then
			refresh(player)
		end
	end)
	refresh(player)
	notify(player, if loaded then "먹이를 모아 공룡을 키워 보세요!" else "연습 모드: 지금은 기록이 저장되지 않아요")
end

Players.PlayerAdded:Connect(onJoin)
for _, player in Players:GetPlayers() do
	task.spawn(onJoin, player)
end

Players.PlayerRemoving:Connect(function(player)
	local session = sessions[player]
	sessions[player] = nil
	if session then
		save(player, session)
	end
end)

game:BindToClose(function()
	local waiting = 0
	for player, session in sessions do
		waiting += 1
		task.spawn(function()
			save(player, session)
			waiting -= 1
		end)
	end
	while waiting > 0 do
		task.wait()
	end
end)

task.spawn(function()
	while true do
		task.wait(120)
		for player, session in table.clone(sessions) do
			save(player, session)
		end
	end
end)

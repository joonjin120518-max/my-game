-- 화면: 코인과 가방 표시, 버튼, 상점 창, 알림
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Remotes = ReplicatedStorage.Remotes
local Map = workspace:WaitForChild("Map")

local DARK = Color3.fromRGB(35, 45, 60)
local GREEN = Color3.fromRGB(70, 180, 90)
local BLUE = Color3.fromRGB(60, 130, 220)
local ORANGE = Color3.fromRGB(235, 140, 50)
local PURPLE = Color3.fromRGB(150, 90, 210)
local GRAY = Color3.fromRGB(110, 115, 125)
local WHITE = Color3.new(1, 1, 1)

local state = nil
local openPanel = nil

local function make(class, props, parent)
	local object = Instance.new(class)
	for key, value in props do
		object[key] = value
	end
	object.Parent = parent
	return object
end

local function round(object, pixels)
	make("UICorner", { CornerRadius = UDim.new(0, pixels) }, object)
end

local function text(parent, props)
	local label = make("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextColor3 = WHITE,
		TextSize = 18,
		TextWrapped = true,
	}, parent)
	for key, value in props do
		label[key] = value
	end
	return label
end

local function button(parent, props, onClick)
	local object = make("TextButton", {
		Font = Enum.Font.GothamBold,
		TextColor3 = WHITE,
		TextSize = 18,
		TextWrapped = true,
		BorderSizePixel = 0,
	}, parent)
	for key, value in props do
		object[key] = value
	end
	round(object, 10)
	object.Activated:Connect(onClick)
	return object
end

local function short(number)
	if number >= 1e9 then
		return string.format("%.1fB", number / 1e9)
	elseif number >= 1e6 then
		return string.format("%.1fM", number / 1e6)
	elseif number >= 1e4 then
		return string.format("%.1fK", number / 1e3)
	end
	return tostring(math.floor(number))
end

local gui = make("ScreenGui", { Name = "Hud", ResetOnSpawn = false }, Players.LocalPlayer:WaitForChild("PlayerGui"))

-- 작은 화면(휴대폰)에서는 전체를 조금 줄여요.
local camera = workspace.CurrentCamera
if camera then
	local scale = make("UIScale", {}, gui)
	local function resize()
		local size = camera.ViewportSize
		scale.Scale = math.clamp(math.min(size.X / 900, size.Y / 560), 0.55, 1)
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
	resize()
end

---------------------------------------------------------------- 위쪽 정보
local top = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.fromOffset(360, 74),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.2,
}, gui)
round(top, 12)
local coinText = text(top, { Size = UDim2.new(0.5, 0, 0, 34), Text = "🪙 0" })
local bagText = text(top, { Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0.5, 0, 0, 34), Text = "🎒 0/0" })
local barBack = make("Frame", {
	Position = UDim2.fromOffset(12, 38),
	Size = UDim2.new(1, -24, 0, 26),
	BackgroundColor3 = Color3.fromRGB(20, 25, 35),
}, top)
round(barBack, 8)
local bar = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GREEN }, barBack)
round(bar, 8)
local levelText = text(barBack, { Size = UDim2.fromScale(1, 1), TextSize = 15, Text = "" })

---------------------------------------------------------------- 알림
local toast = text(gui, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 92),
	Size = UDim2.fromOffset(420, 40),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.15,
	Visible = false,
	ZIndex = 5,
})
round(toast, 10)
local toastId = 0
Remotes.Notify.OnClientEvent:Connect(function(message)
	toastId += 1
	local id = toastId
	toast.Text = message
	toast.Visible = true
	task.delay(2.5, function()
		if id == toastId then
			toast.Visible = false
		end
	end)
end)

---------------------------------------------------------------- 창
local panel = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.55),
	Size = UDim2.fromOffset(440, 340),
	BackgroundColor3 = DARK,
	Visible = false,
}, gui)
round(panel, 14)
local panelTitle = text(panel, { Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -72, 0, 36), TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left })
local list = make("ScrollingFrame", {
	Position = UDim2.fromOffset(12, 52),
	Size = UDim2.new(1, -24, 1, -64),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, panel)
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)

local function row(order, title, detail, buttonText, color, onClick)
	local frame = make("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, -10, 0, 78),
		BackgroundColor3 = Color3.fromRGB(50, 62, 80),
	}, list)
	round(frame, 10)
	text(frame, { Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -150, 0, 24), Text = title, TextXAlignment = Enum.TextXAlignment.Left })
	text(frame, {
		Position = UDim2.fromOffset(12, 30),
		Size = UDim2.new(1, -150, 0, 44),
		Text = detail,
		TextSize = 13,
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	button(frame, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(120, 48),
		Text = buttonText,
		TextSize = 16,
		BackgroundColor3 = color,
	}, onClick)
end

local function act(name, value)
	return function()
		Remotes.Action:FireServer(name, value)
	end
end

local function priceColor(cost)
	return if cost and state.Coins >= cost then GREEN else GRAY
end

local panels = {}

panels["상점"] = function()
	local bag, speed = Rules.bagCost(state), Rules.speedCost(state)
	row(1, "🎒 가방 키우기", "지금 " .. Rules.bagSize(state) .. "칸, 살 때마다 +" .. Config.BagPerUpgrade .. "칸", if bag then "🪙 " .. short(bag) else "최고!", priceColor(bag), act("Bag"))
	row(2, "👟 빨리 달리기", "지금 속도 " .. Rules.walkSpeed(state) .. ", 살 때마다 +" .. Config.SpeedPerUpgrade, if speed then "🪙 " .. short(speed) else "최고!", priceColor(speed), act("Speed"))
end

panels["알 뽑기"] = function()
	for index, egg in Config.Eggs do
		local odds = {}
		for _, drop in egg.Drops do
			table.insert(odds, Config.Dinos[drop.Dino].Name .. " " .. drop.Chance .. "%")
		end
		local open = egg.Zone <= state.Zone
		row(index, "🥚 " .. egg.Name, table.concat(odds, ", "), if open then "🪙 " .. short(egg.Cost) else "🔒 " .. Config.Zones[egg.Zone].Name, if open then priceColor(egg.Cost) else GRAY, act("Hatch", index))
	end
end

panels["내 공룡"] = function()
	local ids = {}
	for id in state.Dinos do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		return Config.Dinos[a].Mult > Config.Dinos[b].Mult
	end)
	for index, id in ids do
		local level = state.Dinos[id].Level
		local using = state.Equipped == id
		row(index, "🦖 " .. Config.Dinos[id].Name, Rules.stageName(level) .. ", 레벨 " .. level .. "\n코인 x" .. Config.Dinos[id].Mult, if using then "함께하는 중" else "데려가기", if using then GRAY else BLUE, act("Equip", id))
	end
end

panels["환생"] = function()
	local ready = state.Dinos[state.Equipped].Level >= Config.RebirthLevel
	row(1, "✨ 환생 " .. state.Rebirths .. "번", "공룡 레벨 " .. Config.RebirthLevel .. " 필요. 환생하면 코인 +" .. Config.RebirthBonus * 100 .. "%", if ready then "환생하기" else "아직 안 돼요", if ready then PURPLE else GRAY, act("Rebirth"))
	row(2, "무엇이 바뀌나요?", "코인, 가방, 속도, 공룡 레벨은 처음으로 돌아가고 공룡과 열린 지역은 그대로 남아요.", "알겠어요", BLUE, function()
		openPanel = nil
		panel.Visible = false
	end)
end

local function drawPanel()
	panel.Visible = openPanel ~= nil and state ~= nil
	if not panel.Visible then
		return
	end
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	panelTitle.Text = openPanel
	panels[openPanel]()
end

button(panel, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 8),
	Size = UDim2.fromOffset(38, 36),
	Text = "X",
	BackgroundColor3 = Color3.fromRGB(210, 70, 70),
}, function()
	openPanel = nil
	drawPanel()
end)

---------------------------------------------------------------- 왼쪽 버튼
for index, item in { { "상점", "🛒", GREEN }, { "알 뽑기", "🥚", ORANGE }, { "내 공룡", "🦖", BLUE }, { "환생", "✨", PURPLE } } do
	button(gui, {
		Position = UDim2.new(0, 12, 0.5, -130 + (index - 1) * 58),
		AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.fromOffset(120, 50),
		Text = item[2] .. " " .. item[1],
		BackgroundColor3 = item[3],
	}, function()
		openPanel = if openPanel == item[1] then nil else item[1]
		drawPanel()
	end)
end

---------------------------------------------------------------- 상태가 바뀔 때
Remotes.State.OnClientEvent:Connect(function(data)
	-- 먹이만 주웠을 때는 창을 다시 그리지 않아요.
	local onlyFood = state and state.FoodCount ~= data.FoodCount and state.Coins == data.Coins
	state = data

	local dino = data.Dinos[data.Equipped]
	local needed = Rules.xpNeeded(dino.Level)
	local full = dino.Level >= Config.MaxLevel
	coinText.Text = "🪙 " .. short(data.Coins)
	bagText.Text = "🎒 " .. data.FoodCount .. "/" .. Rules.bagSize(data)
	bar.Size = UDim2.fromScale(if full then 1 else math.clamp(dino.XP / needed, 0, 1), 1)
	levelText.Text = Config.Dinos[data.Equipped].Name .. " Lv." .. dino.Level .. if full then " (최고!)" else "  " .. dino.XP .. "/" .. needed

	-- 문은 내 화면에서만 열려요. 다른 친구는 각자 열어야 해요.
	for zone = 2, #Config.Zones do
		local gate = Map.Gates["Gate" .. zone]
		local open = zone <= data.Zone
		gate.CanCollide = not open
		gate.Transparency = if open then 1 else 0.4
		local prompt = gate:FindFirstChildOfClass("ProximityPrompt")
		local sign = gate:FindFirstChild("Sign")
		if prompt then
			prompt.Enabled = not open
		end
		if sign then
			sign.Enabled = not open
		end
	end

	if not onlyFood then
		drawPanel()
	end
end)

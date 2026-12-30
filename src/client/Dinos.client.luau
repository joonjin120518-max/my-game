-- 모든 플레이어의 공룡을 그리고, 주인을 따라다니게 해요.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Rules = require(ReplicatedStorage.Shared.Rules)
local DinoBuilder = require(ReplicatedStorage.Shared.DinoBuilder)

local folder = Instance.new("Folder")
folder.Name = "DinoModels"
folder.Parent = workspace

local pets = {} -- [player] = { Type, Level, Model, Legs, Scale, Label, CFrame, Walk }

local function remove(player)
	if pets[player] then
		pets[player].Model:Destroy()
		pets[player] = nil
	end
end

local function makeLabel(model)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(200, 44)
	gui.MaxDistance = 100
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 16
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.4
	label.Parent = gui
	gui.Parent = model.PrimaryPart
	return gui, label
end

local function update(player)
	local id = player:GetAttribute("DinoType")
	local level = player:GetAttribute("DinoLevel")
	if not id or not level or not Config.Dinos[id] then
		return
	end
	local pet = pets[player]
	if not pet or pet.Type ~= id then
		local oldCFrame = pet and pet.CFrame
		remove(player)
		local model, legs = DinoBuilder.build(id)
		local gui, label = makeLabel(model)
		pet = { Type = id, Model = model, Legs = legs, Gui = gui, Label = label, CFrame = oldCFrame, Walk = 0 }
		model.Parent = folder
		pets[player] = pet
	end
	if pet.Level ~= level then
		pet.Level = level
		pet.Scale = Rules.dinoScale(level)
		pet.Model:ScaleTo(pet.Scale)
		pet.Gui.StudsOffsetWorldSpace = Vector3.new(0, (6 + Config.Dinos[id].Neck) * pet.Scale + 1, 0)
		pet.Label.Text = Rules.stageName(level) .. " " .. Config.Dinos[id].Name .. "\nLv." .. level
	end
end

local function watch(player)
	player:GetAttributeChangedSignal("DinoType"):Connect(function()
		update(player)
	end)
	player:GetAttributeChangedSignal("DinoLevel"):Connect(function()
		update(player)
	end)
	update(player)
end

Players.PlayerAdded:Connect(watch)
Players.PlayerRemoving:Connect(remove)
for _, player in Players:GetPlayers() do
	watch(player)
end

RunService.RenderStepped:Connect(function(dt)
	for player, pet in pets do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid then
			continue
		end

		-- 주인의 오른쪽 뒤, 발바닥 높이. 클수록 더 떨어져서 따라와요.
		local feet = humanoid.HipHeight + root.Size.Y / 2
		local target = root.CFrame * CFrame.new(2 + 2 * pet.Scale, -feet, 3 + 3 * pet.Scale)
		local old = pet.CFrame
		if not old or (old.Position - target.Position).Magnitude > 60 then
			old = target
		end
		local now = old:Lerp(target, 1 - math.exp(-6 * dt))
		local moved = (now.Position - old.Position).Magnitude
		pet.CFrame = now

		pet.Walk += moved / pet.Scale * 1.3
		local speed = moved / math.max(dt, 1e-3)
		local swing = math.clamp(speed / 12, 0, 1) * 0.6
		local bob = math.abs(math.sin(pet.Walk)) * 0.2 * pet.Scale * math.clamp(speed / 12, 0, 1)

		pet.Model:PivotTo(now * CFrame.new(0, bob, 0))
		for _, leg in pet.Legs do
			local offset = CFrame.new(leg.Offset.Position * pet.Scale)
			leg.Part.CFrame = now * offset * CFrame.Angles(math.sin(pet.Walk + leg.Phase) * swing, 0, 0)
		end
	end
end)

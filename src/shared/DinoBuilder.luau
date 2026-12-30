-- 블록을 조립해서 공룡 모양을 만들어요. 앞쪽은 -Z 방향, 발바닥이 y = 0 이에요.
local Config = require(script.Parent.Config)

local DinoBuilder = {}

local WHITE = Color3.fromRGB(245, 240, 225)
local BLACK = Color3.fromRGB(25, 25, 30)

-- 돌려주는 값: 모델, 다리 목록 { Part, Offset, Phase }
function DinoBuilder.build(id)
	local info = Config.Dinos[id]
	local model = Instance.new("Model")
	model.Name = id
	local legs = {}

	local function add(name, size, cframe, color)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.CFrame = cframe
		part.Color = color
		part.Material = Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Parent = model
		return part
	end
	local function leg(size, position, phase)
		local offset = CFrame.new(position)
		table.insert(legs, { Part = add("Leg", size, offset, info.Color), Offset = offset, Phase = phase })
	end

	-- 보이지 않는 중심. 바닥 한가운데에 있어요.
	local root = add("Root", Vector3.new(0.2, 0.2, 0.2), CFrame.new(), info.Color)
	root.Transparency = 1
	model.PrimaryPart = root

	local has = {}
	for _, name in info.Parts do
		has[name] = true
	end

	local twoLegs = info.Shape == "Two"
	local bodyY = if twoLegs then 3 else 2.4
	local bodyLength = if twoLegs then 3.4 else 4.4
	local front = -bodyLength / 2

	add("Body", Vector3.new(2.2, 2, bodyLength), CFrame.new(0, bodyY, 0), info.Color)
	add("Belly", Vector3.new(1.8, 0.3, bodyLength - 0.6), CFrame.new(0, bodyY - 1.05, 0), info.Accent)
	add("Tail1", Vector3.new(1.4, 1.2, 1.8), CFrame.new(0, bodyY + 0.2, -front + 0.8), info.Color)
	add("Tail2", Vector3.new(0.8, 0.7, 1.8), CFrame.new(0, bodyY + 0.4, -front + 2.4), info.Color)

	if twoLegs then
		leg(Vector3.new(0.8, 2.2, 1.1), Vector3.new(-0.9, 1.1, 0.2), 0)
		leg(Vector3.new(0.8, 2.2, 1.1), Vector3.new(0.9, 1.1, 0.2), math.pi)
		add("Arm", Vector3.new(0.3, 0.9, 0.3), CFrame.new(-1.1, bodyY - 0.5, front + 0.2), info.Color)
		add("Arm", Vector3.new(0.3, 0.9, 0.3), CFrame.new(1.1, bodyY - 0.5, front + 0.2), info.Color)
	else
		leg(Vector3.new(0.8, 1.6, 0.8), Vector3.new(-0.8, 0.8, front + 0.7), 0)
		leg(Vector3.new(0.8, 1.6, 0.8), Vector3.new(0.8, 0.8, front + 0.7), math.pi)
		leg(Vector3.new(0.8, 1.6, 0.8), Vector3.new(-0.8, 0.8, -front - 0.7), math.pi)
		leg(Vector3.new(0.8, 1.6, 0.8), Vector3.new(0.8, 0.8, -front - 0.7), 0)
	end

	-- 목과 머리
	local neck = info.Neck
	local headY = bodyY + 0.7 + neck
	local headZ = front - 0.8 - neck * 0.25
	if neck > 0 then
		add("Neck", Vector3.new(1, neck + 1.4, 1), CFrame.new(0, bodyY + 0.4 + neck / 2, front - 0.2), info.Color)
	end
	local head = if has.BigHead then Vector3.new(1.9, 1.7, 2.5) else Vector3.new(1.4, 1.3, 1.8)
	add("Head", head, CFrame.new(0, headY, headZ), info.Color)
	add("Jaw", Vector3.new(head.X * 0.8, 0.3, head.Z * 0.9), CFrame.new(0, headY - head.Y / 2 - 0.1, headZ - 0.1), info.Accent)
	for _, side in { -1, 1 } do
		local x = side * head.X / 2
		add("Eye", Vector3.new(0.15, 0.45, 0.45), CFrame.new(x, headY + 0.2, headZ - 0.2), WHITE)
		add("Pupil", Vector3.new(0.2, 0.25, 0.25), CFrame.new(x, headY + 0.2, headZ - 0.3), BLACK)
	end
	local headTop = headY + head.Y / 2
	local headFront = headZ - head.Z / 2

	if has.Frill then
		add("Frill", Vector3.new(2.8, 2.2, 0.3), CFrame.new(0, headY + 0.5, headZ + head.Z / 2), info.Accent)
	end
	if has.Horns then
		for _, side in { -1, 1 } do
			add("Horn", Vector3.new(0.25, 0.25, 1.3), CFrame.new(side * 0.45, headTop + 0.3, headFront + 0.2) * CFrame.Angles(math.rad(35), 0, 0), WHITE)
		end
		add("Horn", Vector3.new(0.25, 0.6, 0.25), CFrame.new(0, headTop + 0.1, headFront + 0.2), WHITE)
	end
	if has.Crest then
		add("Crest", Vector3.new(0.35, 0.5, 1.8), CFrame.new(0, headTop + 0.3, headZ + 0.7) * CFrame.Angles(math.rad(25), 0, 0), info.Accent)
	end
	if has.Plates then
		for i = 0, 3 do
			local z = front + 0.6 + i * (bodyLength - 1.2) / 3
			for _, side in { -1, 1 } do
				add("Plate", Vector3.new(0.25, 1, 1), CFrame.new(side * 0.45, bodyY + 1.2, z) * CFrame.Angles(math.rad(45), 0, 0), info.Accent)
			end
		end
	end
	if has.Sail then
		for i = -2, 2 do
			local height = 2.6 - math.abs(i) * 0.6
			add("Sail", Vector3.new(0.25, height, 0.65), CFrame.new(0, bodyY + 1 + height / 2, i * 0.62), info.Accent)
		end
	end
	if has.Club then
		add("Club", Vector3.new(1.4, 1, 1.2), CFrame.new(0, bodyY + 0.4, -front + 3.6), info.Accent)
	end

	return model, legs
end

return DinoBuilder

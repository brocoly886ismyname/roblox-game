-- Rainbow Mountain Obby
-- A 100-level obstacle course switchbacking up a giant mountain.
-- 10 themed zones, a new gimmick every level, checkpoints every level,
-- a Magic Shop (rainbow flying carpet + speed coil) and calm music.

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TOTAL_STAGES = 100
local START_Y = 16
local HEIGHT_PER_STAGE = 3.4

-- ===== SHOP CONFIG =====
-- Create these as Developer Products in the Creator Dashboard
-- (your game -> Monetization -> Developer Products), set both to
-- 20 Robux, then paste the product IDs here. While an ID is 0,
-- the item is free in Studio so you can test it.
local CARPET_PRODUCT_ID = 3746744496
local COIL_PRODUCT_ID = 3746744796

Lighting.ClockTime = 14.5
Lighting.Brightness = 2
Lighting.Ambient = Color3.fromRGB(140, 140, 185)
Lighting.OutdoorAmbient = Color3.fromRGB(165, 165, 205)
Lighting.FogColor = Color3.fromRGB(175, 218, 255)
Lighting.FogStart = 350
Lighting.FogEnd = 1600

local oldCourse = workspace:FindFirstChild("NeonSkyObby")
if oldCourse then
	oldCourse:Destroy()
end
local course = Instance.new("Folder")
course.Name = "NeonSkyObby"
course.Parent = workspace

local checkpoints = {}

local zoneNames = {
	"Candy Clouds",
	"Lava Peaks",
	"Ocean Breeze",
	"Jungle Canopy",
	"Desert Dunes",
	"Ice Kingdom",
	"Neon City",
	"Rainbow Realm",
	"Volcano Core",
	"Space Station",
}
local zoneColors = {
	Color3.fromRGB(255, 130, 200),
	Color3.fromRGB(255, 85, 60),
	Color3.fromRGB(60, 180, 255),
	Color3.fromRGB(70, 205, 110),
	Color3.fromRGB(245, 200, 100),
	Color3.fromRGB(170, 235, 255),
	Color3.fromRGB(200, 90, 255),
	Color3.fromRGB(255, 120, 160),
	Color3.fromRGB(215, 70, 45),
	Color3.fromRGB(150, 170, 255),
}
local function zoneOf(stage)
	return math.clamp(math.ceil(stage / 10), 1, 10)
end
local function stageName(stage)
	return zoneNames[zoneOf(stage)]
end
local function stageColor(stage)
	return zoneColors[zoneOf(stage)]
end

local function getPlayerAndHumanoid(hit)
	local character = hit.Parent
	if not character then
		return nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil, nil
	end
	return Players:GetPlayerFromCharacter(character), humanoid
end

local function setMessage(player, text)
	player:SetAttribute("Message", text)
	player:SetAttribute("MessageAt", os.clock())
end

local function makePart(name, size, cframe, color, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = course
	return part
end

local function makeKill(part)
	part.Touched:Connect(function(hit)
		local player, humanoid = getPlayerAndHumanoid(hit)
		if not humanoid then
			return
		end
		if player and os.clock() < (player:GetAttribute("ProtectedUntil") or 0) then
			return
		end
		humanoid.Health = 0
	end)
	return part
end

local function makeSign(position, text, color, width)
	local anchor = makePart("Sign", Vector3.new(1, 1, 1), CFrame.new(position), color, Enum.Material.Neon)
	anchor.Transparency = 1
	anchor.CanCollide = false
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(width or 300, 72)
	gui.StudsOffset = Vector3.new(0, 2, 0)
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextStrokeColor3 = color
	label.TextStrokeTransparency = 0.2
	label.Parent = gui
	return anchor
end

-- ===== Sky effects =====
local atmosphere = Instance.new("Atmosphere")
atmosphere.Density = 0.2
atmosphere.Offset = 0.25
atmosphere.Color = Color3.fromRGB(205, 232, 255)
atmosphere.Decay = Color3.fromRGB(125, 175, 235)
atmosphere.Parent = Lighting
local bloom = Instance.new("BloomEffect")
bloom.Intensity = 0.55
bloom.Size = 32
bloom.Threshold = 0.85
bloom.Parent = Lighting
local sunRays = Instance.new("SunRaysEffect")
sunRays.Intensity = 0.07
sunRays.Spread = 0.7
sunRays.Parent = Lighting
local colorCorrection = Instance.new("ColorCorrectionEffect")
colorCorrection.Saturation = 0.18
colorCorrection.Contrast = 0.06
colorCorrection.Parent = Lighting

-- ===== Tower geometry =====
local function stagePosition(stage)
	-- Switchback path: 10 levels per row, direction flips each row,
	-- climbing higher and higher up the mountain.
	local row = math.floor((stage - 1) / 10)
	local col = (stage - 1) % 10
	local direction = (row % 2 == 0) and 1 or -1
	local x = direction * (-153 + col * 34)
	local z = row * 44 - 198
	local y = START_Y + (stage - 1) * 3.1
	return Vector3.new(x, y, z), row, col
end

local function facingCFrame(position, target)
	local flatTarget = Vector3.new(target.X, position.Y, target.Z)
	if (flatTarget - position).Magnitude < 0.01 then
		return CFrame.new(position)
	end
	return CFrame.lookAt(position, flatTarget)
end

-- ===== Checkpoints and gimmicks =====
local function makeCheckpoint(stage, position, nextPosition)
	local color = stageColor(stage)
	local checkpointSize = 12 - 4 * ((stage - 1) / (TOTAL_STAGES - 1))
	makePart(
		"Checkpoint" .. stage,
		Vector3.new(checkpointSize, 1, checkpointSize),
		facingCFrame(position, nextPosition),
		color,
		Enum.Material.SmoothPlastic
	)
	local pad = makePart(
		"CheckpointPad" .. stage,
		Vector3.new(6, 0.4, 6),
		facingCFrame(position + Vector3.new(0, 0.7, 0), nextPosition),
		Color3.fromRGB(255, 255, 255),
		Enum.Material.Neon
	)
	pad.CanCollide = false
	if stage == 1 or stage % 10 == 1 or stage == TOTAL_STAGES then
		makeSign(
			position + Vector3.new(0, 7, 0),
			"LEVEL " .. stage .. "\n" .. stageName(stage),
			color
		)
	end
	local spawnPos = position + Vector3.new(0, 3, 0)
	checkpoints[stage] = facingCFrame(spawnPos, nextPosition + Vector3.new(0, 3, 0))
	pad.Touched:Connect(function(hit)
		local player = getPlayerAndHumanoid(hit)
		if not player then
			return
		end
		local leaderstats = player:FindFirstChild("leaderstats")
		local stageValue = leaderstats and leaderstats:FindFirstChild("Stage")
		if stageValue and stage > stageValue.Value then
			stageValue.Value = stage
			setMessage(player, "Level " .. stage .. " - " .. stageName(stage) .. "!")
			local sparkles = Instance.new("ParticleEmitter")
			sparkles.Color = ColorSequence.new(color)
			sparkles.Rate = 0
			sparkles.Lifetime = NumberRange.new(0.6, 1)
			sparkles.Speed = NumberRange.new(8, 14)
			sparkles.SpreadAngle = Vector2.new(180, 180)
			sparkles.Parent = pad
			sparkles:Emit(35)
			task.delay(2, function()
				sparkles:Destroy()
			end)
		end
	end)
end

local function makeBouncePad(position, nextPosition, color)
	local pad = makePart(
		"BouncePad",
		Vector3.new(5, 0.6, 5),
		facingCFrame(position + Vector3.new(0, 0.8, 0), nextPosition),
		Color3.fromRGB(255, 230, 0),
		Enum.Material.Neon
	)
	pad.CanCollide = false
	local direction = (nextPosition - position)
	direction = Vector3.new(direction.X, 0, direction.Z).Unit
	pad.Touched:Connect(function(hit)
		local player, humanoid = getPlayerAndHumanoid(hit)
		if not player or not humanoid then
			return
		end
		local now = os.clock()
		if now - (player:GetAttribute("LastBounce") or 0) < 0.6 then
			return
		end
		player:SetAttribute("LastBounce", now)
		local root = hit.Parent:FindFirstChild("HumanoidRootPart")
		if root then
			root.AssemblyLinearVelocity = direction * 27 + Vector3.new(0, 72, 0)
		end
	end)
	return pad
end

local function makeSpeedPad(position, nextPosition)
	local pad = makePart(
		"SpeedPad",
		Vector3.new(5, 0.6, 6),
		facingCFrame(position + Vector3.new(0, 0.8, 0), nextPosition),
		Color3.fromRGB(0, 255, 170),
		Enum.Material.Neon
	)
	pad.CanCollide = false
	pad.Touched:Connect(function(hit)
		local player, humanoid = getPlayerAndHumanoid(hit)
		if not player or not humanoid then
			return
		end
		humanoid.WalkSpeed = 34
		player:SetAttribute("SpeedUntil", os.clock() + 3)
		task.delay(3, function()
			if humanoid.Parent and os.clock() >= (player:GetAttribute("SpeedUntil") or 0) then
				humanoid.WalkSpeed = 16
			end
		end)
	end)
	return pad
end

-- Build all 100 levels
local positions = {}
for stage = 1, TOTAL_STAGES + 1 do
	if stage <= TOTAL_STAGES then
		positions[stage] = stagePosition(stage)
	else
		local last = positions[TOTAL_STAGES]
		local prev = positions[TOTAL_STAGES - 1]
		positions[stage] = last + (last - prev) + Vector3.new(0, 2, 0)
	end
end

-- Start island and spawn
local startPos = positions[1]
local startIsland = makePart(
	"StartIsland",
	Vector3.new(30, 3, 30),
	facingCFrame(startPos + Vector3.new(0, -1.6, 0), positions[2]),
	Color3.fromRGB(90, 200, 120),
	Enum.Material.Grass
)
startIsland.CanCollide = true
makeSign(
	startPos + Vector3.new(0, 13, 0),
	"RAINBOW MOUNTAIN OBBY\n100 levels to the crown!",
	Color3.fromRGB(0, 200, 255),
	420
)
for _, descendant in ipairs(workspace:GetDescendants()) do
	if descendant:IsA("SpawnLocation") then
		descendant:Destroy()
	end
end
local spawn = Instance.new("SpawnLocation")
spawn.Name = "ObbySpawn"
spawn.Size = Vector3.new(6, 1, 6)
spawn.CFrame = facingCFrame(startPos + Vector3.new(0, 1, 0), positions[2])
spawn.Color = Color3.fromRGB(0, 200, 255)
spawn.Material = Enum.Material.Neon
spawn.Anchored = true
spawn.Neutral = true
spawn.Duration = 0
spawn.Parent = course

for stage = 1, TOTAL_STAGES do
	local from = positions[stage]
	local to = positions[stage + 1]
	local color = stageColor(stage)
	makeCheckpoint(stage, from, to)

	local gimmick = stage % 10
	local difficulty = (stage - 1) / (TOTAL_STAGES - 1)
	local baseSize = 7.5 - 4.6 * difficulty
	local direction = (to - from)
	local flatDirection = Vector3.new(direction.X, 0, direction.Z).Unit
	local sideDirection = Vector3.new(-flatDirection.Z, 0, flatDirection.X)

	if gimmick == 3 then
		makeSpeedPad(from, to)
	end

	for step = 1, 3 do
		local t = step / 4
		local pos = from:Lerp(to, t)
		if step ~= 2 then
			local zigzag = (step == 1) and 1 or -1
			pos += sideDirection * zigzag * difficulty * 4.5
		end
		local size = baseSize
		if gimmick == 4 then
			size = baseSize * 0.58
		end
		local width = size
		local depth = size
		if gimmick == 5 and step == 2 then
			width = 2
			depth = 11
		end
		local block = makePart(
			"Level" .. stage .. "Block" .. step,
			Vector3.new(width, 1, depth),
			facingCFrame(pos, to),
			color,
			Enum.Material.SmoothPlastic
		)

		if gimmick == 8 then
			block.Material = Enum.Material.Ice
			block.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.04, 0.2, 1, 1)
		elseif gimmick == 1 and step == 2 then
			-- Vanishing block
			local offset = (stage % 5) * 0.5
			task.spawn(function()
				task.wait(offset)
				while block.Parent do
					block.Transparency = 0
					block.CanCollide = true
					task.wait(2.9 - difficulty * 1.5)
					block.Transparency = 0.55
					task.wait(0.6)
					block.Transparency = 1
					block.CanCollide = false
					task.wait(1.4)
				end
			end)
		elseif gimmick == 2 and step == 2 then
			-- Spinning kill bar
			local bar = makePart(
				"SpinnerBar",
				Vector3.new(1.2, 1.2, 11 + difficulty * 6),
				CFrame.new(pos + Vector3.new(0, 1.6, 0)),
				Color3.fromRGB(255, 40, 40),
				Enum.Material.Neon
			)
			makeKill(bar)
			local center = bar.Position
			local angle = stage
			RunService.Heartbeat:Connect(function(deltaTime)
				angle += deltaTime * (0.9 + difficulty * 1.3)
				bar.CFrame = CFrame.new(center) * CFrame.Angles(0, angle, 0)
			end)
		elseif gimmick == 6 and step == 2 then
			-- Moving ferry block
			local startCFrame = block.CFrame
			local tween = TweenService:Create(
				block,
				TweenInfo.new(2.7 - difficulty * 1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ CFrame = startCFrame + sideDirection * 7 }
			)
			tween:Play()
		elseif gimmick == 7 and step == 2 then
			-- Blinking laser wall beside the block
			local laserPos = pos + flatDirection * 4 + Vector3.new(0, 3.5, 0)
			local laser = makePart(
				"Laser",
				Vector3.new(9, 7, 0.7),
				facingCFrame(laserPos, to),
				Color3.fromRGB(255, 0, 80),
				Enum.Material.Neon
			)
			laser.Transparency = 0.25
			laser.CanCollide = false
			makeKill(laser)
			task.spawn(function()
				task.wait((stage % 4) * 0.4)
				while laser.Parent do
					laser.Transparency = 0.25
					laser.CanTouch = true
					task.wait(1.3 + difficulty * 1.1)
					laser.Transparency = 0.9
					laser.CanTouch = false
					task.wait(1.4 - difficulty * 0.7)
				end
			end)
		elseif gimmick == 9 and step ~= 2 then
			-- Lava strip across the block
			local strip = makePart(
				"LavaStrip",
				Vector3.new(size, 0.5, 1.6),
				facingCFrame(pos + Vector3.new(0, 0.75, 0), to),
				Color3.fromRGB(255, 80, 0),
				Enum.Material.Neon
			)
			strip.CanCollide = false
			makeKill(strip)
		elseif gimmick == 0 and step == 1 then
			makeBouncePad(pos, to, color)
		end
	end
end


-- ===== Map decorations: themed props for every zone =====
local function propPart(name, size, position, color, material, shape)
	local part = makePart(name, size, CFrame.new(position), color, material)
	if shape then
		part.Shape = shape
	end
	part.CanCollide = false
	return part
end

local function addTree(pos, leafColor)
	propPart("TreeTrunk", Vector3.new(1.4, 6, 1.4), pos + Vector3.new(0, 3, 0),
		Color3.fromRGB(110, 75, 45), Enum.Material.Wood)
	propPart("TreeLeaves", Vector3.new(7, 7, 7), pos + Vector3.new(0, 9, 0),
		leafColor, Enum.Material.Grass, Enum.PartType.Ball)
end

local function addProp(zone, pos)
	if zone == 1 then -- Candy Clouds: lollipops
		propPart("LollipopStick", Vector3.new(0.7, 8, 0.7), pos + Vector3.new(0, 4, 0),
			Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic)
		propPart("Lollipop", Vector3.new(5.5, 5.5, 1), pos + Vector3.new(0, 10, 0),
			Color3.fromRGB(255, 90, 180), Enum.Material.Neon, Enum.PartType.Ball)
	elseif zone == 2 then -- Lava Peaks: glowing rocks
		propPart("LavaRock", Vector3.new(6, 5, 6), pos + Vector3.new(0, 2, 0),
			Color3.fromRGB(70, 60, 65), Enum.Material.Slate, Enum.PartType.Ball)
		propPart("LavaGlow", Vector3.new(3, 2, 3), pos + Vector3.new(0, 5, 0),
			Color3.fromRGB(255, 100, 0), Enum.Material.Neon, Enum.PartType.Ball)
	elseif zone == 3 then -- Ocean Breeze: palm trees
		propPart("PalmTrunk", Vector3.new(1.2, 9, 1.2), pos + Vector3.new(0, 4.5, 0),
			Color3.fromRGB(160, 120, 80), Enum.Material.Wood)
		propPart("PalmLeaves", Vector3.new(9, 2.5, 9), pos + Vector3.new(0, 10, 0),
			Color3.fromRGB(60, 200, 110), Enum.Material.Grass, Enum.PartType.Ball)
	elseif zone == 4 then -- Jungle Canopy
		addTree(pos, Color3.fromRGB(40, 170, 80))
	elseif zone == 5 then -- Desert Dunes: cactus
		propPart("Cactus", Vector3.new(2, 8, 2), pos + Vector3.new(0, 4, 0),
			Color3.fromRGB(70, 180, 90), Enum.Material.SmoothPlastic)
		propPart("CactusArm", Vector3.new(1.2, 3.5, 1.2), pos + Vector3.new(1.8, 5.5, 0),
			Color3.fromRGB(70, 180, 90), Enum.Material.SmoothPlastic)
		propPart("CactusFlower", Vector3.new(1.6, 1.6, 1.6), pos + Vector3.new(0, 8.6, 0),
			Color3.fromRGB(255, 120, 180), Enum.Material.Neon, Enum.PartType.Ball)
	elseif zone == 6 then -- Ice Kingdom: snowy pines
		propPart("PineTrunk", Vector3.new(1.2, 4, 1.2), pos + Vector3.new(0, 2, 0),
			Color3.fromRGB(100, 70, 45), Enum.Material.Wood)
		propPart("PineLeaves", Vector3.new(6.5, 9, 6.5), pos + Vector3.new(0, 8, 0),
			Color3.fromRGB(90, 190, 170), Enum.Material.Grass, Enum.PartType.Ball)
		propPart("PineSnow", Vector3.new(4, 3, 4), pos + Vector3.new(0, 12, 0),
			Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	elseif zone == 7 then -- Neon City: glowing mini buildings
		propPart("NeonBuilding", Vector3.new(6, 14, 6), pos + Vector3.new(0, 7, 0),
			Color3.fromRGB(45, 45, 80), Enum.Material.SmoothPlastic)
		propPart("NeonRoof", Vector3.new(6.6, 1, 6.6), pos + Vector3.new(0, 14.5, 0),
			Color3.fromRGB(0, 230, 255), Enum.Material.Neon)
		propPart("NeonWindow", Vector3.new(4, 8, 0.4), pos + Vector3.new(0, 7, 3.1),
			Color3.fromRGB(255, 220, 120), Enum.Material.Neon)
	elseif zone == 8 then -- Rainbow Realm: mini rainbow arches
		local archColors = {
			Color3.fromRGB(255, 80, 80),
			Color3.fromRGB(255, 200, 0),
			Color3.fromRGB(80, 255, 120),
			Color3.fromRGB(80, 160, 255),
		}
		for band, color in ipairs(archColors) do
			local radius = 8 - band * 1.1
			for step = 0, 8 do
				local angle = math.rad(step * 22.5)
				propPart("MiniRainbow", Vector3.new(1.4, 1.4, 1.4),
					pos + Vector3.new(math.cos(angle) * radius, math.sin(angle) * radius, 0),
					color, Enum.Material.Neon, Enum.PartType.Ball)
			end
		end
	elseif zone == 9 then -- Volcano Core: mini volcanoes
		propPart("Volcano", Vector3.new(9, 8, 9), pos + Vector3.new(0, 3, 0),
			Color3.fromRGB(90, 70, 70), Enum.Material.Slate, Enum.PartType.Ball)
		propPart("VolcanoTop", Vector3.new(4, 2, 4), pos + Vector3.new(0, 7.5, 0),
			Color3.fromRGB(255, 90, 0), Enum.Material.Neon, Enum.PartType.Ball)
	else -- Space Station: planets with rings
		propPart("Planet", Vector3.new(7, 7, 7), pos + Vector3.new(0, 8, 0),
			Color3.fromRGB(150, 170, 255), Enum.Material.Neon, Enum.PartType.Ball)
		for step = 0, 11 do
			local angle = math.rad(step * 30)
			propPart("PlanetRing", Vector3.new(1.2, 0.5, 1.2),
				pos + Vector3.new(math.cos(angle) * 6, 8 + math.sin(angle) * 1.6, math.sin(angle) * 3),
				Color3.fromRGB(255, 220, 150), Enum.Material.Neon)
		end
	end
end

for stage = 1, TOTAL_STAGES, 2 do
	local pos = positions[stage]
	local nextPos = positions[stage + 1]
	local direction = nextPos - pos
	local flat = Vector3.new(direction.X, 0, direction.Z).Unit
	local side = Vector3.new(-flat.Z, 0, flat.X)
	local sideSign = ((stage / 2) % 2 == 0) and 1 or -1
	-- Floating island underside beneath each checkpoint
	local underside = propPart(
		"CheckpointIsland",
		Vector3.new(13, 8, 13),
		pos + Vector3.new(0, -4.5, 0),
		Color3.fromRGB(130, 100, 75),
		Enum.Material.Slate,
		Enum.PartType.Ball
	)
	underside.CanCollide = false
	addProp(zoneOf(stage), pos + side * sideSign * 13 + Vector3.new(0, -1, 0))
	-- Glowing lanterns guiding the path
	local lantern = propPart(
		"Lantern",
		Vector3.new(1.3, 1.3, 1.3),
		pos + side * -sideSign * 8 + Vector3.new(0, 4.5, 0),
		stageColor(stage),
		Enum.Material.Neon,
		Enum.PartType.Ball
	)
	lantern.CanCollide = false
end

local grantItem -- defined in the shop section below

-- ===== Crown finish at the top =====
local finishPos = positions[TOTAL_STAGES + 1]
local finishPlatform = makePart(
	"FinishPlatform",
	Vector3.new(24, 1.5, 24),
	facingCFrame(finishPos, Vector3.new(0, finishPos.Y, 0)),
	Color3.fromRGB(255, 215, 0),
	Enum.Material.Neon
)
finishPlatform.CanCollide = true
makeSign(finishPos + Vector3.new(0, 11, 0), "YOU WIN!\nTop of the tower!", Color3.fromRGB(255, 200, 40), 420)
for _, offset in ipairs({ Vector3.new(-9, 0, -9), Vector3.new(9, 0, -9), Vector3.new(-9, 0, 9), Vector3.new(9, 0, 9) }) do
	local towerPart = makePart(
		"CastleTower",
		Vector3.new(4, 18, 4),
		CFrame.new(finishPos + offset + Vector3.new(0, 9, 0)),
		Color3.fromRGB(215, 205, 235),
		Enum.Material.Brick
	)
	towerPart.CanCollide = false
	local roof = makePart(
		"CastleRoof",
		Vector3.new(6, 6, 6),
		CFrame.new(finishPos + offset + Vector3.new(0, 20, 0)),
		Color3.fromRGB(255, 90, 160),
		Enum.Material.SmoothPlastic
	)
	roof.Shape = Enum.PartType.Ball
	roof.CanCollide = false
end
local crown = makePart(
	"Crown",
	Vector3.new(6, 3.5, 6),
	CFrame.new(finishPos + Vector3.new(0, 13, 0)),
	Color3.fromRGB(255, 215, 0),
	Enum.Material.Neon
)
crown.CanCollide = false
RunService.Heartbeat:Connect(function(deltaTime)
	crown.CFrame = crown.CFrame * CFrame.Angles(0, deltaTime * 1.5, 0)
end)
local fireworks = Instance.new("ParticleEmitter")
fireworks.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 230, 0)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(80, 200, 255)),
})
fireworks.Rate = 0
fireworks.Lifetime = NumberRange.new(1, 1.8)
fireworks.Speed = NumberRange.new(28, 45)
fireworks.SpreadAngle = Vector2.new(180, 180)
fireworks.Parent = crown

local winPad = makePart(
	"WinPad",
	Vector3.new(9, 0.5, 9),
	CFrame.new(finishPos + Vector3.new(0, 1, 0)),
	Color3.fromRGB(255, 255, 255),
	Enum.Material.Neon
)
winPad.CanCollide = false
winPad.Touched:Connect(function(hit)
	local player = getPlayerAndHumanoid(hit)
	if not player or player:GetAttribute("Won") then
		return
	end
	player:SetAttribute("Won", true)
	player:SetAttribute("FinishAt", os.time())
	local leaderstats = player:FindFirstChild("leaderstats")
	local wins = leaderstats and leaderstats:FindFirstChild("Wins")
	if wins then
		wins.Value += 1
	end
	local alreadyOwnedCoil = player:GetAttribute("OwnsCoil")
	grantItem(player, "coil")
	if alreadyOwnedCoil then
		setMessage(player, "YOU WIN! You climbed all 100 levels!")
	else
		setMessage(player, "YOU WIN! Free Speed Coil unlocked!")
	end
	fireworks:Emit(220)
	task.delay(6, function()
		if not player.Parent then
			return
		end
		local stageValue = leaderstats and leaderstats:FindFirstChild("Stage")
		if stageValue then
			stageValue.Value = 1
		end
		player:SetAttribute("Won", false)
		player:SetAttribute("RunStart", os.time())
		player:SetAttribute("FinishAt", 0)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = checkpoints[1]
		end
		setMessage(player, "New climb - beat your time!")
	end)
end)

-- ===== SHOP: Rainbow Flying Carpet + Speed Coil (Robux) =====
local shopRemote = Instance.new("RemoteEvent")
shopRemote.Name = "ShopPurchase"
shopRemote.Parent = ReplicatedStorage

local shopStore = nil
pcall(function()
	shopStore = DataStoreService:GetDataStore("NeonSkyObbyShop_v1")
end)

local function makeCarpetTool()
	local tool = Instance.new("Tool")
	tool.Name = "RainbowCarpet"
	tool.ToolTip = "Rainbow Flying Carpet - click to fly!"
	tool.RequiresHandle = false
	return tool
end

local function makeCoilTool()
	local tool = Instance.new("Tool")
	tool.Name = "SpeedCoil"
	tool.ToolTip = "Speed Coil - run super fast!"
	tool.RequiresHandle = false
	local equipped = false
	local equippedHumanoid = nil
	local function rampSpeed(humanoid, target)
		task.spawn(function()
			while humanoid.Parent and math.abs(humanoid.WalkSpeed - target) > 0.4 do
				local step = (target - humanoid.WalkSpeed) * 0.22
				humanoid.WalkSpeed += step
				task.wait(0.02)
			end
			if humanoid.Parent then
				humanoid.WalkSpeed = target
			end
		end)
	end
	tool.Equipped:Connect(function()
		equipped = true
		local character = tool.Parent
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		equippedHumanoid = humanoid
		if humanoid then
			humanoid.UseJumpPower = true
			humanoid.JumpPower = 68
			rampSpeed(humanoid, 42)
		end
	end)
	tool.Unequipped:Connect(function()
		equipped = false
		-- tool.Parent is the Backpack now, so use the humanoid captured on equip
		local humanoid = equippedHumanoid
		equippedHumanoid = nil
		if humanoid and humanoid.Parent and not equipped then
			humanoid.JumpPower = 50
			rampSpeed(humanoid, 16)
		end
	end)
	return tool
end

local function playerHasTool(player, toolName)
	local backpack = player:FindFirstChild("Backpack")
	if backpack and backpack:FindFirstChild(toolName) then
		return true
	end
	local character = player.Character
	if character and character:FindFirstChild(toolName) then
		return true
	end
	return false
end

local function giveTool(player, item)
	local toolName = (item == "carpet") and "RainbowCarpet" or "SpeedCoil"
	if playerHasTool(player, toolName) then
		return
	end
	local backpack = player:WaitForChild("Backpack", 5)
	if not backpack then
		return
	end
	local tool = (item == "carpet") and makeCarpetTool() or makeCoilTool()
	tool.Parent = backpack
end

local function saveOwnership(player)
	if not shopStore then
		return
	end
	pcall(function()
		shopStore:SetAsync("player_" .. player.UserId, {
			carpet = player:GetAttribute("OwnsCarpet") == true,
			coil = player:GetAttribute("OwnsCoil") == true,
		})
	end)
end

grantItem = function(player, item)
	if item == "carpet" then
		player:SetAttribute("OwnsCarpet", true)
		setMessage(player, "Rainbow Flying Carpet unlocked! Equip it and click to fly!")
	else
		player:SetAttribute("OwnsCoil", true)
		setMessage(player, "Speed Coil unlocked! Equip it to run fast!")
	end
	giveTool(player, item)
	saveOwnership(player)
end

shopRemote.OnServerEvent:Connect(function(player, item)
	if item ~= "carpet" and item ~= "coil" then
		return
	end
	local owned = (item == "carpet" and player:GetAttribute("OwnsCarpet"))
		or (item == "coil" and player:GetAttribute("OwnsCoil"))
	if owned then
		setMessage(player, "You already own that!")
		return
	end
	local productId = (item == "carpet") and CARPET_PRODUCT_ID or COIL_PRODUCT_ID
	if productId == 0 then
		setMessage(player, "Shop is not ready yet!")
	else
		-- Always ask for Robux (Studio shows a simulated test purchase)
		MarketplaceService:PromptProductPurchase(player, productId)
	end
end)

MarketplaceService.ProcessReceipt = function(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if receiptInfo.ProductId == CARPET_PRODUCT_ID and CARPET_PRODUCT_ID ~= 0 then
		grantItem(player, "carpet")
		return Enum.ProductPurchaseDecision.PurchaseGranted
	elseif receiptInfo.ProductId == COIL_PRODUCT_ID and COIL_PRODUCT_ID ~= 0 then
		grantItem(player, "coil")
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end




-- Owner-only test command: type /resetitems in chat to remove owned shop items
local OWNER_NAMES = {
	brocoly643 = true,
	tartus = true,
}
local function watchResetCommand(player)
	player.Chatted:Connect(function(message)
		if not OWNER_NAMES[player.Name] then
			return
		end
		if string.lower(message) ~= "/resetitems" then
			return
		end
		player:SetAttribute("OwnsCarpet", false)
		player:SetAttribute("OwnsCoil", false)
		saveOwnership(player)
		for _, container in ipairs({ player:FindFirstChild("Backpack"), player.Character }) do
			if container then
				for _, toolName in ipairs({ "RainbowCarpet", "SpeedCoil" }) do
					local tool = container:FindFirstChild(toolName)
					if tool then
						tool:Destroy()
					end
				end
			end
		end
		setMessage(player, "Shop items reset! You can buy them again.")
	end)
end
for _, player in ipairs(Players:GetPlayers()) do
	watchResetCommand(player)
end
Players.PlayerAdded:Connect(watchResetCommand)

-- Player setup: leaderstats, respawning at checkpoints
local function setupPlayer(player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player
	local stageValue = Instance.new("IntValue")
	stageValue.Name = "Stage"
	stageValue.Value = 1
	stageValue.Parent = leaderstats
	local wins = Instance.new("IntValue")
	wins.Name = "Wins"
	wins.Value = 0
	wins.Parent = leaderstats
	player:SetAttribute("RunStart", os.time())
	player:SetAttribute("FinishAt", 0)
	player:SetAttribute("Won", false)
	player:SetAttribute("OwnsCarpet", false)
	player:SetAttribute("OwnsCoil", false)
	if shopStore then
		local ok, data = pcall(function()
			return shopStore:GetAsync("player_" .. player.UserId)
		end)
		if ok and type(data) == "table" then
			if data.carpet then
				player:SetAttribute("OwnsCarpet", true)
			end
			if data.coil then
				player:SetAttribute("OwnsCoil", true)
			end
		end
	end
	player:SetAttribute("Message", "Climb all 100 levels to the crown!")
	player:SetAttribute("MessageAt", os.clock())

	local firstSpawn = true
	local function onCharacterAdded(character)
		if firstSpawn then
			firstSpawn = false
		elseif not player:GetAttribute("Won") then
			-- Timer resets when you respawn, so every try is a fresh run
			player:SetAttribute("RunStart", os.time())
			player:SetAttribute("FinishAt", 0)
		end
		player:SetAttribute("ProtectedUntil", os.clock() + 5)
		local root = character:WaitForChild("HumanoidRootPart", 5)
		local humanoid = character:WaitForChild("Humanoid", 5)
		if not root then
			return
		end
		task.wait(0.1)
		local stage = stageValue.Value
		local target = checkpoints[stage] or checkpoints[1]
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = target + Vector3.new(0, 1, 0)
		if humanoid then
			humanoid.Health = humanoid.MaxHealth
		end
		player:SetAttribute("ProtectedUntil", os.clock() + 5)
		if player:GetAttribute("OwnsCarpet") then
			giveTool(player, "carpet")
		end
		if player:GetAttribute("OwnsCoil") then
			giveTool(player, "coil")
		end
	end
	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		task.spawn(onCharacterAdded, player.Character)
	end
end

Players.PlayerAdded:Connect(setupPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	if not player:FindFirstChild("leaderstats") then
		setupPlayer(player)
	end
end

-- Falling far below your checkpoint sends you back to it
task.spawn(function()
	while true do
		task.wait(0.25)
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local leaderstats = player:FindFirstChild("leaderstats")
			local stageValue = leaderstats and leaderstats:FindFirstChild("Stage")
			local checkpoint = stageValue and checkpoints[stageValue.Value]
			if root and humanoid and humanoid.Health > 0 and checkpoint then
				local protected = os.clock() < (player:GetAttribute("ProtectedUntil") or 0)
				if not protected and root.Position.Y < math.max(checkpoint.Position.Y - 32, 9) then
					humanoid.Health = 0
				end
			end
		end
	end
end)

-- Giant mountain backdrop behind the switchback path
local mountain = makePart(
	"Mountain",
	Vector3.new(620, 460, 340),
	CFrame.new(0, 95, 430),
	Color3.fromRGB(100, 118, 168),
	Enum.Material.Slate
)
mountain.Shape = Enum.PartType.Ball
mountain.CanCollide = false
local snowCap = makePart(
	"MountainSnow",
	Vector3.new(230, 150, 190),
	CFrame.new(0, 285, 415),
	Color3.fromRGB(255, 255, 255),
	Enum.Material.SmoothPlastic
)
snowCap.Shape = Enum.PartType.Ball
snowCap.CanCollide = false
for i = 1, 8 do
	local sideMountain = makePart(
		"SideMountain",
		Vector3.new(240, 210 + (i % 3) * 60, 200),
		CFrame.new(-420 + i * 105, 55, 330 + (i % 2) * 90),
		Color3.fromRGB(110, 128, 178),
		Enum.Material.Slate
	)
	sideMountain.Shape = Enum.PartType.Ball
	sideMountain.CanCollide = false
end
-- Glowing zone gates at the start of each row
for zone = 1, 10 do
	local gateY = START_Y + (zone - 1) * 31
	local gateZ = (zone - 1) * 44 - 198
	local gateX = ((zone - 1) % 2 == 0) and -175 or 175
	for _, yOffset in ipairs({ 0, 14 }) do
		local beam = makePart(
			"ZoneGate",
			Vector3.new(2, 2, 30),
			CFrame.new(gateX, gateY + 6 + yOffset, gateZ),
			zoneColors[zone],
			Enum.Material.Neon
		)
		beam.CanCollide = false
	end
end

-- Ocean far below and a glowing sun
local ocean = makePart(
	"Ocean",
	Vector3.new(1600, 1, 1600),
	CFrame.new(0, 0.5, 0),
	Color3.fromRGB(30, 140, 220),
	Enum.Material.SmoothPlastic
)
ocean.Transparency = 0.15
ocean.CanCollide = false
local sun = makePart(
	"Sun",
	Vector3.new(110, 110, 110),
	CFrame.new(650, topY + 180, -650),
	Color3.fromRGB(255, 232, 125),
	Enum.Material.Neon
)
sun.Shape = Enum.PartType.Ball
sun.CanCollide = false
local moon = makePart(
	"Moon",
	Vector3.new(55, 55, 55),
	CFrame.new(-620, topY + 90, 560),
	Color3.fromRGB(235, 240, 255),
	Enum.Material.Neon
)
moon.Shape = Enum.PartType.Ball
moon.CanCollide = false

-- Floating islands, clouds and stars all the way up
for i = 1, 42 do
	task.wait()
	local angle = i * 2.4
	local radius = 265 + (i % 4) * 35
	local islandY = 10 + i * (topY / 42)
	local islandPos = Vector3.new(math.cos(angle) * radius, islandY, math.sin(angle) * radius)
	local island = makePart(
		"FloatingIsland",
		Vector3.new(30, 7, 30),
		CFrame.new(islandPos),
		Color3.fromRGB(90, 200, 100),
		Enum.Material.Grass
	)
	island.Shape = Enum.PartType.Ball
	island.CanCollide = false
	local underside = makePart(
		"IslandUnderside",
		Vector3.new(17, 17, 17),
		CFrame.new(islandPos + Vector3.new(0, -9, 0)),
		Color3.fromRGB(130, 95, 70),
		Enum.Material.Slate
	)
	underside.Shape = Enum.PartType.Ball
	underside.CanCollide = false
	local trunk = makePart(
		"TreeTrunk",
		Vector3.new(2, 9, 2),
		CFrame.new(islandPos + Vector3.new(5, 6, -4)),
		Color3.fromRGB(110, 75, 45),
		Enum.Material.Wood
	)
	trunk.CanCollide = false
	local leaves = makePart(
		"TreeLeaves",
		Vector3.new(11, 11, 11),
		CFrame.new(islandPos + Vector3.new(5, 14, -4)),
		zoneColors[(i % 10) + 1],
		Enum.Material.Grass
	)
	leaves.Shape = Enum.PartType.Ball
	leaves.CanCollide = false
	local waterfall = makePart(
		"Waterfall",
		Vector3.new(4, 34, 1),
		CFrame.new(islandPos + Vector3.new(-12, -16, 0)),
		Color3.fromRGB(120, 210, 255),
		Enum.Material.Neon
	)
	waterfall.Transparency = 0.45
	waterfall.CanCollide = false
end
for i = 1, 70 do
	task.wait()
	local angle = i * 1.7
	local radius = 235 + (i % 5) * 30
	local cloud = makePart(
		"Cloud",
		Vector3.new(20, 4, 12),
		CFrame.new(math.cos(angle) * radius, 6 + i * (topY / 66), math.sin(angle) * radius),
		Color3.fromRGB(255, 255, 255),
		Enum.Material.SmoothPlastic
	)
	cloud.Shape = Enum.PartType.Ball
	cloud.Transparency = 0.35
	cloud.CanCollide = false
end
for i = 1, 60 do
	task.wait()
	local angle = i * 2.9
	local star = makePart(
		"Star",
		Vector3.new(1.4, 1.4, 1.4),
		CFrame.new(math.cos(angle) * 300, topY * 0.55 + i * 6, math.sin(angle) * 300)
			* CFrame.Angles(math.rad(45), math.rad(45), 0),
		zoneColors[(i % 10) + 1],
		Enum.Material.Neon
	)
	star.CanCollide = false
end



-- ===== Extra background: giant rainbow, aurora, balloons, birds =====
local function bgPart(name, size, position, color, material, shape)
	local part = makePart(name, size, CFrame.new(position), color, material)
	if shape then
		part.Shape = shape
	end
	part.CanCollide = false
	return part
end

-- Giant rainbow arching over the whole mountain
local giantRainbowColors = {
	Color3.fromRGB(255, 80, 80),
	Color3.fromRGB(255, 165, 0),
	Color3.fromRGB(255, 230, 0),
	Color3.fromRGB(80, 255, 120),
	Color3.fromRGB(80, 160, 255),
	Color3.fromRGB(180, 100, 255),
}
for band, color in ipairs(giantRainbowColors) do
	local radius = 430 - band * 16
	for step = 0, 36 do
		local angle = math.rad(step * 5)
		local segment = bgPart(
			"GiantRainbow",
			Vector3.new(34, 15, 6),
			Vector3.new(math.cos(angle) * radius, math.sin(angle) * radius - 30, 520),
			color,
			Enum.Material.Neon
		)
		segment.Transparency = 0.18
		segment.CFrame = segment.CFrame * CFrame.Angles(0, 0, angle + math.rad(90))
	end
	task.wait()
end

-- Aurora ribbons high in the sky
for ribbon = 1, 3 do
	for step = 0, 28 do
		local x = -560 + step * 40
		local y = topY + 150 + ribbon * 45 + math.sin(step * 0.55 + ribbon) * 26
		local segment = bgPart(
			"Aurora",
			Vector3.new(44, 20, 2),
			Vector3.new(x, y, -480 - ribbon * 60),
			(ribbon == 1 and Color3.fromRGB(90, 255, 190))
				or (ribbon == 2 and Color3.fromRGB(140, 160, 255))
				or Color3.fromRGB(255, 150, 230),
			Enum.Material.Neon
		)
		segment.Transparency = 0.55
		segment.CFrame = segment.CFrame * CFrame.Angles(0, 0, math.cos(step * 0.55 + ribbon) * 0.35)
	end
	task.wait()
end

-- Hot air balloons drifting around the mountain
local balloonColors = {
	Color3.fromRGB(255, 90, 120),
	Color3.fromRGB(255, 180, 60),
	Color3.fromRGB(90, 200, 255),
	Color3.fromRGB(160, 255, 140),
	Color3.fromRGB(200, 140, 255),
	Color3.fromRGB(255, 120, 80),
}
for i = 1, 12 do
	local angle = i * 1.35
	local radius = 300 + (i % 3) * 70
	local balloonY = 70 + i * 26
	local balloonPos = Vector3.new(math.cos(angle) * radius, balloonY, math.sin(angle) * radius)
	local balloon = bgPart(
		"Balloon",
		Vector3.new(22, 26, 22),
		balloonPos,
		balloonColors[(i % #balloonColors) + 1],
		Enum.Material.SmoothPlastic,
		Enum.PartType.Ball
	)
	local stripe = bgPart(
		"BalloonStripe",
		Vector3.new(23, 7, 23),
		balloonPos,
		Color3.fromRGB(255, 255, 255),
		Enum.Material.SmoothPlastic,
		Enum.PartType.Ball
	)
	stripe.Transparency = 0.25
	local basket = bgPart(
		"BalloonBasket",
		Vector3.new(7, 6, 7),
		balloonPos + Vector3.new(0, -19, 0),
		Color3.fromRGB(150, 105, 65),
		Enum.Material.Wood
	)
	local startY = balloonY
	local phase = i * 0.9
	RunService.Heartbeat:Connect(function()
		local bob = math.sin(os.clock() * 0.45 + phase) * 4
		balloon.Position = Vector3.new(balloonPos.X, startY + bob, balloonPos.Z)
		stripe.Position = balloon.Position
		basket.Position = balloon.Position + Vector3.new(0, -19, 0)
	end)
	task.wait()
end

-- Bird flocks circling the mountain
for flock = 1, 4 do
	local birds = {}
	for birdIndex = 1, 6 do
		local bird = bgPart(
			"Bird",
			Vector3.new(3.4, 0.5, 1.1),
			Vector3.new(0, 200 + flock * 45, 0),
			Color3.fromRGB(45, 50, 80),
			Enum.Material.SmoothPlastic
		)
		table.insert(birds, bird)
	end
	local flockRadius = 210 + flock * 35
	local flockHeight = 170 + flock * 55
	local flockSpeed = 0.05 + flock * 0.012
	RunService.Heartbeat:Connect(function()
		local baseAngle = os.clock() * flockSpeed + flock * 1.7
		for birdIndex, bird in ipairs(birds) do
			local angle = baseAngle + birdIndex * 0.09
			local flap = math.sin(os.clock() * 9 + birdIndex) * 0.5
			bird.CFrame = CFrame.new(
				math.cos(angle) * flockRadius,
				flockHeight + math.sin(birdIndex * 2.1) * 5,
				math.sin(angle) * flockRadius
			) * CFrame.Angles(0, -angle, flap)
		end
	end)
end

-- Cloud rings hugging the mountain at different heights
for ring = 1, 5 do
	local ringY = 55 + ring * 58
	local ringRadius = 255 - ring * 22
	for step = 0, 17 do
		local angle = math.rad(step * 20 + ring * 9)
		local cloud = bgPart(
			"MountainCloud",
			Vector3.new(46, 9, 26),
			Vector3.new(math.cos(angle) * ringRadius, ringY, 250 + math.sin(angle) * ringRadius * 0.55),
			Color3.fromRGB(255, 255, 255),
			Enum.Material.SmoothPlastic,
			Enum.PartType.Ball
		)
		cloud.Transparency = 0.3
	end
	task.wait()
end

-- Waterfall pouring from the snowy peak
local peakWaterfall = bgPart(
	"PeakWaterfall",
	Vector3.new(16, 250, 2),
	Vector3.new(60, 175, 268),
	Color3.fromRGB(130, 215, 255),
	Enum.Material.Neon
)
peakWaterfall.Transparency = 0.4
local waterfallFoam = bgPart(
	"WaterfallFoam",
	Vector3.new(52, 10, 30),
	Vector3.new(60, 48, 268),
	Color3.fromRGB(255, 255, 255),
	Enum.Material.SmoothPlastic,
	Enum.PartType.Ball
)
waterfallFoam.Transparency = 0.35

-- Distant castles on the horizon
for _, castleData in ipairs({
	{ x = -520, z = 260, color = Color3.fromRGB(190, 180, 225) },
	{ x = 540, z = 210, color = Color3.fromRGB(225, 195, 215) },
}) do
	bgPart("FarCastle", Vector3.new(70, 95, 60),
		Vector3.new(castleData.x, 48, castleData.z), castleData.color, Enum.Material.Brick)
	for _, towerOffset in ipairs({ -42, 42 }) do
		bgPart("FarCastleTower", Vector3.new(26, 145, 26),
			Vector3.new(castleData.x + towerOffset, 72, castleData.z), castleData.color, Enum.Material.Brick)
		bgPart("FarCastleRoof", Vector3.new(34, 34, 34),
			Vector3.new(castleData.x + towerOffset, 158, castleData.z),
			Color3.fromRGB(255, 90, 160), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	end
end

print("Rainbow Mountain Obby loaded: " .. TOTAL_STAGES .. " levels")

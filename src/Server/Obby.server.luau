-- Neon Sky Obby
-- A 12-stage obstacle course built entirely from code.
-- Every stage has a different gimmick: bounce pads, vanishing blocks,
-- a spinner, speed pads, a moving ferry platform, blinking lasers and more.

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local COURSE_Y = 14
local TOTAL_STAGES = 12

-- Sky / lighting mood
Lighting.ClockTime = 14
Lighting.Brightness = 2
Lighting.Ambient = Color3.fromRGB(140, 140, 180)
Lighting.OutdoorAmbient = Color3.fromRGB(160, 160, 200)

local old = workspace:FindFirstChild("NeonSkyObby")
if old then
	old:Destroy()
end

local course = Instance.new("Folder")
course.Name = "NeonSkyObby"
course.Parent = workspace

local checkpoints = {} -- [stage] = CFrame to respawn at
local stageNames = {
	"Candy Steps",
	"Lava Leaps",
	"Bounce Boulevard",
	"Vanishing Blocks",
	"Spinner Alley",
	"Speed Runway",
	"Tiny Towers",
	"Zigzag Beams",
	"Ferry Crossing",
	"Laser Gates",
	"Rainbow Stairs",
	"Crown Finish",
}

local stageColors = {
	Color3.fromRGB(255, 105, 180),
	Color3.fromRGB(255, 70, 60),
	Color3.fromRGB(255, 165, 0),
	Color3.fromRGB(170, 90, 255),
	Color3.fromRGB(0, 200, 255),
	Color3.fromRGB(60, 255, 140),
	Color3.fromRGB(255, 220, 60),
	Color3.fromRGB(90, 140, 255),
	Color3.fromRGB(0, 230, 210),
	Color3.fromRGB(255, 60, 120),
	Color3.fromRGB(150, 255, 90),
	Color3.fromRGB(255, 200, 40),
}

local function getPlayerAndHumanoid(hit)
	local character = hit.Parent
	if not character then
		return nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil, nil
	end
	local player = Players:GetPlayerFromCharacter(character)
	return player, humanoid
end

local function makePart(name, size, position, color, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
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
		local _, humanoid = getPlayerAndHumanoid(hit)
		if humanoid then
			humanoid.Health = 0
		end
	end)
	return part
end

local function makeSign(position, text, color)
	local anchor = makePart("Sign", Vector3.new(1, 1, 1), position, color, Enum.Material.Neon)
	anchor.Transparency = 1
	anchor.CanCollide = false
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(300, 70)
	gui.StudsOffset = Vector3.new(0, 2, 0)
	gui.AlwaysOnTop = false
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

local function setMessage(player, text)
	player:SetAttribute("Message", text)
	player:SetAttribute("MessageAt", os.clock())
end

local function makeCheckpoint(stage, x, y)
	local color = stageColors[stage]
	local platform = makePart(
		"Checkpoint" .. stage,
		Vector3.new(12, 1, 12),
		Vector3.new(x, y, 0),
		color,
		Enum.Material.SmoothPlastic
	)
	local pad = makePart(
		"CheckpointPad" .. stage,
		Vector3.new(6, 0.4, 6),
		Vector3.new(x, y + 0.7, 0),
		Color3.fromRGB(255, 255, 255),
		Enum.Material.Neon
	)
	pad.CanCollide = false
	makeSign(
		Vector3.new(x, y + 6, 0),
		"STAGE " .. stage .. "\n" .. stageNames[stage],
		color
	)
	checkpoints[stage] = CFrame.lookAt(Vector3.new(x, y + 3, 0), Vector3.new(x + 10, y + 3, 0))
	pad.Touched:Connect(function(hit)
		local player = getPlayerAndHumanoid(hit)
		if not player then
			return
		end
		local leaderstats = player:FindFirstChild("leaderstats")
		local stageValue = leaderstats and leaderstats:FindFirstChild("Stage")
		if stageValue and stage > stageValue.Value then
			stageValue.Value = stage
			setMessage(player, "Stage " .. stage .. ": " .. stageNames[stage] .. "!")
			local sparkles = Instance.new("ParticleEmitter")
			sparkles.Color = ColorSequence.new(color)
			sparkles.Rate = 0
			sparkles.Lifetime = NumberRange.new(0.6, 1)
			sparkles.Speed = NumberRange.new(8, 14)
			sparkles.SpreadAngle = Vector2.new(180, 180)
			sparkles.Parent = pad
			sparkles:Emit(40)
			task.delay(2, function()
				sparkles:Destroy()
			end)
		end
	end)
	return platform
end

local function platform(x, z, width, depth, color, y)
	return makePart(
		"Platform",
		Vector3.new(width, 1, depth),
		Vector3.new(x, y or COURSE_Y, z),
		color,
		Enum.Material.SmoothPlastic
	)
end

local function makeBouncePad(x, z, y, forwardSpeed, upSpeed)
	local pad = makePart(
		"BouncePad",
		Vector3.new(5, 0.6, 5),
		Vector3.new(x, y + 0.8, z),
		Color3.fromRGB(255, 230, 0),
		Enum.Material.Neon
	)
	pad.CanCollide = false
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
			root.AssemblyLinearVelocity = Vector3.new(forwardSpeed, upSpeed, 0)
		end
	end)
	return pad
end

local function makeSpeedPad(x, z, y)
	local pad = makePart(
		"SpeedPad",
		Vector3.new(5, 0.6, 7),
		Vector3.new(x, y + 0.8, z),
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
		local untilTime = os.clock() + 3.5
		player:SetAttribute("SpeedUntil", untilTime)
		task.delay(3.5, function()
			if humanoid.Parent and os.clock() >= (player:GetAttribute("SpeedUntil") or 0) then
				humanoid.WalkSpeed = 16
			end
		end)
	end)
	return pad
end

-- Lava floor far below the course
local lava = makePart(
	"Lava",
	Vector3.new(820, 1, 160),
	Vector3.new(300, 4, 0),
	Color3.fromRGB(255, 90, 0),
	Enum.Material.Neon
)
makeKill(lava)

-- Decorative clouds and floating neon stars
for i = 1, 26 do
	local cloud = makePart(
		"Cloud",
		Vector3.new(14, 3, 8),
		Vector3.new(-20 + i * 26, 2 + (i % 4), -45 + (i % 5) * 22),
		Color3.fromRGB(255, 255, 255),
		Enum.Material.SmoothPlastic
	)
	cloud.Shape = Enum.PartType.Ball
	cloud.Transparency = 0.35
	cloud.CanCollide = false
end
for i = 1, 30 do
	local star = makePart(
		"Star",
		Vector3.new(1.2, 1.2, 1.2),
		Vector3.new(-10 + i * 21, COURSE_Y + 12 + (i % 5) * 3, -26 + (i % 3) * 26),
		stageColors[(i % TOTAL_STAGES) + 1],
		Enum.Material.Neon
	)
	star.CanCollide = false
	star.CFrame = star.CFrame * CFrame.Angles(math.rad(45), math.rad(45), 0)
end

-- Start platform and spawn
local startPlatform = platform(-14, 0, 16, 16, Color3.fromRGB(60, 60, 90))
makeSign(Vector3.new(-14, COURSE_Y + 8, 0), "NEON SKY OBBY\n12 stages - good luck!", Color3.fromRGB(0, 200, 255))
for _, descendant in ipairs(workspace:GetDescendants()) do
	if descendant:IsA("SpawnLocation") then
		descendant:Destroy()
	end
end
local spawn = Instance.new("SpawnLocation")
spawn.Name = "ObbySpawn"
spawn.Size = Vector3.new(6, 1, 6)
spawn.Position = Vector3.new(-14, COURSE_Y + 1, 0)
spawn.Color = Color3.fromRGB(0, 200, 255)
spawn.Material = Enum.Material.Neon
spawn.Anchored = true
spawn.Neutral = true
spawn.Duration = 0
spawn.Parent = course
startPlatform.CanCollide = true

local x = 0

-- Stage 1: Candy Steps (easy jumps)
makeCheckpoint(1, x, COURSE_Y)
platform(x + 11, 0, 6, 6, stageColors[1])
platform(x + 20, -4, 5, 5, stageColors[1])
platform(x + 29, 4, 5, 5, stageColors[1])
platform(x + 38, 0, 6, 6, stageColors[1])
x = x + 48

-- Stage 2: Lava Leaps (small platforms, lava strips between)
makeCheckpoint(2, x, COURSE_Y)
platform(x + 11, 0, 4, 4, stageColors[2])
platform(x + 19, 5, 4, 4, stageColors[2])
platform(x + 27, -5, 4, 4, stageColors[2])
platform(x + 35, 0, 4, 4, stageColors[2])
for _, offset in ipairs({ 15, 23, 31 }) do
	local strip = makePart(
		"LavaStrip",
		Vector3.new(2, 0.6, 16),
		Vector3.new(x + offset, COURSE_Y - 2, 0),
		Color3.fromRGB(255, 60, 0),
		Enum.Material.Neon
	)
	makeKill(strip)
end
x = x + 45

-- Stage 3: Bounce Boulevard
makeCheckpoint(3, x, COURSE_Y)
platform(x + 11, 0, 8, 8, stageColors[3])
makeBouncePad(x + 11, 0, COURSE_Y, 22, 85)
platform(x + 27, 0, 8, 8, stageColors[3], COURSE_Y + 9)
makeBouncePad(x + 27, 0, COURSE_Y + 9, 20, 60)
platform(x + 42, 0, 8, 8, stageColors[3], COURSE_Y + 9)
x = x + 53

-- Stage 4: Vanishing Blocks
makeCheckpoint(4, x, COURSE_Y + 9)
for i = 1, 4 do
	local block = platform(x + 2 + i * 9, (i % 2 == 0) and 4 or -4, 5, 5, stageColors[4], COURSE_Y + 9)
	local offset = i * 0.9
	task.spawn(function()
		task.wait(offset)
		while block.Parent do
			block.Transparency = 0
			block.CanCollide = true
			task.wait(2.4)
			block.Transparency = 0.55
			task.wait(0.6)
			block.Transparency = 1
			block.CanCollide = false
			task.wait(1.4)
		end
	end)
end
x = x + 48

-- Stage 5: Spinner Alley
makeCheckpoint(5, x, COURSE_Y + 9)
local spinnerBase = platform(x + 21, 0, 28, 15, stageColors[5], COURSE_Y + 9)
local pillar = makePart(
	"SpinnerPillar",
	Vector3.new(2, 5, 2),
	Vector3.new(x + 21, COURSE_Y + 12, 0),
	Color3.fromRGB(40, 40, 60),
	Enum.Material.Metal
)
pillar.CanCollide = false
local spinnerBar = makePart(
	"SpinnerBar",
	Vector3.new(1.4, 1.4, 17),
	Vector3.new(x + 21, COURSE_Y + 10.6, 0),
	Color3.fromRGB(255, 40, 40),
	Enum.Material.Neon
)
makeKill(spinnerBar)
local spinnerCenter = spinnerBar.Position
local spinnerAngle = 0
RunService.Heartbeat:Connect(function(deltaTime)
	spinnerAngle += deltaTime * 1.15
	spinnerBar.CFrame = CFrame.new(spinnerCenter) * CFrame.Angles(0, spinnerAngle, 0)
end)
x = x + 42
spinnerBase.CanCollide = true

-- Stage 6: Speed Runway
makeCheckpoint(6, x, COURSE_Y + 9)
platform(x + 19, 0, 26, 9, stageColors[6], COURSE_Y + 9)
makeSpeedPad(x + 10, 0, COURSE_Y + 9)
platform(x + 40, 0, 7, 7, stageColors[6], COURSE_Y + 9)
x = x + 50

-- Stage 7: Tiny Towers
makeCheckpoint(7, x, COURSE_Y + 9)
for i = 1, 5 do
	local tower = makePart(
		"TinyTower",
		Vector3.new(2.6, 12, 2.6),
		Vector3.new(x + 3 + i * 7, COURSE_Y + 3.5, (i % 2 == 0) and 4 or -4),
		stageColors[7],
		Enum.Material.SmoothPlastic
	)
	tower.CanCollide = true
end
x = x + 48

-- Stage 8: Zigzag Beams
makeCheckpoint(8, x, COURSE_Y + 9)
platform(x + 17, -4, 22, 1.7, stageColors[8], COURSE_Y + 9)
platform(x + 30, 0, 6, 10, stageColors[8], COURSE_Y + 9)
platform(x + 43, 4, 20, 1.7, stageColors[8], COURSE_Y + 9)
x = x + 59

-- Stage 9: Ferry Crossing (moving platform)
makeCheckpoint(9, x, COURSE_Y + 9)
platform(x + 11, 0, 8, 8, stageColors[9], COURSE_Y + 9)
local ferry = platform(x + 21, 0, 7, 7, Color3.fromRGB(255, 255, 255), COURSE_Y + 9)
ferry.Material = Enum.Material.Neon
local ferryTween = TweenService:Create(
	ferry,
	TweenInfo.new(3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{ Position = Vector3.new(x + 35, COURSE_Y + 9, 0) }
)
ferryTween:Play()
platform(x + 46, 0, 8, 8, stageColors[9], COURSE_Y + 9)
x = x + 57

-- Stage 10: Laser Gates (blinking kill walls with a gap to slip through)
makeCheckpoint(10, x, COURSE_Y + 9)
platform(x + 23, 0, 34, 14, stageColors[10], COURSE_Y + 9)
for i = 1, 3 do
	local gapOnLeft = (i % 2 == 1)
	local laser = makePart(
		"Laser",
		Vector3.new(0.7, 7, 9),
		Vector3.new(x + 7 + i * 9, COURSE_Y + 13, gapOnLeft and 2.5 or -2.5),
		Color3.fromRGB(255, 0, 80),
		Enum.Material.Neon
	)
	laser.Transparency = 0.25
	laser.CanCollide = false
	makeKill(laser)
	task.spawn(function()
		task.wait(i * 0.7)
		while laser.Parent do
			laser.Transparency = 0.25
			laser.CanTouch = true
			task.wait(1.6)
			laser.Transparency = 0.9
			laser.CanTouch = false
			task.wait(1.1)
		end
	end)
end
x = x + 47

-- Stage 11: Rainbow Stairs
makeCheckpoint(11, x, COURSE_Y + 9)
local rainbow = {
	Color3.fromRGB(255, 80, 80),
	Color3.fromRGB(255, 165, 0),
	Color3.fromRGB(255, 230, 0),
	Color3.fromRGB(80, 255, 120),
	Color3.fromRGB(80, 160, 255),
	Color3.fromRGB(180, 100, 255),
}
for i = 1, 6 do
	platform(x + 4 + i * 6, 0, 5, 7, rainbow[i], COURSE_Y + 9 + i * 2)
end
platform(x + 47, 0, 9, 9, stageColors[11], COURSE_Y + 21)
x = x + 58

-- Stage 12: Crown Finish
makeCheckpoint(12, x, COURSE_Y + 21)
platform(x + 13, 0, 14, 3, stageColors[12], COURSE_Y + 21)
local finishPlatform = platform(x + 28, 0, 18, 18, Color3.fromRGB(255, 215, 0), COURSE_Y + 21)
finishPlatform.Material = Enum.Material.Neon
makeSign(Vector3.new(x + 28, COURSE_Y + 30, 0), "YOU WIN!", Color3.fromRGB(255, 200, 40))
-- Trophy pillars
for _, zOffset in ipairs({ -7, 7 }) do
	makePart(
		"TrophyPillar",
		Vector3.new(2, 10, 2),
		Vector3.new(x + 35, COURSE_Y + 26, zOffset),
		Color3.fromRGB(255, 180, 0),
		Enum.Material.Metal
	)
end
local crown = makePart(
	"Crown",
	Vector3.new(5, 3, 5),
	Vector3.new(x + 35, COURSE_Y + 32.5, 0),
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
fireworks.Speed = NumberRange.new(25, 40)
fireworks.SpreadAngle = Vector2.new(180, 180)
fireworks.Parent = crown

local winPad = makePart(
	"WinPad",
	Vector3.new(8, 0.5, 8),
	Vector3.new(x + 28, COURSE_Y + 21.8, 0),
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
	setMessage(player, "YOU WIN! Amazing run!")
	fireworks:Emit(160)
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
		setMessage(player, "New run - beat your time!")
	end)
end)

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
	player:SetAttribute("Message", "Reach the crown at Stage 12!")
	player:SetAttribute("MessageAt", os.clock())

	player.CharacterAdded:Connect(function(character)
		local root = character:WaitForChild("HumanoidRootPart", 5)
		if not root then
			return
		end
		task.wait(0.1)
		local stage = stageValue.Value
		local target = checkpoints[stage] or checkpoints[1]
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = target
	end)
end

Players.PlayerAdded:Connect(setupPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	if not player:FindFirstChild("leaderstats") then
		setupPlayer(player)
	end
end

-- Falling into the lava / off the course kills you
task.spawn(function()
	while true do
		task.wait(0.25)
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if root and humanoid and humanoid.Health > 0 and root.Position.Y < 7 then
				humanoid.Health = 0
			end
		end
	end
end)

print("Neon Sky Obby loaded: " .. TOTAL_STAGES .. " stages")

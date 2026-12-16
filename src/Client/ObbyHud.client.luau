-- Neon Sky Obby HUD: stage counter, run timer and pop-up messages.

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "ObbyHud"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local function makeLabel(name, position, size, textSize, color)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Position = position
	label.Size = size
	label.BackgroundColor3 = Color3.fromRGB(20, 20, 40)
	label.BackgroundTransparency = 0.35
	label.TextColor3 = color
	label.Font = Enum.Font.GothamBlack
	label.TextSize = textSize
	label.Text = ""
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = label
	label.Parent = gui
	return label
end

local stageLabel = makeLabel(
	"StageLabel",
	UDim2.new(0.5, -110, 0, 14),
	UDim2.fromOffset(220, 44),
	26,
	Color3.fromRGB(255, 255, 255)
)
local timerLabel = makeLabel(
	"TimerLabel",
	UDim2.new(0.5, -70, 0, 64),
	UDim2.fromOffset(140, 34),
	20,
	Color3.fromRGB(140, 230, 255)
)
local messageLabel = makeLabel(
	"MessageLabel",
	UDim2.new(0.5, -260, 0.78, 0),
	UDim2.fromOffset(520, 52),
	28,
	Color3.fromRGB(255, 230, 120)
)
messageLabel.BackgroundTransparency = 1
messageLabel.TextStrokeTransparency = 0.3

stageLabel.Text = "LEVEL 1 / 100"
task.spawn(function()
	local leaderstats = player:WaitForChild("leaderstats")
	local stageValue = leaderstats:WaitForChild("Stage")
	local winsValue = leaderstats:WaitForChild("Wins")
	local function refreshStage()
		stageLabel.Text = "LEVEL " .. stageValue.Value .. " / 100   Wins: " .. winsValue.Value
	end
	stageValue.Changed:Connect(refreshStage)
	winsValue.Changed:Connect(refreshStage)
	refreshStage()
end)

local function formatTime(totalSeconds)
	local minutes = math.floor(totalSeconds / 60)
	local seconds = totalSeconds % 60
	return string.format("%d:%02d", minutes, seconds)
end

task.spawn(function()
	while gui.Parent do
		local runStart = player:GetAttribute("RunStart") or os.time()
		local finishAt = player:GetAttribute("FinishAt") or 0
		local elapsed
		if finishAt > 0 then
			elapsed = finishAt - runStart
		else
			elapsed = os.time() - runStart
		end
		if elapsed < 0 then
			elapsed = 0
		end
		timerLabel.Text = formatTime(elapsed)
		task.wait(0.25)
	end
end)

local function refreshMessage()
	local text = player:GetAttribute("Message") or ""
	local shownAt = player:GetAttribute("MessageAt") or 0
	messageLabel.Text = text
	messageLabel.TextTransparency = 0
	task.delay(3.5, function()
		if (player:GetAttribute("MessageAt") or 0) == shownAt then
			messageLabel.TextTransparency = 1
		end
	end)
end
player:GetAttributeChangedSignal("Message"):Connect(refreshMessage)
refreshMessage()


-- ===== SHOP GUI =====
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local shopRemote = ReplicatedStorage:WaitForChild("ShopPurchase")

local shopButton = Instance.new("TextButton")
shopButton.Name = "ShopButton"
shopButton.Position = UDim2.new(0, 14, 0.5, -90)
shopButton.Size = UDim2.fromOffset(120, 58)
shopButton.BackgroundColor3 = Color3.fromRGB(255, 170, 0)
shopButton.TextColor3 = Color3.fromRGB(255, 255, 255)
shopButton.Font = Enum.Font.GothamBlack
shopButton.TextSize = 24
shopButton.Text = "SHOP"
local shopCorner = Instance.new("UICorner")
shopCorner.CornerRadius = UDim.new(0, 12)
shopCorner.Parent = shopButton
shopButton.Parent = gui

local shopPanel = Instance.new("Frame")
shopPanel.Name = "ShopPanel"
shopPanel.Position = UDim2.new(0.5, -230, 0.5, -190)
shopPanel.Size = UDim2.fromOffset(460, 380)
shopPanel.BackgroundColor3 = Color3.fromRGB(25, 25, 55)
shopPanel.BackgroundTransparency = 0.08
shopPanel.Visible = false
local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 18)
panelCorner.Parent = shopPanel
shopPanel.Parent = gui

local shopTitle = Instance.new("TextLabel")
shopTitle.Position = UDim2.fromOffset(0, 12)
shopTitle.Size = UDim2.new(1, 0, 0, 48)
shopTitle.BackgroundTransparency = 1
shopTitle.Text = "MAGIC SHOP"
shopTitle.Font = Enum.Font.GothamBlack
shopTitle.TextSize = 34
shopTitle.TextColor3 = Color3.fromRGB(255, 220, 90)
shopTitle.Parent = shopPanel

local closeButton = Instance.new("TextButton")
closeButton.Position = UDim2.new(1, -52, 0, 10)
closeButton.Size = UDim2.fromOffset(42, 42)
closeButton.BackgroundColor3 = Color3.fromRGB(255, 70, 70)
closeButton.Text = "X"
closeButton.Font = Enum.Font.GothamBlack
closeButton.TextSize = 22
closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 10)
closeCorner.Parent = closeButton
closeButton.Parent = shopPanel
closeButton.MouseButton1Click:Connect(function()
	shopPanel.Visible = false
end)
shopButton.MouseButton1Click:Connect(function()
	shopPanel.Visible = not shopPanel.Visible
end)

local function makeShopRow(yOffset, title, description, priceText, item, ownedAttribute)
	local row = Instance.new("Frame")
	row.Position = UDim2.fromOffset(24, yOffset)
	row.Size = UDim2.fromOffset(412, 128)
	row.BackgroundColor3 = Color3.fromRGB(45, 45, 85)
	local rowCorner = Instance.new("UICorner")
	rowCorner.CornerRadius = UDim.new(0, 14)
	rowCorner.Parent = row
	row.Parent = shopPanel
	-- Item picture beside the name
	local iconBox = Instance.new("Frame")
	iconBox.Name = "ItemPicture"
	iconBox.Position = UDim2.fromOffset(14, 16)
	iconBox.Size = UDim2.fromOffset(90, 96)
	iconBox.BackgroundColor3 = Color3.fromRGB(30, 30, 65)
	local iconCorner = Instance.new("UICorner")
	iconCorner.CornerRadius = UDim.new(0, 12)
	iconCorner.Parent = iconBox
	iconBox.Parent = row
	if item == "carpet" then
		local stripeColors = {
			Color3.fromRGB(255, 80, 80),
			Color3.fromRGB(255, 165, 0),
			Color3.fromRGB(255, 230, 0),
			Color3.fromRGB(80, 255, 120),
			Color3.fromRGB(80, 160, 255),
			Color3.fromRGB(180, 100, 255),
		}
		for i, color in ipairs(stripeColors) do
			local stripe = Instance.new("Frame")
			stripe.Position = UDim2.fromOffset(10, 18 + i * 10)
			stripe.Size = UDim2.fromOffset(70, 9)
			stripe.BackgroundColor3 = color
			stripe.BorderSizePixel = 0
			stripe.Rotation = -8
			stripe.Parent = iconBox
		end
		local sparkle = Instance.new("TextLabel")
		sparkle.Position = UDim2.fromOffset(58, 2)
		sparkle.Size = UDim2.fromOffset(30, 30)
		sparkle.BackgroundTransparency = 1
		sparkle.Text = "✦"
		sparkle.TextSize = 26
		sparkle.TextColor3 = Color3.fromRGB(255, 240, 150)
		sparkle.Font = Enum.Font.GothamBlack
		sparkle.Parent = iconBox
	else
		local ringColors = {
			Color3.fromRGB(60, 255, 140),
			Color3.fromRGB(0, 220, 255),
			Color3.fromRGB(60, 255, 140),
			Color3.fromRGB(0, 220, 255),
		}
		for i, color in ipairs(ringColors) do
			local ringSize = 78 - i * 15
			local ring = Instance.new("Frame")
			ring.Position = UDim2.fromOffset(45 - ringSize / 2, 48 - ringSize / 2)
			ring.Size = UDim2.fromOffset(ringSize, ringSize)
			ring.BackgroundTransparency = 1
			local ringCorner = Instance.new("UICorner")
			ringCorner.CornerRadius = UDim.new(1, 0)
			ringCorner.Parent = ring
			local stroke = Instance.new("UIStroke")
			stroke.Color = color
			stroke.Thickness = 7
			stroke.Parent = ring
			ring.Parent = iconBox
		end
		local bolt = Instance.new("TextLabel")
		bolt.Position = UDim2.fromOffset(30, 30)
		bolt.Size = UDim2.fromOffset(30, 36)
		bolt.BackgroundTransparency = 1
		bolt.Text = "⚡"
		bolt.TextSize = 30
		bolt.TextColor3 = Color3.fromRGB(255, 240, 120)
		bolt.Font = Enum.Font.GothamBlack
		bolt.Parent = iconBox
	end
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Position = UDim2.fromOffset(118, 10)
	nameLabel.Size = UDim2.fromOffset(162, 52)
	nameLabel.TextWrapped = true
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = title
	nameLabel.Font = Enum.Font.GothamBlack
	nameLabel.TextSize = 24
	nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.Parent = row
	local descLabel = Instance.new("TextLabel")
	descLabel.Position = UDim2.fromOffset(118, 64)
	descLabel.Size = UDim2.fromOffset(162, 60)
	descLabel.BackgroundTransparency = 1
	descLabel.Text = description
	descLabel.Font = Enum.Font.Gotham
	descLabel.TextSize = 17
	descLabel.TextColor3 = Color3.fromRGB(200, 215, 255)
	descLabel.TextXAlignment = Enum.TextXAlignment.Left
	descLabel.TextYAlignment = Enum.TextYAlignment.Top
	descLabel.TextWrapped = true
	descLabel.Parent = row
	local buyButton = Instance.new("TextButton")
	buyButton.Position = UDim2.fromOffset(286, 34)
	buyButton.Size = UDim2.fromOffset(110, 60)
	buyButton.BackgroundColor3 = Color3.fromRGB(60, 210, 90)
	buyButton.Text = priceText
	buyButton.Font = Enum.Font.GothamBlack
	buyButton.TextSize = 20
	buyButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	buyButton.TextWrapped = true
	local buyCorner = Instance.new("UICorner")
	buyCorner.CornerRadius = UDim.new(0, 12)
	buyCorner.Parent = buyButton
	buyButton.Parent = row
	local function refreshOwned()
		if player:GetAttribute(ownedAttribute) then
			buyButton.Text = "OWNED"
			buyButton.BackgroundColor3 = Color3.fromRGB(120, 120, 140)
		end
	end
	player:GetAttributeChangedSignal(ownedAttribute):Connect(refreshOwned)
	refreshOwned()
	buyButton.MouseButton1Click:Connect(function()
		if not player:GetAttribute(ownedAttribute) then
			shopRemote:FireServer(item)
		end
	end)
end

makeShopRow(
	76,
	"Rainbow Flying Carpet",
	"Fly anywhere with a rainbow trail! Equip it, click to take off. WASD to move, Space up, Shift down.",
	"20 Robux",
	"carpet",
	"OwnsCarpet"
)
makeShopRow(
	220,
	"Speed Coil",
	"Run super fast and zoom through the stages. Equip it to activate.",
	"20 Robux",
	"coil",
	"OwnsCoil"
)

-- ===== RAINBOW CARPET FLIGHT =====
local flying = false
local flightVelocity = nil
local flightOrientation = nil
local smoothedVelocity = Vector3.zero
local visualCarpet = nil

local function stopFlying()
	flying = false
	if flightVelocity then
		flightVelocity:Destroy()
		flightVelocity = nil
	end
	if flightOrientation then
		flightOrientation:Destroy()
		flightOrientation = nil
	end
	smoothedVelocity = Vector3.zero
	if visualCarpet then
		visualCarpet:Destroy()
		visualCarpet = nil
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.AutoRotate = true
		humanoid.PlatformStand = false
	end
end

local function startFlying(tool)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		return
	end
	flying = true
	humanoid.AutoRotate = false
	local attachment = root:FindFirstChild("RootAttachment")
	if not attachment then
		attachment = Instance.new("Attachment")
		attachment.Name = "RootAttachment"
		attachment.Parent = root
	end
	flightVelocity = Instance.new("LinearVelocity")
	flightVelocity.Attachment0 = attachment
	flightVelocity.MaxForce = 100000
	flightVelocity.VectorVelocity = Vector3.zero
	flightVelocity.Parent = root
	flightOrientation = Instance.new("AlignOrientation")
	flightOrientation.Attachment0 = attachment
	flightOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
	flightOrientation.MaxTorque = 100000
	flightOrientation.Responsiveness = 14
	flightOrientation.Parent = root
	smoothedVelocity = Vector3.zero
	-- Visual carpet under your feet with a rainbow trail
	visualCarpet = Instance.new("Model")
	visualCarpet.Name = "VisualCarpet"
	local base = Instance.new("Part")
	base.Name = "CarpetBase"
	base.Size = Vector3.new(4.4, 0.3, 6.4)
	base.Color = Color3.fromRGB(150, 80, 255)
	base.Material = Enum.Material.Neon
	base.CanCollide = false
	base.Massless = true
	base.CFrame = root.CFrame * CFrame.new(0, -3.1, 0)
	base.Parent = visualCarpet
	local stripeColors = {
		Color3.fromRGB(255, 80, 80),
		Color3.fromRGB(255, 165, 0),
		Color3.fromRGB(255, 230, 0),
		Color3.fromRGB(80, 255, 120),
		Color3.fromRGB(80, 160, 255),
	}
	for i, color in ipairs(stripeColors) do
		local stripe = Instance.new("Part")
		stripe.Size = Vector3.new(4.45, 0.34, 1.2)
		stripe.Color = color
		stripe.Material = Enum.Material.Neon
		stripe.CanCollide = false
		stripe.Massless = true
		stripe.CFrame = base.CFrame * CFrame.new(0, 0.02, -2.6 + i * 1.25)
		stripe.Parent = visualCarpet
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = base
		weld.Part1 = stripe
		weld.Parent = stripe
	end
	local trailAttachment0 = Instance.new("Attachment")
	trailAttachment0.Position = Vector3.new(-2, 0, 3.2)
	trailAttachment0.Parent = base
	local trailAttachment1 = Instance.new("Attachment")
	trailAttachment1.Position = Vector3.new(2, 0, 3.2)
	trailAttachment1.Parent = base
	local trail = Instance.new("Trail")
	trail.Attachment0 = trailAttachment0
	trail.Attachment1 = trailAttachment1
	trail.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
		ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 230, 0)),
		ColorSequenceKeypoint.new(0.7, Color3.fromRGB(80, 255, 120)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(180, 100, 255)),
	})
	trail.Lifetime = 0.7
	trail.Parent = base
	local rootWeld = Instance.new("WeldConstraint")
	rootWeld.Part0 = root
	rootWeld.Part1 = base
	rootWeld.Parent = base
	visualCarpet.Parent = workspace
	local handle = tool:FindFirstChild("Handle")
	if handle then
		handle.Transparency = 1
	end
	messageLabel.Text = "Flying! WASD move, Space up, Shift down, click to land"
	messageLabel.TextTransparency = 0
end

local function watchCarpet(tool)
	if tool.Name ~= "RainbowCarpet" then
		return
	end
	tool.Activated:Connect(function()
		if flying then
			stopFlying()
			local handle = tool:FindFirstChild("Handle")
			if handle then
				handle.Transparency = 0
			end
		else
			startFlying(tool)
		end
	end)
	tool.Unequipped:Connect(function()
		if flying then
			stopFlying()
		end
		local handle = tool:FindFirstChild("Handle")
		if handle then
			handle.Transparency = 0
		end
	end)
end

local backpack = player:WaitForChild("Backpack")
backpack.ChildAdded:Connect(watchCarpet)
for _, child in ipairs(backpack:GetChildren()) do
	watchCarpet(child)
end
player.CharacterAdded:Connect(function(character)
	stopFlying()
	character.ChildAdded:Connect(watchCarpet)
end)
if player.Character then
	player.Character.ChildAdded:Connect(watchCarpet)
end

RunService.RenderStepped:Connect(function(deltaTime)
	if not flying or not flightVelocity then
		return
	end
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local look = camera.CFrame.LookVector
	local right = camera.CFrame.RightVector
	-- MoveDirection works with WASD and the mobile joystick
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local move = humanoid and humanoid.MoveDirection or Vector3.zero
	local vertical = 0
	if UserInputService:IsKeyDown(Enum.KeyCode.Space) or (humanoid and humanoid.Jump) then
		vertical += 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
		or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
		vertical -= 1
	end
	local targetVelocity = move * 62 + Vector3.yAxis * vertical * 42
	if vertical == 0 then
		-- Gentle hover bob so the carpet feels alive
		targetVelocity += Vector3.yAxis * math.sin(os.clock() * 2.2) * 1.6
	end
	local blend = 1 - math.exp(-deltaTime * 4.2)
	smoothedVelocity = smoothedVelocity:Lerp(targetVelocity, blend)
	flightVelocity.VectorVelocity = smoothedVelocity
	if flightOrientation then
		local flatLook = Vector3.new(look.X, 0, look.Z)
		if flatLook.Magnitude > 0.01 then
			-- Lean into the movement: pitch forward, roll sideways
			local forwardSpeed = smoothedVelocity:Dot(flatLook.Unit)
			local sideSpeed = smoothedVelocity:Dot(right)
			local pitch = math.clamp(forwardSpeed / 62, -1, 1) * 0.32
			local roll = math.clamp(-sideSpeed / 62, -1, 1) * 0.28
			flightOrientation.CFrame = CFrame.lookAt(Vector3.zero, flatLook)
				* CFrame.Angles(pitch, 0, roll)
		end
	end
end)

-- Speed coil camera kick (smooth FOV while equipped)
local TweenService = game:GetService("TweenService")
local function watchCoil(tool)
	if tool.Name ~= "SpeedCoil" then
		return
	end
	tool.Equipped:Connect(function()
		local camera = workspace.CurrentCamera
		if camera then
			TweenService:Create(camera, TweenInfo.new(0.45, Enum.EasingStyle.Sine), {
				FieldOfView = 88,
			}):Play()
		end
	end)
	tool.Unequipped:Connect(function()
		local camera = workspace.CurrentCamera
		if camera then
			TweenService:Create(camera, TweenInfo.new(0.45, Enum.EasingStyle.Sine), {
				FieldOfView = 70,
			}):Play()
		end
	end)
end
backpack.ChildAdded:Connect(watchCoil)
for _, child in ipairs(backpack:GetChildren()) do
	watchCoil(child)
end
player.CharacterAdded:Connect(function(character)
	character.ChildAdded:Connect(watchCoil)
end)


-- ===== BACKGROUND MUSIC (calm, Grow-a-Garden style) =====
-- Gentle licensed tracks from Roblox's Creator Store (APM Music).
local musicPlaylist = {
	"rbxassetid://1846088038", -- Morning Mood (calm, farm-like)
	"rbxassetid://1835719190", -- French Piano
	"rbxassetid://1843403987", -- Happy Song
}
local musicSound = Instance.new("Sound")
musicSound.Name = "BackgroundMusic"
musicSound.Volume = 0.32
musicSound.Looped = false
musicSound.Parent = gui
local musicIndex = 1
local musicOn = true
local function playNextTrack()
	if not musicOn then
		return
	end
	musicSound.SoundId = musicPlaylist[musicIndex]
	musicSound:Play()
	musicIndex = (musicIndex % #musicPlaylist) + 1
end
musicSound.Ended:Connect(playNextTrack)
playNextTrack()

local musicButton = Instance.new("TextButton")
musicButton.Name = "MusicButton"
musicButton.Position = UDim2.new(0, 14, 0.5, -20)
musicButton.Size = UDim2.fromOffset(120, 52)
musicButton.BackgroundColor3 = Color3.fromRGB(90, 200, 120)
musicButton.TextColor3 = Color3.fromRGB(255, 255, 255)
musicButton.Font = Enum.Font.GothamBlack
musicButton.TextSize = 19
musicButton.Text = "MUSIC ON"
local musicCorner = Instance.new("UICorner")
musicCorner.CornerRadius = UDim.new(0, 12)
musicCorner.Parent = musicButton
musicButton.Parent = gui
musicButton.MouseButton1Click:Connect(function()
	musicOn = not musicOn
	if musicOn then
		musicButton.Text = "MUSIC ON"
		musicButton.BackgroundColor3 = Color3.fromRGB(90, 200, 120)
		playNextTrack()
	else
		musicButton.Text = "MUSIC OFF"
		musicButton.BackgroundColor3 = Color3.fromRGB(130, 130, 145)
		musicSound:Stop()
	end
end)

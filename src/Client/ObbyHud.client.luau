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

local leaderstats = player:WaitForChild("leaderstats")
local stageValue = leaderstats:WaitForChild("Stage")
local winsValue = leaderstats:WaitForChild("Wins")

local function refreshStage()
	stageLabel.Text = "STAGE " .. stageValue.Value .. " / 12   Wins: " .. winsValue.Value
end
stageValue.Changed:Connect(refreshStage)
winsValue.Changed:Connect(refreshStage)
refreshStage()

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

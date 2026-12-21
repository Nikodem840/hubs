-- LIK MULTIPURPOSE FARMER | MADE BY LIK
-- Standalone futuristic/realistic Roblox Luau hub (Executor-safe UI + Engine)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

_G.LIK = (_G.LIK == nil) and true or _G.LIK
_G.bak = (_G.bak == nil) and false or _G.bak
_G.Ghost = (_G.Ghost == nil) and true or _G.Ghost

local function getGuiParent()
	if typeof(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui then return hui end
	end
	local okCore, resCore = pcall(function()
		return CoreGui
	end)
	if okCore and resCore then
		-- Test write access; fallback to PlayerGui if restricted
		local testOk = pcall(function()
			local f = Instance.new("Folder")
			f.Name = "__LIK_TEST"
			f.Parent = CoreGui
			f:Destroy()
		end)
		if testOk then return CoreGui end
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local GuiParent = getGuiParent()

-- Non-blocking remote resolver
local Remotes = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage:WaitForChild("Remotes", 5)
local function getRemote(parent, name)
	if not parent then return nil end
	return parent:FindFirstChild(name) or parent:WaitForChild(name, 2)
end

local AttackRemote    = getRemote(ReplicatedStorage, "Attack")
local InviteRemote    = getRemote(ReplicatedStorage, "Invite")
local BenchRemote     = getRemote(Remotes, "Bench")
local PushUpRemote    = getRemote(Remotes, "PushUp")
local SitUpRemote     = getRemote(Remotes, "SitUp")
local TreadRemote     = getRemote(Remotes, "Tread")
local DumbellRemote   = getRemote(Remotes, "Dumbell")
local JumpKickRemote  = getRemote(Remotes, "JumpKick")
local DoubleRegRemote = getRemote(Remotes, "DoubleReg")

local DURATION_SECONDS = 24 * 60 * 60
local START_CLOCK = os.clock()

-- Cleanup old GUI on re-execute
local existingGui = GuiParent:FindFirstChild("LIK_Multipurpose_Farmer")
if existingGui then
	existingGui:Destroy()
end

-- ============================================================================
-- CORE FARMING ENGINE
-- ============================================================================
local Engine = {
	Connections = {},
	States = {},
	Counters = {
		Bench = 0,
		PushUp = 0,
		SitUp = 0,
		Tread = 0,
		Dumbell = 0,
		Bak = 0,
		Bags = 0,
		Ghost = 0,
	},
	ToggleSync = {},
}

local function withinCap()
	return _G.LIK and ((os.clock() - START_CLOCK) < DURATION_SECONDS)
end

local function FireBurst(remote, amount, ...)
	if not remote then return end
	local args = { ... }
	for _ = 1, amount do
		local ok, err = pcall(function()
			if #args > 0 then
				remote:FireServer(unpack(args))
			else
				remote:FireServer()
			end
		end)
		if not ok then
			warn("[LIK] Remote error:", err)
			break
		end
	end
end

local function EnsureDumbellEquipped()
	local char = LocalPlayer.Character
	local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
	if not char or not backpack then return end
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	for _, item in ipairs(char:GetChildren()) do
		if item:IsA("Tool") and item.Name:lower():find("dumb") then
			return item
		end
	end
	for _, item in ipairs(backpack:GetChildren()) do
		if item:IsA("Tool") and item.Name:lower():find("dumb") then
			pcall(function() humanoid:EquipTool(item) end)
			return item
		end
	end
end

function Engine:Stop(key)
	self.States[key] = false
	if self.Connections[key] then
		self.Connections[key]:Disconnect()
		self.Connections[key] = nil
	end
	if self.ToggleSync[key] then
		self.ToggleSync[key](false)
	end
end

function Engine:Start(key, step, fn)
	self:Stop(key)
	self.States[key] = true
	if self.ToggleSync[key] then
		self.ToggleSync[key](true)
	end

	local elapsed = 0
	self.Connections[key] = RunService.Heartbeat:Connect(function(dt)
		if not withinCap() or not self.States[key] then
			self:Stop(key)
			return
		end
		elapsed += dt
		if elapsed < (step or 0) then
			return
		end
		elapsed = 0
		fn(dt)
	end)
end

function Engine:SetToggle(key, enabled, step, fn)
	if enabled then
		self:Start(key, step, fn)
	else
		self:Stop(key)
	end
end

local Presets = {
	BenchPlusPushUp = function()
		task.spawn(FireBurst, BenchRemote, 1, 2.5)
		task.spawn(FireBurst, BenchRemote, 2)
		task.spawn(FireBurst, BenchRemote, 6)
		task.spawn(FireBurst, PushUpRemote, 2)
		task.spawn(FireBurst, PushUpRemote, 3)
		task.spawn(FireBurst, PushUpRemote, 4, 2.5)
		Engine.Counters.Bench += 9
		Engine.Counters.PushUp += 9
	end,
	PushUpPlusSitUp = function()
		task.spawn(FireBurst, PushUpRemote, 1, 2.5)
		task.spawn(FireBurst, PushUpRemote, 2)
		task.spawn(FireBurst, SitUpRemote, 2)
		task.spawn(FireBurst, PushUpRemote, 6)
		task.spawn(FireBurst, SitUpRemote, 3)
		task.spawn(FireBurst, SitUpRemote, 4, 2.5)
		Engine.Counters.PushUp += 9
		Engine.Counters.SitUp += 9
	end,
	BakPattern = function()
		task.spawn(function()
			FireBurst(BenchRemote, 3)
			FireBurst(PushUpRemote, 2)
			FireBurst(BenchRemote, 5)
			FireBurst(PushUpRemote, 2)
			FireBurst(BenchRemote, 5)
			FireBurst(PushUpRemote, 2)
			FireBurst(BenchRemote, 5)
			FireBurst(PushUpRemote, 2)
			FireBurst(BenchRemote, 4)
		end)
		Engine.Counters.Bak += 30
		Engine.Counters.Bench += 22
		Engine.Counters.PushUp += 8
	end,
	GhostStrength = function()
		if not _G.Ghost then return end
		if JumpKickRemote then
			task.spawn(FireBurst, JumpKickRemote, 1)
			Engine.Counters.Ghost += 1
		end
		if DoubleRegRemote then
			task.spawn(FireBurst, DoubleRegRemote, 1)
			Engine.Counters.Ghost += 1
		end
	end,
	FullGymCombo = function()
		Presets.BenchPlusPushUp()
		Presets.GhostStrength()
		if TreadRemote then
			task.spawn(FireBurst, TreadRemote, 6)
			Engine.Counters.Tread += 6
		end
		if DumbellRemote then
			task.spawn(FireBurst, DumbellRemote, 3, "Rep", math.random(1, 2))
			Engine.Counters.Dumbell += 3
		end
	end,
}

-- Anti-AFK
pcall(function()
	local VirtualUser = game:GetService("VirtualUser")
	LocalPlayer.Idled:Connect(function()
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new())
	end)
end)

-- ============================================================================
-- FUTURISTIC / REALISTIC UI
-- ============================================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "LIK_Multipurpose_Farmer"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 999999
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = GuiParent

if typeof(syn) == "table" and typeof(syn.protect_gui) == "function" then
	pcall(syn.protect_gui, ScreenGui)
end

local function round(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = inst
	return c
end

local function stroke(inst, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.fromRGB(0, 220, 255)
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0.45
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = inst
	return s
end

local function makeDraggable(dragHandle, targetFrame)
	local dragging = false
	local dragStart, startPos

	dragHandle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = targetFrame.Position
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local delta = input.Position - dragStart
			targetFrame.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainHub"
MainFrame.Size = UDim2.fromOffset(640, 430)
MainFrame.Position = UDim2.new(0.5, -320, 0.5, -215)
MainFrame.BackgroundColor3 = Color3.fromRGB(10, 14, 22)
MainFrame.BackgroundTransparency = 0.06
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Visible = true
MainFrame.Parent = ScreenGui
round(MainFrame, 14)
stroke(MainFrame, Color3.fromRGB(34, 211, 238), 1.3, 0.35)

local MainGrad = Instance.new("UIGradient")
MainGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(14, 20, 34)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(9, 13, 22)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(19, 11, 28)),
})
MainGrad.Rotation = 135
MainGrad.Parent = MainFrame

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 48)
TopBar.BackgroundColor3 = Color3.fromRGB(15, 23, 38)
TopBar.BackgroundTransparency = 0.25
TopBar.BorderSizePixel = 0
TopBar.Parent = MainFrame
makeDraggable(TopBar, MainFrame)

local AccentLine = Instance.new("Frame")
AccentLine.Size = UDim2.new(1, 0, 0, 2)
AccentLine.Position = UDim2.new(0, 0, 1, -2)
AccentLine.BorderSizePixel = 0
AccentLine.Parent = TopBar
local AccentGrad = Instance.new("UIGradient")
AccentGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 211, 238)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(168, 85, 247)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(239, 68, 68)),
})
AccentGrad.Parent = AccentLine

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(0.62, -16, 1, 0)
TitleLabel.Position = UDim2.fromOffset(16, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = "LIK MULTIPURPOSE FARMER"
TitleLabel.TextColor3 = Color3.fromRGB(240, 249, 255)
TitleLabel.Font = Enum.Font.GothamBlack
TitleLabel.TextSize = 15
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.Parent = TopBar

local SubLabel = Instance.new("TextLabel")
SubLabel.Size = UDim2.new(0.62, -16, 0, 14)
SubLabel.Position = UDim2.fromOffset(16, 28)
SubLabel.BackgroundTransparency = 1
SubLabel.Text = "MADE BY LIK  •  24H TELEMETRY  •  _G.LIK ACTIVE"
SubLabel.TextColor3 = Color3.fromRGB(34, 211, 238)
SubLabel.Font = Enum.Font.Code
SubLabel.TextSize = 10
SubLabel.TextXAlignment = Enum.TextXAlignment.Left
SubLabel.Parent = TopBar

local function makeWinBtn(text, offsetX, color)
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(68, 28)
	b.Position = UDim2.new(1, offsetX, 0.5, -14)
	b.BackgroundColor3 = color
	b.BackgroundTransparency = 0.2
	b.Text = text
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.Parent = TopBar
	round(b, 7)
	stroke(b, color, 1, 0.3)
	return b
end

local MicroBtn = makeWinBtn("MICRO", -222, Color3.fromRGB(14, 116, 144))
local MinBtn   = makeWinBtn("MIN",   -148, Color3.fromRGB(88, 28, 135))
local CloseBtn = makeWinBtn("HIDE",  -74,  Color3.fromRGB(153, 27, 27))

local Sidebar = Instance.new("Frame")
Sidebar.Size = UDim2.new(0, 152, 1, -56)
Sidebar.Position = UDim2.fromOffset(10, 54)
Sidebar.BackgroundColor3 = Color3.fromRGB(12, 18, 30)
Sidebar.BackgroundTransparency = 0.35
Sidebar.BorderSizePixel = 0
Sidebar.Parent = MainFrame
round(Sidebar, 10)
stroke(Sidebar, Color3.fromRGB(56, 189, 248), 1, 0.7)

local SideLayout = Instance.new("UIListLayout")
SideLayout.Padding = UDim.new(0, 6)
SideLayout.Parent = Sidebar
local SidePad = Instance.new("UIPadding")
SidePad.PaddingTop = UDim.new(0, 8)
SidePad.PaddingLeft = UDim.new(0, 8)
SidePad.PaddingRight = UDim.new(0, 8)
SidePad.Parent = Sidebar

local ContentArea = Instance.new("Frame")
ContentArea.Size = UDim2.new(1, -178, 1, -56)
ContentArea.Position = UDim2.fromOffset(170, 54)
ContentArea.BackgroundTransparency = 1
ContentArea.Parent = MainFrame

local pages = {}
local tabButtons = {}

local function createTab(name)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 34)
	btn.BackgroundColor3 = Color3.fromRGB(22, 33, 54)
	btn.BackgroundTransparency = 0.5
	btn.Text = name
	btn.TextColor3 = Color3.fromRGB(186, 230, 253)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 12
	btn.Parent = Sidebar
	round(btn, 8)

	local page = Instance.new("ScrollingFrame")
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundTransparency = 1
	page.ScrollBarThickness = 4
	page.ScrollBarImageColor3 = Color3.fromRGB(34, 211, 238)
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.Visible = false
	page.Parent = ContentArea

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.Parent = page

	local pad = Instance.new("UIPadding")
	pad.PaddingRight = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.Parent = page

	btn.MouseButton1Click:Connect(function()
		for _, p in pairs(pages) do p.Visible = false end
		for _, b in pairs(tabButtons) do
			b.BackgroundColor3 = Color3.fromRGB(22, 33, 54)
			b.TextColor3 = Color3.fromRGB(186, 230, 253)
		end
		page.Visible = true
		btn.BackgroundColor3 = Color3.fromRGB(8, 145, 178)
		btn.TextColor3 = Color3.new(1, 1, 1)
	end)

	pages[name] = page
	table.insert(tabButtons, btn)
	return page
end

local function addSection(parent, title)
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 0, 22)
	lbl.BackgroundTransparency = 1
	lbl.Text = "// " .. string.upper(title)
	lbl.TextColor3 = Color3.fromRGB(192, 132, 252)
	lbl.Font = Enum.Font.Code
	lbl.TextSize = 11
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = parent
end

local function addToggle(parent, labelText, key, defaultOn, step, fn)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 40)
	row.BackgroundColor3 = Color3.fromRGB(16, 24, 40)
	row.BackgroundTransparency = 0.2
	row.Parent = parent
	round(row, 9)
	stroke(row, Color3.fromRGB(56, 189, 248), 1, 0.72)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -96, 1, 0)
	lbl.Position = UDim2.fromOffset(12, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(241, 245, 249)
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = row

	local pill = Instance.new("TextButton")
	pill.Size = UDim2.fromOffset(74, 26)
	pill.Position = UDim2.new(1, -84, 0.5, -13)
	pill.Font = Enum.Font.GothamBold
	pill.TextSize = 11
	pill.TextColor3 = Color3.new(1, 1, 1)
	pill.Parent = row
	round(pill, 7)

	local function paint(active)
		pill.Text = active and "ACTIVE" or "OFF"
		TweenService:Create(pill, TweenInfo.new(0.14), {
			BackgroundColor3 = active and Color3.fromRGB(16, 185, 129) or Color3.fromRGB(51, 65, 85)
		}):Play()
	end

	Engine.ToggleSync[key] = paint
	paint(false)

	pill.MouseButton1Click:Connect(function()
		local nextState = not Engine.States[key]
		Engine:SetToggle(key, nextState, step, fn)
	end)

	if defaultOn then
		Engine:SetToggle(key, true, step, fn)
	end
end

local function addButton(parent, labelText, actionText, callback)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 40)
	row.BackgroundColor3 = Color3.fromRGB(16, 24, 40)
	row.BackgroundTransparency = 0.2
	row.Parent = parent
	round(row, 9)
	stroke(row, Color3.fromRGB(168, 85, 247), 1, 0.72)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -116, 1, 0)
	lbl.Position = UDim2.fromOffset(12, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(241, 245, 249)
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = row

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(94, 26)
	btn.Position = UDim2.new(1, -104, 0.5, -13)
	btn.BackgroundColor3 = Color3.fromRGB(126, 34, 206)
	btn.Text = actionText or "RUN"
	btn.TextColor3 = Color3.new(1, 1, 1)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 11
	btn.Parent = row
	round(btn, 7)

	btn.MouseButton1Click:Connect(function()
		pcall(callback)
	end)
end

-- Tabs
local tabCore = createTab("CORE FARMS")
local tabSub  = createTab("SUB FARMS")
local tabUtil = createTab("UTILS & VIP")
local tabInfo = createTab("CREDITS")

pages["CORE FARMS"].Visible = true
tabButtons[1].BackgroundColor3 = Color3.fromRGB(8, 145, 178)
tabButtons[1].TextColor3 = Color3.new(1, 1, 1)

-- CORE FARMS
addSection(tabCore, "Master & Combined Farms")
addToggle(tabCore, "Master Switch (_G.LIK)", "master", true, 0.5, function() end)
addToggle(tabCore, "1-Click Bench + PushUp (Simultaneous)", "bench_push", false, 0, Presets.BenchPlusPushUp)
addToggle(tabCore, "PushUp + SitUp Combo (24h Format)", "push_sit", false, 0, Presets.PushUpPlusSitUp)
addToggle(tabCore, "Ghost Strength (JumpKick + DoubleReg)", "ghost_strength", false, 0, function()
	_G.Ghost = true
	Presets.GhostStrength()
end)
addToggle(tabCore, "Full Gym Mass Farm (All Remotes)", "full_gym", false, 0, Presets.FullGymCombo)

addSection(tabCore, "Individual Remotes")
addToggle(tabCore, "Autofarm Pushups", "pushup_solo", false, 0, function()
	task.spawn(FireBurst, PushUpRemote, 1)
	Engine.Counters.PushUp += 1
end)
addToggle(tabCore, "Autofarm Situps", "situp_solo", false, 0, function()
	task.spawn(FireBurst, SitUpRemote, 1)
	Engine.Counters.SitUp += 1
end)
addToggle(tabCore, "Autofarm Bags (CFrame + VIM)", "bags", false, 0, function()
	pcall(function()
		if AttackRemote then AttackRemote:FireServer(math.random(1, 5)) end
		local bagFolder = workspace:FindFirstChild("PunchingBag")
		local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if bagFolder and hrp then
			for _, v in ipairs(bagFolder:GetChildren()) do
				if v:IsA("MeshPart") then
					v.CFrame = CFrame.new(-150.175339, 17.7124176, 138.312851)
					hrp.CFrame = CFrame.new(-150.075424, 17.7124176, 140.618729)
					VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.A, false, game)
				end
			end
		end
		Engine.Counters.Bags += 1
	end)
end)

-- SUB FARMS
addSection(tabSub, "Bench Press Variants")
addToggle(tabSub, "AutoClick Benchpress OP", "bench_op", false, 0, function()
	task.spawn(FireBurst, BenchRemote, 1)
	Engine.Counters.Bench += 1
end)
addToggle(tabSub, "_G.bak Burst Farm (Bench + PushUp)", "bak_farm", false, 0, function()
	_G.bak = true
	Presets.BakPattern()
end)

addSection(tabSub, "Strength Remotes (_G.Ghost)")
addToggle(tabSub, "JumpKick Solo", "jumpkick_solo", false, 0, function()
	task.spawn(FireBurst, JumpKickRemote, 1)
	Engine.Counters.Ghost += 1
end)
addToggle(tabSub, "DoubleReg Solo", "doublereg_solo", false, 0, function()
	task.spawn(FireBurst, DoubleRegRemote, 1)
	Engine.Counters.Ghost += 1
end)

addSection(tabSub, "Equipment & Cardio")
addToggle(tabSub, "Treadmill Fast Farm (9x Burst)", "tread_farm", false, 0, function()
	task.spawn(FireBurst, TreadRemote, 9)
	Engine.Counters.Tread += 9
end)
local lastEquip = 0
addToggle(tabSub, "Dumbell Tool Auto-Equip + Rep", "dumb_farm", false, 0, function()
	local now = os.clock()
	if (now - lastEquip) >= 0.5 then
		lastEquip = now
		EnsureDumbellEquipped()
		if DumbellRemote then pcall(function() DumbellRemote:FireServer("Equip") end) end
	end
	if DumbellRemote then
		task.spawn(FireBurst, DumbellRemote, 3, "Rep", math.random(1, 2))
		Engine.Counters.Dumbell += 3
	end
end)

-- UTILS & VIP
addSection(tabUtil, "Combat & Character")
addButton(tabUtil, "NO STUN (Destroy Stunned & Remote)", "DESTROY", function()
	local stats = LocalPlayer:FindFirstChild("StatsFolder")
	local stunned = stats and stats:FindFirstChild("Stunned")
	if stunned then stunned:Destroy() end
	local stunRemote = Remotes and Remotes:FindFirstChild("Stun")
	if stunRemote then stunRemote:Destroy() end
end)
addButton(tabUtil, "HideName (Destroy PlayerHeader)", "HIDE", function()
	local header = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Head") and LocalPlayer.Character.Head:FindFirstChild("PlayerHeader")
	if header then header:Destroy() end
end)
addButton(tabUtil, "Remove Accessories & Clothes", "STRIP", function()
	local char = LocalPlayer.Character
	if not char then return end
	for _, v in ipairs(char:GetChildren()) do
		if v:IsA("Accessory") or v.Name == "Belt" or v.Name == "Shirt" or v.Name == "Pants" then
			v:Destroy()
		end
	end
	local head = char:FindFirstChild("Head")
	if head then
		for _, v in ipairs(head:GetChildren()) do
			if v:IsA("Decal") then v:Destroy() end
		end
	end
end)
addButton(tabUtil, "Invite Everyone In Dojo", "INVITE ALL", function()
	if not InviteRemote then return end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			pcall(function() InviteRemote:FireServer(plr.Name) end)
		end
	end
end)

-- CREDITS
addSection(tabInfo, "Creator & Community")
addButton(tabInfo, "MADE BY LIK  •  LIK MULTIPURPOSE FARMER", "INFO", function() end)
addButton(tabInfo, "Copy Straw Hub Discord", "COPY", function()
	if setclipboard then
		setclipboard("https://discord.gg/73jRJuYrnc")
	end
end)

-- MICRO-HUD
local MicroFrame = Instance.new("Frame")
MicroFrame.Name = "MicroHUD"
MicroFrame.Size = UDim2.fromOffset(252, 66)
MicroFrame.Position = UDim2.new(1, -268, 0, 16)
MicroFrame.BackgroundColor3 = Color3.fromRGB(10, 15, 25)
MicroFrame.BackgroundTransparency = 0.14
MicroFrame.Visible = false
MicroFrame.Parent = ScreenGui
round(MicroFrame, 12)
stroke(MicroFrame, Color3.fromRGB(34, 211, 238), 1.2, 0.25)
makeDraggable(MicroFrame, MicroFrame)

local MicroTitle = Instance.new("TextLabel")
MicroTitle.Size = UDim2.new(1, -76, 0, 22)
MicroTitle.Position = UDim2.fromOffset(10, 4)
MicroTitle.BackgroundTransparency = 1
MicroTitle.Text = "LIK MICRO • 24H"
MicroTitle.TextColor3 = Color3.fromRGB(34, 211, 238)
MicroTitle.Font = Enum.Font.GothamBold
MicroTitle.TextSize = 11
MicroTitle.TextXAlignment = Enum.TextXAlignment.Left
MicroTitle.Parent = MicroFrame

local MicroStats = Instance.new("TextLabel")
MicroStats.Size = UDim2.new(1, -16, 0, 30)
MicroStats.Position = UDim2.fromOffset(10, 28)
MicroStats.BackgroundTransparency = 1
MicroStats.Text = "B:0 P:0 S:0 G:0 | 24:00:00"
MicroStats.TextColor3 = Color3.fromRGB(226, 232, 240)
MicroStats.Font = Enum.Font.Code
MicroStats.TextSize = 10
MicroStats.TextXAlignment = Enum.TextXAlignment.Left
MicroStats.Parent = MicroFrame

local ExpandBtn = Instance.new("TextButton")
ExpandBtn.Size = UDim2.fromOffset(60, 22)
ExpandBtn.Position = UDim2.new(1, -68, 0, 6)
ExpandBtn.BackgroundColor3 = Color3.fromRGB(8, 145, 178)
ExpandBtn.Text = "MAX"
ExpandBtn.TextColor3 = Color3.new(1, 1, 1)
ExpandBtn.Font = Enum.Font.GothamBold
ExpandBtn.TextSize = 10
ExpandBtn.Parent = MicroFrame
round(ExpandBtn, 6)

local RestorePill = Instance.new("TextButton")
RestorePill.Size = UDim2.fromOffset(166, 34)
RestorePill.Position = UDim2.fromOffset(16, 16)
RestorePill.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
RestorePill.Text = "LIK HUB (RESTORE)"
RestorePill.TextColor3 = Color3.fromRGB(34, 211, 238)
RestorePill.Font = Enum.Font.GothamBold
RestorePill.TextSize = 11
RestorePill.Visible = false
RestorePill.Parent = ScreenGui
round(RestorePill, 9)
stroke(RestorePill, Color3.fromRGB(34, 211, 238), 1.2, 0.3)
makeDraggable(RestorePill, RestorePill)

local minimized = false
MinBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	Sidebar.Visible = not minimized
	ContentArea.Visible = not minimized
	MainFrame.Size = minimized and UDim2.fromOffset(640, 48) or UDim2.fromOffset(640, 430)
	MinBtn.Text = minimized and "OPEN" or "MIN"
end)

MicroBtn.MouseButton1Click:Connect(function()
	MainFrame.Visible = false
	RestorePill.Visible = false
	MicroFrame.Visible = true
end)

CloseBtn.MouseButton1Click:Connect(function()
	MainFrame.Visible = false
	MicroFrame.Visible = false
	RestorePill.Visible = true
end)

ExpandBtn.MouseButton1Click:Connect(function()
	MicroFrame.Visible = false
	RestorePill.Visible = false
	minimized = false
	Sidebar.Visible = true
	ContentArea.Visible = true
	MainFrame.Size = UDim2.fromOffset(640, 430)
	MinBtn.Text = "MIN"
	MainFrame.Visible = true
end)

RestorePill.MouseButton1Click:Connect(function()
	RestorePill.Visible = false
	MainFrame.Visible = true
end)

-- Live telemetry loop
task.spawn(function()
	while ScreenGui.Parent do
		local rem = math.max(0, DURATION_SECONDS - (os.clock() - START_CLOCK))
		local h = math.floor(rem / 3600)
		local m = math.floor((rem % 3600) / 60)
		local s = math.floor(rem % 60)
		local clockStr = string.format("%02d:%02d:%02d", h, m, s)
		MicroStats.Text = string.format("B:%d P:%d S:%d G:%d | %s", Engine.Counters.Bench, Engine.Counters.PushUp, Engine.Counters.SitUp, Engine.Counters.Ghost, clockStr)
		SubLabel.Text = string.format("MADE BY LIK  •  24H LEFT %s  •  _G.LIK=%s", clockStr, tostring(_G.LIK))
		task.wait(0.5)
	end
end)

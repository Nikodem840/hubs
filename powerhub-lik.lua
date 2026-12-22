-- LIK PORTABLE FARM HUB | MADE BY LIK (EXPANDED)
-- Mobile Fly + Raft Dumbbell Burst + Custom Speed/Jump + Spawn Bubble + Target Reset

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local VirtualUser = game:GetService("VirtualUser")
local TeleportService = game:GetService("TeleportService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

_G.LIK = (_G.LIK == nil) and true or _G.LIK
_G.bak = (_G.bak == nil) and false or _G.bak
_G.Ghost = (_G.Ghost == nil) and true or _G.Ghost
_G.jumpKick = (_G.jumpKick == nil) and true or _G.jumpKick

local parentGui = CoreGui
pcall(function()
	if typeof(gethui) == "function" and gethui() then
		parentGui = gethui()
	end
end)

local existing = parentGui:FindFirstChild("LikPortableHubGui")
if existing then existing:Destroy() end

local Remotes = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage:WaitForChild("Remotes", 5)
local function getRemote(parent, name)
	if not parent then return nil end
	return parent:FindFirstChild(name) or parent:WaitForChild(name, 2)
end

local AttackRemote    = getRemote(ReplicatedStorage, "Attack")
local InviteRemote    = getRemote(ReplicatedStorage, "Invite")
local JumpKickRemote  = getRemote(Remotes, "JumpKick")
local BenchRemote     = getRemote(Remotes, "Bench")
local PushUpRemote    = getRemote(Remotes, "PushUp")
local SitUpRemote     = getRemote(Remotes, "SitUp")
local TreadRemote     = getRemote(Remotes, "Tread")
local DumbellRemote   = getRemote(Remotes, "Dumbell")
local DoubleRegRemote = getRemote(Remotes, "DoubleReg")

local RUN_TIME = 24 * 60 * 60
local START_CLOCK = os.clock()
local BURST_PER_FRAME = 15

-- Raft Dumbbell Config (user-provided)
local RAFT_BURST_PER_TICK = 100
local RAFT_SPAWN_THREADS = 2

local BAG_CFRAMES = {
	bag = CFrame.new(-150.175339, 17.7124176, 138.312851),
	player = CFrame.new(-150.075424, 17.7124176, 140.618729),
}
local BAG_SNAP_DISTANCE = 1.65
local BAG_EXPAND_SIZE = Vector3.new(12, 12, 12)

local function within24h()
	return _G.LIK and ((os.clock() - START_CLOCK) < RUN_TIME)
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

local States = {}
local Threads = {}
local PillSync = {}
local StatusLabel
local StatNameBox
local idleAlertUntil = 0

local function setStatus(text)
	if StatusLabel then
		StatusLabel.Text = text
	end
end

local function stopRaftDumbbell()
	_G.Raft = false
	_G.RaftToken = (_G.RaftToken or 0) + 1
end

local function stopFarm(key)
	States[key] = false
	if key == "dumbbell" then
		stopRaftDumbbell()
	end
	if Threads[key] then
		pcall(task.cancel, Threads[key])
		Threads[key] = nil
	end
	if PillSync[key] then
		PillSync[key](false)
	end
end

local function stopAllFarms()
	for key in pairs(States) do
		local keepToggle = (key == "fly_mode" or key == "invis_mode" or key == "fling_active" or key == "bag_expand" or key == "noclip_mode" or key == "low_grav" or key == "spawn_shield" or key == "inf_jump" or key == "fov_pulse" or key == "headless_local")
		if not keepToggle then
			stopFarm(key)
		end
	end
	stopRaftDumbbell()
	setStatus("Stopped all farms • Anti-AFK ON")
end

local function startLoopFarm(key, fn)
	stopFarm(key)
	States[key] = true
	if PillSync[key] then
		PillSync[key](true)
	end
	Threads[key] = task.spawn(function()
		while States[key] and within24h() do
			fn()
			task.wait()
		end
		States[key] = false
		if PillSync[key] then
			PillSync[key](false)
		end
	end)
end

-- Raft Dumbbell Worker
local function startRaftDumbbell()
	stopFarm("dumbbell")
	local remote = DumbellRemote or (Remotes and Remotes:FindFirstChild("Dumbell"))
	if not remote then
		setStatus("Dumbell remote not found")
		return
	end

	States["dumbbell"] = true
	if PillSync["dumbbell"] then PillSync["dumbbell"](true) end

	_G.Raft = true
	_G.RaftToken = (_G.RaftToken or 0) + 1
	local myToken = _G.RaftToken

	local function spamWorker()
		local nextHand = 1
		while States["dumbbell"] and _G.Raft and _G.RaftToken == myToken and within24h() do
			for _ = 1, RAFT_BURST_PER_TICK do
				pcall(function()
					remote:FireServer("Rep", nextHand)
				end)
				nextHand = (nextHand == 1) and 2 or 1
			end
			task.wait()
		end
	end

	for _ = 1, RAFT_SPAWN_THREADS do
		task.spawn(spamWorker)
	end
	setStatus("Running: Raft Dumbbell Burst")
end

-- Bag Hitbox Expand
local SavedBagSizes = {}
local function setBagHitboxExpand(enabled)
	States["bag_expand"] = enabled
	if PillSync["bag_expand"] then PillSync["bag_expand"](enabled) end

	local bagFolder = workspace:FindFirstChild("PunchingBag")
	if not bagFolder then return end

	for _, part in ipairs(bagFolder:GetDescendants()) do
		if part:IsA("BasePart") then
			if enabled then
				if not SavedBagSizes[part] then
					SavedBagSizes[part] = part.Size
				end
				pcall(function()
					part.Size = BAG_EXPAND_SIZE
					part.Massless = true
				end)
			elseif SavedBagSizes[part] then
				pcall(function()
					part.Size = SavedBagSizes[part]
				end)
				SavedBagSizes[part] = nil
			end
		end
	end
	setStatus(enabled and "Bag Hitbox Expand: ON (local)" or "Bag Hitbox Expand: OFF")
end

local function SyncPunchingBag(snapPlayer, tapKey)
	pcall(function()
		local bagFolder = workspace:FindFirstChild("PunchingBag")
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not bagFolder then return end

		local parts = {}
		for _, v in ipairs(bagFolder:GetChildren()) do
			if v:IsA("MeshPart") or v:IsA("BasePart") then
				table.insert(parts, v)
			end
		end

		if #parts == 0 then
			local template = ReplicatedStorage:FindFirstChild("PunchingBagTemplate")
			if template and template:IsA("BasePart") then
				local clone = template:Clone()
				clone.CFrame = BAG_CFRAMES.bag
				clone.Parent = bagFolder
				table.insert(parts, clone)
			end
		end

		local anchorPos = BAG_CFRAMES.bag.Position
		for _, part in ipairs(parts) do
			part.CFrame = CFrame.new(anchorPos)
			if States["bag_expand"] then
				if not SavedBagSizes[part] then SavedBagSizes[part] = part.Size end
				part.Size = BAG_EXPAND_SIZE
			end
		end

		if snapPlayer and hrp then
			local dir = (BAG_CFRAMES.player.Position - anchorPos)
			if dir.Magnitude < 0.05 then
				dir = Vector3.new(0, 0, 1)
			else
				dir = Vector3.new(dir.X, 0, dir.Z).Unit
			end
			local closePos = anchorPos + dir * BAG_SNAP_DISTANCE + Vector3.new(0, 0.2, 0)
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			hrp.CFrame = CFrame.lookAt(closePos, Vector3.new(anchorPos.X, closePos.Y, anchorPos.Z))

			if tapKey then
				VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.A, false, game)
				task.delay(0.05, function()
					pcall(function()
						VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.A, false, game)
					end)
				end)
			end
		end
	end)
end

local function findBenchTarget()
	for _, obj in ipairs(workspace:GetDescendants()) do
		local name = obj.Name:lower()
		if (name:find("bench") or name:find("press")) and (obj:IsA("Seat") or obj:IsA("VehicleSeat")) then
			return obj, obj:FindFirstAncestorOfClass("Model")
		end
	end
	for _, obj in ipairs(workspace:GetDescendants()) do
		local name = obj.Name:lower()
		if obj:IsA("Model") and (name:find("bench") or name:find("press")) then
			local seat = obj:FindFirstChildWhichIsA("Seat", true) or obj:FindFirstChildWhichIsA("VehicleSeat", true)
			if seat then return seat, obj end
			local part = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
			if part then return part, obj end
		end
	end
	return nil, nil
end

local lastBenchSnap = 0
local function SyncBenchpress()
	local now = os.clock()
	if (now - lastBenchSnap) < 1.2 then return end
	lastBenchSnap = now

	pcall(function()
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hrp or not hum then return end
		if hum.Sit then return end

		local target, model = findBenchTarget()
		if not target then return end

		hrp.CFrame = target.CFrame + Vector3.new(0, 2.5, 0)
		task.wait(0.05)

		if target:IsA("Seat") or target:IsA("VehicleSeat") then
			target:Sit(hum)
		end

		local searchRoot = model or target
		local prompt = searchRoot:FindFirstChildWhichIsA("ProximityPrompt", true)
		if prompt and typeof(fireproximityprompt) == "function" then
			fireproximityprompt(prompt)
		end
	end)
end

local lastBagSync = 0

-- Local Stats & Movement Overrides (Unlimited custom WalkSpeed & JumpForce)
local StatOverrides = {
	WalkSpeed = nil,
	JumpPower = nil,
}

local function applyStatOverrides()
	local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	if StatOverrides.WalkSpeed then
		pcall(function() hum.WalkSpeed = StatOverrides.WalkSpeed end)
	end
	if StatOverrides.JumpPower then
		pcall(function()
			hum.UseJumpPower = true
			hum.JumpPower = StatOverrides.JumpPower
		end)
	end
end

local function collectStatContainers()
	local containers = {}
	for _, child in ipairs(LocalPlayer:GetChildren()) do
		local lname = child.Name:lower()
		if child:IsA("Folder") or child:IsA("Configuration") or lname:find("stat") or lname == "leaderstats" then
			table.insert(containers, child)
		end
	end
	if LocalPlayer.Character then
		for _, child in ipairs(LocalPlayer.Character:GetChildren()) do
			local lname = child.Name:lower()
			if child:IsA("Folder") or child:IsA("Configuration") or lname:find("stat") then
				table.insert(containers, child)
			end
		end
	end
	return containers
end

local function inspectStatsToOutput()
	local entries = {}
	local firstName = nil

	for _, container in ipairs(collectStatContainers()) do
		for _, desc in ipairs(container:GetDescendants()) do
			if desc:IsA("ValueBase") then
				if not firstName then firstName = desc.Name end
				table.insert(entries, string.format("%s/%s=%s", container.Name, desc.Name, tostring(desc.Value)))
			end
		end
		for attrName, attrVal in pairs(container:GetAttributes()) do
			if not firstName then firstName = attrName end
			table.insert(entries, string.format("%s.@%s=%s", container.Name, attrName, tostring(attrVal)))
		end
	end

	if firstName and StatNameBox and StatNameBox.Text == "" then
		StatNameBox.Text = firstName
	end

	if #entries > 0 then
		local fullList = table.concat(entries, " | ")
		warn("[LIK Stats Names] " .. fullList)
		setStatus("Names: " .. table.concat(entries, ", "))
	else
		warn("[LIK Stats Names] None found under LocalPlayer")
		setStatus("Stats: No stat folders/values found")
	end
end

local function setLocalValueStat(statName, newValue)
	local cleanName = tostring(statName or ""):match("^%s*(.-)%s*$")
	if cleanName == "" then
		setStatus("Stats: Enter or READ a stat name")
		return
	end
	local num = tonumber(newValue)
	if not num then
		setStatus("Stats: Enter a valid number")
		return
	end

	for _, container in ipairs(collectStatContainers()) do
		local target = container:FindFirstChild(cleanName, true)
		if target and target:IsA("ValueBase") then
			pcall(function() target.Value = num end)
			setStatus(string.format("Local %s -> %s (server may revert)", cleanName, tostring(num)))
			return
		end
	end
	setStatus("Stat not found: " .. cleanName)
end

-- Spawn Protection Bubble (Client ForceField)
local SpawnBubbleConn = nil
local function syncSpawnBubble(enabled)
	local char = LocalPlayer.Character
	if not char then return end
	local existingFF = char:FindFirstChild("LikSpawnBubble")
	if enabled then
		if not existingFF then
			local ff = Instance.new("ForceField")
			ff.Name = "LikSpawnBubble"
			ff.Visible = true
			ff.Parent = char
		end
	elseif existingFF then
		existingFF:Destroy()
	end
end

local function setSpawnProtection(enabled)
	States["spawn_shield"] = enabled
	if PillSync["spawn_shield"] then PillSync["spawn_shield"](enabled) end
	if SpawnBubbleConn then
		SpawnBubbleConn:Disconnect()
		SpawnBubbleConn = nil
	end
	syncSpawnBubble(enabled)
	if enabled then
		SpawnBubbleConn = RunService.Heartbeat:Connect(function()
			if States["spawn_shield"] then
				syncSpawnBubble(true)
			end
		end)
		setStatus("Spawn Bubble: ON (client ForceField)")
	else
		setStatus("Spawn Bubble: OFF")
	end
end

-- Infinite Jump
local InfJumpConn = nil
local function setInfiniteJump(enabled)
	States["inf_jump"] = enabled
	if PillSync["inf_jump"] then PillSync["inf_jump"](enabled) end
	if InfJumpConn then
		InfJumpConn:Disconnect()
		InfJumpConn = nil
	end
	if enabled then
		InfJumpConn = UserInputService.JumpRequest:Connect(function()
			if not States["inf_jump"] then return end
			local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
			end
		end)
		setStatus("Infinite Jump: ON")
	else
		setStatus("Infinite Jump: OFF")
	end
end

-- FOV Pulse / Disco
local FovConn = nil
local BaseFov = nil
local function setFovPulse(enabled)
	States["fov_pulse"] = enabled
	if PillSync["fov_pulse"] then PillSync["fov_pulse"](enabled) end
	if FovConn then
		FovConn:Disconnect()
		FovConn = nil
	end
	local cam = workspace.CurrentCamera
	if not enabled then
		if cam and BaseFov then cam.FieldOfView = BaseFov end
		BaseFov = nil
		setStatus("FOV Pulse: OFF")
		return
	end
	if cam then
		BaseFov = cam.FieldOfView
		FovConn = RunService.RenderStepped:Connect(function()
			if not States["fov_pulse"] or not workspace.CurrentCamera then return end
			workspace.CurrentCamera.FieldOfView = BaseFov + math.sin(os.clock() * 6) * 18
		end)
	end
	setStatus("FOV Pulse: ON")
end

-- Headless (Local)
local SavedHeadTrans = nil
local function setHeadlessLocal(enabled)
	States["headless_local"] = enabled
	if PillSync["headless_local"] then PillSync["headless_local"](enabled) end
	local head = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then return end
	if enabled then
		if SavedHeadTrans == nil then SavedHeadTrans = head.Transparency end
		head.Transparency = 1
		for _, d in ipairs(head:GetDescendants()) do
			if d:IsA("Decal") then d.Transparency = 1 end
		end
		setStatus("Local Headless: ON")
	else
		if SavedHeadTrans ~= nil then head.Transparency = SavedHeadTrans end
		SavedHeadTrans = nil
		for _, d in ipairs(head:GetDescendants()) do
			if d:IsA("Decal") then d.Transparency = 0 end
		end
		setStatus("Local Headless: OFF")
	end
end

-- Tangibility / Noclip Controller
local SavedNoclipCollide = {}
local NoclipConn = nil

local function setNoclip(enabled)
	States["noclip_mode"] = enabled
	if PillSync["noclip_mode"] then PillSync["noclip_mode"](enabled) end

	if NoclipConn then
		NoclipConn:Disconnect()
		NoclipConn = nil
	end

	if not enabled then
		local char = LocalPlayer.Character
		if char then
			for part, wasCollide in pairs(SavedNoclipCollide) do
				if part and part.Parent then
					pcall(function() part.CanCollide = wasCollide end)
				end
			end
		end
		table.clear(SavedNoclipCollide)
		setStatus("Noclip / Tangibility: OFF")
		return
	end

	NoclipConn = RunService.Stepped:Connect(function()
		local char = LocalPlayer.Character
		if not char then return end
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				if SavedNoclipCollide[part] == nil then
					SavedNoclipCollide[part] = part.CanCollide
				end
				part.CanCollide = false
			end
		end
	end)
	setStatus("Noclip / Tangibility: ON (pass through)")
end

-- Low Gravity Toggle
local SavedGravity = nil
local function setLowGravity(enabled)
	States["low_grav"] = enabled
	if PillSync["low_grav"] then PillSync["low_grav"](enabled) end

	if enabled then
		if SavedGravity == nil then SavedGravity = workspace.Gravity end
		workspace.Gravity = 35
		setStatus("Low Gravity: ON (35)")
	else
		if SavedGravity ~= nil then
			workspace.Gravity = SavedGravity
			SavedGravity = nil
		else
			workspace.Gravity = 196.2
		end
		setStatus("Low Gravity: OFF")
	end
end

-- Click-TP Toggle
local ClickTpConn = nil
local function setClickTp(enabled)
	States["click_tp"] = enabled
	if PillSync["click_tp"] then PillSync["click_tp"](enabled) end

	if ClickTpConn then
		ClickTpConn:Disconnect()
		ClickTpConn = nil
	end
	if not enabled then
		setStatus("Click-TP: OFF")
		return
	end

	local mouse = LocalPlayer:GetMouse()
	ClickTpConn = mouse.Button1Down:Connect(function()
		if not States["click_tp"] then return end
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and mouse.Hit then
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 3, 0))
		end
	end)
	setStatus("Click-TP: ON (Tap/Click ground)")
end

-- Mobile + PC Fly Controller
local Fly = {
	Active = false,
	Conn = nil,
	BodyVel = nil,
	BodyGyro = nil,
	Speed = 65,
	Vertical = 0,
}

local flyControlsFrame

local function cleanupFly()
	if Fly.Conn then Fly.Conn:Disconnect() Fly.Conn = nil end
	if Fly.BodyVel then Fly.BodyVel:Destroy() Fly.BodyVel = nil end
	if Fly.BodyGyro then Fly.BodyGyro:Destroy() Fly.BodyGyro = nil end
	local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum.PlatformStand = false end
	Fly.Vertical = 0
	if flyControlsFrame then flyControlsFrame.Visible = false end
end

local function setFly(enabled)
	Fly.Active = enabled
	States["fly_mode"] = enabled
	if PillSync["fly_mode"] then PillSync["fly_mode"](enabled) end

	cleanupFly()
	if not enabled then
		setStatus("Stopped: Fly Mode")
		return
	end

	local char = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
	local hrp = char:WaitForChild("HumanoidRootPart")
	local hum = char:WaitForChild("Humanoid")

	local bv = Instance.new("BodyVelocity")
	bv.Name = "LikFlyVel"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.Velocity = Vector3.zero
	bv.Parent = hrp

	local bg = Instance.new("BodyGyro")
	bg.Name = "LikFlyGyro"
	bg.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
	bg.P = 1e4
	bg.CFrame = hrp.CFrame
	bg.Parent = hrp

	Fly.BodyVel = bv
	Fly.BodyGyro = bg
	hum.PlatformStand = false
	if flyControlsFrame then flyControlsFrame.Visible = true end

	Fly.Conn = RunService.Heartbeat:Connect(function()
		if not Fly.Active or not hrp.Parent then
			cleanupFly()
			return
		end
		local cam = workspace.CurrentCamera
		if not cam then return end

		local moveDir = hum.MoveDirection
		local vertical = Fly.Vertical
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then vertical = 1 end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
			vertical = -1
		end

		local finalDir = Vector3.new(moveDir.X, vertical, moveDir.Z)
		if finalDir.Magnitude > 0 then finalDir = finalDir.Unit end

		bv.Velocity = finalDir * Fly.Speed
		bg.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + cam.CFrame.LookVector)
	end)

	setStatus("Fly ON (Thumbstick/WASD + UP/DN)")
end

-- Invisibility Controller (Best-effort + FE note)
local SavedTransparency = {}
local InvisConn = nil

local function applyInvisToCharacter(char, enabled)
	if not char then return end
	for _, obj in ipairs(char:GetDescendants()) do
		if obj:IsA("BasePart") or obj:IsA("Decal") then
			if enabled then
				if SavedTransparency[obj] == nil then
					SavedTransparency[obj] = obj.Transparency
				end
				pcall(function()
					obj.Transparency = 1
					if obj:IsA("BasePart") then
						obj.LocalTransparencyModifier = 1
					end
				end)
			else
				if SavedTransparency[obj] ~= nil then
					pcall(function() obj.Transparency = SavedTransparency[obj] end)
					SavedTransparency[obj] = nil
				end
				if obj:IsA("BasePart") then
					pcall(function() obj.LocalTransparencyModifier = 0 end)
				end
			end
		elseif obj:IsA("BillboardGui") or obj:IsA("SurfaceGui") then
			if enabled then
				if SavedTransparency[obj] == nil then SavedTransparency[obj] = obj.Enabled end
				pcall(function() obj.Enabled = false end)
			elseif SavedTransparency[obj] ~= nil then
				pcall(function() obj.Enabled = SavedTransparency[obj] end)
				SavedTransparency[obj] = nil
			end
		end
	end
end

local function setInvisible(enabled)
	States["invis_mode"] = enabled
	if PillSync["invis_mode"] then PillSync["invis_mode"](enabled) end

	if InvisConn then
		InvisConn:Disconnect()
		InvisConn = nil
	end

	local char = LocalPlayer.Character
	applyInvisToCharacter(char, enabled)

	if enabled then
		InvisConn = RunService.Heartbeat:Connect(function()
			if not States["invis_mode"] then return end
			applyInvisToCharacter(LocalPlayer.Character, true)
		end)
		setStatus("Invis ON (FE: others may still see rig)")
	else
		table.clear(SavedTransparency)
		setStatus("Invisibility: OFF")
	end
end

-- Fling & Target Controller (No-Spin, Auto-Return)
local Fling = {
	Target = nil,
	Active = false,
	Thread = nil,
	SavedCFrame = nil,
	SavedCollide = {},
	Spectating = false,
}

local function restoreCamera()
	local cam = workspace.CurrentCamera
	local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if cam and hum then
		cam.CameraType = Enum.CameraType.Custom
		cam.CameraSubject = hum
	end
end

local function restoreCharacterAfterFling()
	local char = LocalPlayer.Character
	if char then
		for part, wasCollide in pairs(Fling.SavedCollide) do
			if part and part.Parent then
				pcall(function() part.CanCollide = wasCollide end)
			end
		end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp then
			local bav = hrp:FindFirstChild("LikFlingSpin")
			if bav then bav:Destroy() end
			local lv = hrp:FindFirstChild("LikFlingVel")
			if lv then lv:Destroy() end
			hrp.AssemblyAngularVelocity = Vector3.zero
			hrp.AssemblyLinearVelocity = Vector3.zero
			if Fling.SavedCFrame then
				pcall(function() hrp.CFrame = Fling.SavedCFrame end)
			end
		end
	end
	table.clear(Fling.SavedCollide)
	Fling.SavedCFrame = nil
	if not Fling.Spectating then
		restoreCamera()
	end
end

local function stopFling()
	Fling.Active = false
	States["fling_active"] = false
	if Fling.Thread then
		pcall(task.cancel, Fling.Thread)
		Fling.Thread = nil
	end
	if PillSync["fling_active"] then PillSync["fling_active"](false) end
	restoreCharacterAfterFling()
	setStatus("Fling stopped")
end

local function startFling(targetPlayer)
	if not targetPlayer or not targetPlayer.Parent or targetPlayer == LocalPlayer then
		setStatus("Fling: Tap a player in the list first")
		return
	end
	stopFling()
	if Fly.Active then setFly(false) end

	Fling.Target = targetPlayer
	Fling.Active = true
	States["fling_active"] = true
	if PillSync["fling_active"] then PillSync["fling_active"](true) end

	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or not hrp then
		setStatus("Fling: Character not ready")
		Fling.Active = false
		States["fling_active"] = false
		if PillSync["fling_active"] then PillSync["fling_active"](false) end
		return
	end

	if hum.Sit then
		hum.Sit = false
		task.wait(0.05)
	end

	Fling.SavedCFrame = hrp.CFrame
	table.clear(Fling.SavedCollide)
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") then
			Fling.SavedCollide[d] = d.CanCollide
			d.CanCollide = true
		end
	end

	local lv = Instance.new("BodyVelocity")
	lv.Name = "LikFlingVel"
	lv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
	lv.P = 1e5
	lv.Parent = hrp

	setStatus("Flinging (No-Spin): " .. targetPlayer.Name)

	Fling.Thread = task.spawn(function()
		local startTick = os.clock()
		while Fling.Active and (os.clock() - startTick) < 10 do
			local target = Fling.Target
			if not target or not target.Parent then break end
			local tChar = target.Character
			local tHrp = tChar and tChar:FindFirstChild("HumanoidRootPart")
			local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
			local c = LocalPlayer.Character
			local root = c and c:FindFirstChild("HumanoidRootPart")
			if not tHrp or not root or (tHum and tHum.Health <= 0) then
				break
			end

			pcall(function()
				root.AssemblyAngularVelocity = Vector3.zero
				local lead = tHrp.AssemblyLinearVelocity * 0.15
				local contactPos = tHrp.Position + lead
				if Fling.SavedCFrame and (contactPos - Fling.SavedCFrame.Position).Magnitude > 260 then
					contactPos = tHrp.Position
				end
				root.CFrame = CFrame.new(contactPos, contactPos + tHrp.CFrame.LookVector)
				local dir = (tHrp.Position - root.Position)
				local push = (dir.Magnitude > 0.05) and dir.Unit or Vector3.new(0, 0, -1)
				local vel = (push * 140) + Vector3.new(0, 65, 0)
				lv.Velocity = vel
				root.AssemblyLinearVelocity = vel
			end)
			RunService.Heartbeat:Wait()
		end
		stopFling()
	end)
end

local function resetTargetPlayer(targetPlayer)
	if not targetPlayer or not targetPlayer.Parent then
		setStatus("Reset: Select a player first")
		return
	end
	if targetPlayer == LocalPlayer then
		local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum.Health = 0 end
		setStatus("Resetting self...")
		return
	end
	local tChar = targetPlayer.Character
	local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
	local ok = false
	if tHum then
		ok = pcall(function() tHum.Health = 0 end)
	end
	if ok and tHum and tHum.Health == 0 then
		setStatus("Reset applied to " .. targetPlayer.Name .. " (local/FE)")
	else
		setStatus("Reset blocked by FE server for " .. targetPlayer.Name)
	end
end

LocalPlayer.CharacterAdded:Connect(function()
	SavedTransparency = {}
	SavedHeadTrans = nil
	table.clear(SavedNoclipCollide)
	table.clear(Fling.SavedCollide)
	Fling.SavedCFrame = nil
	if Fling.Active then stopFling() end
	task.wait(0.4)
	applyStatOverrides()
	if Fly.Active then setFly(true) end
	if States["invis_mode"] then setInvisible(true) end
	if States["noclip_mode"] then setNoclip(true) end
	if States["low_grav"] then setLowGravity(true) end
	if States["spawn_shield"] then setSpawnProtection(true) end
	if States["inf_jump"] then setInfiniteJump(true) end
	if States["headless_local"] then setHeadlessLocal(true) end
end)

Players.PlayerRemoving:Connect(function(plr)
	if Fling.Active and Fling.Target == plr then
		stopFling()
	end
end)

-- Preserved / Extracted Functions
local Farms = {
	HealthTraining = function() FireBurst(DoubleRegRemote, 2) end,
	Benchpress1 = function() SyncBenchpress() FireBurst(BenchRemote, 3) end,
	Benchpress2 = function() SyncBenchpress() FireBurst(BenchRemote, 6) end,
	Benchpress3 = function()
		SyncBenchpress()
		FireBurst(BenchRemote, 1, 2.5)
		FireBurst(BenchRemote, 2)
		FireBurst(PushUpRemote, 2)
		FireBurst(BenchRemote, 6)
		FireBurst(PushUpRemote, 3)
		FireBurst(PushUpRemote, 4, 2.5)
	end,
	TurboJumpKick = function()
		_G.jumpKick = true
		local now = os.clock()
		if (now - lastBagSync) >= 0.25 then
			lastBagSync = now
			SyncPunchingBag(true, false)
			if AttackRemote then pcall(function() AttackRemote:FireServer(math.random(1, 5)) end) end
		end
		local ok = true
		for _ = 1, BURST_PER_FRAME do
			local success, err = pcall(function()
				if JumpKickRemote then JumpKickRemote:FireServer() end
			end)
			if not success then
				ok = false
				warn("JumpKick error:", err)
				task.wait(1)
				break
			end
		end
		if not ok then task.wait(0.2) end
	end,
	GhostJumpAndReg = function()
		_G.Ghost = true
		task.spawn(FireBurst, JumpKickRemote, 1)
		task.spawn(FireBurst, DoubleRegRemote, 1)
	end,
	DoubleRegSolo = function() FireBurst(DoubleRegRemote, 2) end,
	BenchPlusPushUp = function()
		SyncBenchpress()
		task.spawn(FireBurst, BenchRemote, 1, 2.5)
		task.spawn(FireBurst, BenchRemote, 2)
		task.spawn(FireBurst, BenchRemote, 6)
		task.spawn(FireBurst, PushUpRemote, 2)
		task.spawn(FireBurst, PushUpRemote, 3)
		task.spawn(FireBurst, PushUpRemote, 4, 2.5)
	end,
	PushUpPlusSitUp = function()
		FireBurst(PushUpRemote, 1, 2.5)
		FireBurst(PushUpRemote, 2)
		FireBurst(SitUpRemote, 2)
		FireBurst(PushUpRemote, 6)
		FireBurst(SitUpRemote, 3)
		FireBurst(SitUpRemote, 4, 2.5)
	end,
	BakPattern = function()
		_G.bak = true
		SyncBenchpress()
		FireBurst(BenchRemote, 3)
		FireBurst(PushUpRemote, 2)
		FireBurst(BenchRemote, 5)
		FireBurst(PushUpRemote, 2)
		FireBurst(BenchRemote, 5)
		FireBurst(PushUpRemote, 2)
		FireBurst(BenchRemote, 5)
		FireBurst(PushUpRemote, 2)
		FireBurst(BenchRemote, 4)
	end,
	PushUpSolo = function() FireBurst(PushUpRemote, 4) end,
	SitUpSolo = function() FireBurst(SitUpRemote, 4) end,
	TreadStamina = function() FireBurst(TreadRemote, 9) end,
	PunchingBag = function()
		SyncPunchingBag(true, true)
		if AttackRemote then pcall(function() AttackRemote:FireServer(math.random(1, 5)) end) end
	end,
}

-- Global Anti-AFK
LocalPlayer.Idled:Connect(function()
	pcall(function()
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new())
	end)
	idleAlertUntil = os.clock() + 2
	setStatus("Roblox tried to kick u but i kicked him instead")
end)

-- UI Build
local ba = Instance.new("ScreenGui")
ba.Name = "LikPortableHubGui"
ba.ResetOnSpawn = false
ba.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ba.Parent = parentGui

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 368, 0, 420)
mainFrame.Position = UDim2.new(0.64, 0, 0.11, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(22, 24, 30)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Parent = ba
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 10)

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(0, 225, 255)
mainStroke.Thickness = 1.2
mainStroke.Transparency = 0.35
mainStroke.Parent = mainFrame

local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.Size = UDim2.new(1, 0, 0, 38)
topBar.BackgroundColor3 = Color3.fromRGB(30, 33, 42)
topBar.BorderSizePixel = 0
topBar.Parent = mainFrame
Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 10)

local topFix = Instance.new("Frame")
topFix.Size = UDim2.new(1, 0, 0, 10)
topFix.Position = UDim2.new(0, 0, 1, -10)
topFix.BackgroundColor3 = Color3.fromRGB(30, 33, 42)
topFix.BorderSizePixel = 0
topFix.Parent = topBar

local accentDot = Instance.new("Frame")
accentDot.Size = UDim2.new(0, 8, 0, 8)
accentDot.Position = UDim2.new(0, 12, 0.5, -4)
accentDot.BackgroundColor3 = Color3.fromRGB(0, 255, 170)
accentDot.BorderSizePixel = 0
accentDot.Parent = topBar
Instance.new("UICorner", accentDot).CornerRadius = UDim.new(1, 0)

local ca = Instance.new("TextLabel")
ca.Size = UDim2.new(1, -158, 1, 0)
ca.Position = UDim2.new(0, 28, 0, 0)
ca.BackgroundTransparency = 1
ca.Font = Enum.Font.GothamBold
ca.Text = "LIK Farm Hub • Anti AFK"
ca.TextColor3 = Color3.fromRGB(235, 245, 255)
ca.TextSize = 14
ca.TextXAlignment = Enum.TextXAlignment.Left
ca.Parent = topBar

local flingOpenBtn = Instance.new("TextButton")
flingOpenBtn.Name = "FlingOpenBtn"
flingOpenBtn.Size = UDim2.new(0, 52, 0, 24)
flingOpenBtn.Position = UDim2.new(1, -130, 0.5, -12)
flingOpenBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 64)
flingOpenBtn.Font = Enum.Font.GothamBold
flingOpenBtn.Text = "FLING"
flingOpenBtn.TextColor3 = Color3.fromRGB(0, 255, 255)
flingOpenBtn.TextSize = 10
flingOpenBtn.Parent = topBar
Instance.new("UICorner", flingOpenBtn).CornerRadius = UDim.new(0, 6)

local stopAllBtn = Instance.new("TextButton")
stopAllBtn.Name = "StopAllBtn"
stopAllBtn.Size = UDim2.new(0, 32, 0, 24)
stopAllBtn.Position = UDim2.new(1, -72, 0.5, -12)
stopAllBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 64)
stopAllBtn.Font = Enum.Font.GothamBold
stopAllBtn.Text = "X"
stopAllBtn.TextColor3 = Color3.fromRGB(0, 255, 170)
stopAllBtn.TextSize = 12
stopAllBtn.Parent = topBar
Instance.new("UICorner", stopAllBtn).CornerRadius = UDim.new(0, 6)

local minBtn = Instance.new("TextButton")
minBtn.Name = "MinimizeBtn"
minBtn.Size = UDim2.new(0, 28, 0, 24)
minBtn.Position = UDim2.new(1, -36, 0.5, -12)
minBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 64)
minBtn.Font = Enum.Font.GothamBold
minBtn.Text = "-"
minBtn.TextColor3 = Color3.fromRGB(0, 255, 255)
minBtn.TextSize = 16
minBtn.Parent = topBar
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 6)

stopAllBtn.MouseButton1Click:Connect(function()
	stopAllFarms()
	stopFling()
	setFly(false)
	setNoclip(false)
	setClickTp(false)
	setLowGravity(false)
	setSpawnProtection(false)
	setInfiniteJump(false)
	setFovPulse(false)
	setHeadlessLocal(false)
end)

local da = Instance.new("Frame")
da.Size = UDim2.new(1, -24, 1, -50)
da.Position = UDim2.new(0, 12, 0, 44)
da.BackgroundTransparency = 1
da.Parent = mainFrame

StatusLabel = Instance.new("TextLabel")
StatusLabel.Size = UDim2.new(1, 0, 0, 34)
StatusLabel.BackgroundColor3 = Color3.fromRGB(16, 18, 23)
StatusLabel.Font = Enum.Font.GothamMedium
StatusLabel.Text = "Status: Active • Anti-AFK ON"
StatusLabel.TextColor3 = Color3.fromRGB(0, 255, 255)
StatusLabel.TextSize = 12
StatusLabel.TextWrapped = true
StatusLabel.Parent = da
Instance.new("UICorner", StatusLabel).CornerRadius = UDim.new(0, 8)

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, 0, 1, -64)
scroll.Position = UDim2.new(0, 0, 0, 40)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 6
scroll.ScrollBarImageColor3 = Color3.fromRGB(0, 225, 255)
scroll.ScrollingDirection = Enum.ScrollingDirection.Y
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.Parent = da

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 6)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = scroll

local pad = Instance.new("UIPadding")
pad.PaddingRight = UDim.new(0, 8)
pad.PaddingBottom = UDim.new(0, 18)
pad.Parent = scroll

local orderIdx = 0
local function addSection(title)
	orderIdx += 1
	local lbl = Instance.new("TextLabel")
	lbl.LayoutOrder = orderIdx
	lbl.Size = UDim2.new(1, 0, 0, 20)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = string.upper(title)
	lbl.TextColor3 = Color3.fromRGB(0, 255, 170)
	lbl.TextSize = 11
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = scroll
end

local function addToggleButton(labelText, key, farmFn, customToggleHandler)
	orderIdx += 1
	local btn = Instance.new("TextButton")
	btn.LayoutOrder = orderIdx
	btn.Size = UDim2.new(1, 0, 0, 34)
	btn.BackgroundColor3 = Color3.fromRGB(16, 18, 23)
	btn.AutoButtonColor = false
	btn.Text = ""
	btn.Parent = scroll
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

	local bStroke = Instance.new("UIStroke")
	bStroke.Color = Color3.fromRGB(45, 50, 64)
	bStroke.Thickness = 1
	bStroke.Parent = btn

	local txt = Instance.new("TextLabel")
	txt.Size = UDim2.new(1, -76, 1, 0)
	txt.Position = UDim2.new(0, 12, 0, 0)
	txt.BackgroundTransparency = 1
	txt.Font = Enum.Font.GothamMedium
	txt.Text = labelText
	txt.TextColor3 = Color3.fromRGB(235, 245, 255)
	txt.TextSize = 12
	txt.TextXAlignment = Enum.TextXAlignment.Left
	txt.Parent = btn

	local pill = Instance.new("TextLabel")
	pill.Size = UDim2.new(0, 56, 0, 20)
	pill.Position = UDim2.new(1, -64, 0.5, -10)
	pill.BackgroundColor3 = Color3.fromRGB(45, 50, 64)
	pill.Font = Enum.Font.GothamBold
	pill.Text = "OFF"
	pill.TextColor3 = Color3.fromRGB(150, 175, 200)
	pill.TextSize = 10
	pill.Parent = btn
	Instance.new("UICorner", pill).CornerRadius = UDim.new(0, 5)

	PillSync[key] = function(active)
		if active then
			pill.Text = "ON"
			pill.BackgroundColor3 = Color3.fromRGB(0, 255, 170)
			pill.TextColor3 = Color3.fromRGB(16, 18, 23)
			bStroke.Color = Color3.fromRGB(0, 225, 255)
		else
			pill.Text = "OFF"
			pill.BackgroundColor3 = Color3.fromRGB(45, 50, 64)
			pill.TextColor3 = Color3.fromRGB(150, 175, 200)
			bStroke.Color = Color3.fromRGB(45, 50, 64)
		end
	end

	btn.MouseButton1Click:Connect(function()
		if customToggleHandler then
			customToggleHandler(not States[key])
			return
		end
		local turningOn = not States[key]
		if turningOn then
			startLoopFarm(key, farmFn)
			setStatus("Running: " .. labelText)
		else
			stopFarm(key)
			setStatus("Stopped: " .. labelText)
		end
	end)
end

local function addActionButton(labelText, tagText, cb)
	orderIdx += 1
	local btn = Instance.new("TextButton")
	btn.LayoutOrder = orderIdx
	btn.Size = UDim2.new(1, 0, 0, 34)
	btn.BackgroundColor3 = Color3.fromRGB(16, 18, 23)
	btn.AutoButtonColor = false
	btn.Text = ""
	btn.Parent = scroll
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

	local bStroke = Instance.new("UIStroke")
	bStroke.Color = Color3.fromRGB(45, 50, 64)
	bStroke.Thickness = 1
	bStroke.Parent = btn

	local txt = Instance.new("TextLabel")
	txt.Size = UDim2.new(1, -86, 1, 0)
	txt.Position = UDim2.new(0, 12, 0, 0)
	txt.BackgroundTransparency = 1
	txt.Font = Enum.Font.GothamMedium
	txt.Text = labelText
	txt.TextColor3 = Color3.fromRGB(235, 245, 255)
	txt.TextSize = 12
	txt.TextXAlignment = Enum.TextXAlignment.Left
	txt.Parent = btn

	local tag = Instance.new("TextLabel")
	tag.Size = UDim2.new(0, 66, 0, 20)
	tag.Position = UDim2.new(1, -74, 0.5, -10)
	tag.BackgroundColor3 = Color3.fromRGB(45, 50, 64)
	tag.Font = Enum.Font.GothamBold
	tag.Text = tagText
	tag.TextColor3 = Color3.fromRGB(0, 255, 255)
	tag.TextSize = 10
	tag.Parent = btn
	Instance.new("UICorner", tag).CornerRadius = UDim.new(0, 5)

	btn.MouseButton1Click:Connect(function()
		pcall(cb)
		setStatus("Ran: " .. labelText)
	end)
end

local function addNumberSetterRow(labelText, placeholderVal, buttonText, onApply)
	orderIdx += 1
	local row = Instance.new("Frame")
	row.LayoutOrder = orderIdx
	row.Size = UDim2.new(1, 0, 0, 36)
	row.BackgroundColor3 = Color3.fromRGB(16, 18, 23)
	row.Parent = scroll
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
	local rStroke = Instance.new("UIStroke")
	rStroke.Color = Color3.fromRGB(45, 50, 64)
	rStroke.Thickness = 1
	rStroke.Parent = row

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.42, -8, 1, 0)
	lbl.Position = UDim2.new(0, 10, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamMedium
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(235, 245, 255)
	lbl.TextSize = 11
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = row

	local numBox = Instance.new("TextBox")
	numBox.Size = UDim2.new(0.28, -6, 0, 24)
	numBox.Position = UDim2.new(0.42, 0, 0.5, -12)
	numBox.BackgroundColor3 = Color3.fromRGB(30, 33, 42)
	numBox.Font = Enum.Font.Gotham
	numBox.PlaceholderText = placeholderVal
	numBox.Text = ""
	numBox.TextColor3 = Color3.fromRGB(0, 255, 255)
	numBox.TextSize = 11
	numBox.Parent = row
	Instance.new("UICorner", numBox).CornerRadius = UDim.new(0, 5)

	local applyBtn = Instance.new("TextButton")
	applyBtn.Size = UDim2.new(0.3, -8, 0, 24)
	applyBtn.Position = UDim2.new(0.7, 2, 0.5, -12)
	applyBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 64)
	applyBtn.Font = Enum.Font.GothamBold
	applyBtn.Text = buttonText
	applyBtn.TextColor3 = Color3.fromRGB(0, 255, 170)
	applyBtn.TextSize = 10
	applyBtn.Parent = row
	Instance.new("UICorner", applyBtn).CornerRadius = UDim.new(0, 5)

	applyBtn.MouseButton1Click:Connect(function()
		local n = tonumber(numBox.Text)
		if not n then
			setStatus("Enter a valid number for " .. labelText)
			return
		end
		onApply(n)
	end)
end

local function addStatSetterRow(placeholderStat, placeholderVal, buttonText)
	orderIdx += 1
	local row = Instance.new("Frame")
	row.LayoutOrder = orderIdx
	row.Size = UDim2.new(1, 0, 0, 36)
	row.BackgroundColor3 = Color3.fromRGB(16, 18, 23)
	row.Parent = scroll
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
	local rStroke = Instance.new("UIStroke")
	rStroke.Color = Color3.fromRGB(45, 50, 64)
	rStroke.Thickness = 1
	rStroke.Parent = row

	local nameBox = Instance.new("TextBox")
	nameBox.Size = UDim2.new(0.42, -8, 0, 24)
	nameBox.Position = UDim2.new(0, 6, 0.5, -12)
	nameBox.BackgroundColor3 = Color3.fromRGB(30, 33, 42)
	nameBox.Font = Enum.Font.Gotham
	nameBox.PlaceholderText = placeholderStat
	nameBox.Text = ""
	nameBox.TextColor3 = Color3.fromRGB(235, 245, 255)
	nameBox.TextSize = 11
	nameBox.Parent = row
	Instance.new("UICorner", nameBox).CornerRadius = UDim.new(0, 5)
	StatNameBox = nameBox

	local valBox = Instance.new("TextBox")
	valBox.Size = UDim2.new(0.28, -6, 0, 24)
	valBox.Position = UDim2.new(0.42, 0, 0.5, -12)
	valBox.BackgroundColor3 = Color3.fromRGB(30, 33, 42)
	valBox.Font = Enum.Font.Gotham
	valBox.PlaceholderText = placeholderVal
	valBox.Text = ""
	valBox.TextColor3 = Color3.fromRGB(0, 255, 255)
	valBox.TextSize = 11
	valBox.Parent = row
	Instance.new("UICorner", valBox).CornerRadius = UDim.new(0, 5)

	local setBtn = Instance.new("TextButton")
	setBtn.Size = UDim2.new(0.3, -8, 0, 24)
	setBtn.Position = UDim2.new(0.7, 2, 0.5, -12)
	setBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 64)
	setBtn.Font = Enum.Font.GothamBold
	setBtn.Text = buttonText
	setBtn.TextColor3 = Color3.fromRGB(0, 255, 170)
	setBtn.TextSize = 10
	setBtn.Parent = row
	Instance.new("UICorner", setBtn).CornerRadius = UDim.new(0, 5)

	setBtn.MouseButton1Click:Connect(function()
		setLocalValueStat(nameBox.Text, valBox.Text)
	end)
end

addSection("Health Training")
addToggleButton("Health Training Farm", "health_train", Farms.HealthTraining)

addSection("Benchpress Farms (Auto-Seat)")
addToggleButton("Benchpress 1 Farm", "bench_1", Farms.Benchpress1)
addToggleButton("Benchpress 2 Farm", "bench_2", Farms.Benchpress2)
addToggleButton("Benchpress 3 Farm (Og ck)", "bench_3", Farms.Benchpress3)

addSection("Strength Farm (Turbo Grind)")
addToggleButton("Turbo JumpKick + Bag (No Jump)", "turbo_strength", Farms.TurboJumpKick)
addToggleButton("Ghost JumpKick + DoubleReg", "ghost_combo", Farms.GhostJumpAndReg)
addToggleButton("DoubleReg Solo", "double_reg", Farms.DoubleRegSolo)
addToggleButton("Raft Dumbbell Burst (2x100)", "dumbbell", nil, function(enabled)
	if enabled then startRaftDumbbell() else stopFarm("dumbbell"); setStatus("Stopped: Raft Dumbbell") end
end)

addSection("Pushup & Stamina")
addToggleButton("Bench + PushUp (Simultaneous)", "bench_push", Farms.BenchPlusPushUp)
addToggleButton("PushUp + SitUp Combo", "push_sit", Farms.PushUpPlusSitUp)
addToggleButton("_G.bak Burst (Bench + PushUp)", "bak_burst", Farms.BakPattern)
addToggleButton("PushUp Solo", "push_solo", Farms.PushUpSolo)
addToggleButton("SitUp Solo", "sit_solo", Farms.SitUpSolo)
addToggleButton("Stamina / Treadmill (9x Burst)", "tread_stamina", Farms.TreadStamina)
addToggleButton("PunchingBag CFrame + VIM", "bag_farm", Farms.PunchingBag)
addToggleButton("Bag Hitbox Expand (Local)", "bag_expand", nil, setBagHitboxExpand)

addSection("Movement, Speed & Jump")
addNumberSetterRow("Custom WalkSpeed", "e.g. 120", "SET SPD", function(val)
	StatOverrides.WalkSpeed = math.max(0, val)
	applyStatOverrides()
	setStatus("Custom WalkSpeed -> " .. tostring(StatOverrides.WalkSpeed))
end)
addNumberSetterRow("Custom JumpForce", "e.g. 150", "SET JMP", function(val)
	StatOverrides.JumpPower = math.max(0, val)
	applyStatOverrides()
	setStatus("Custom JumpForce -> " .. tostring(StatOverrides.JumpPower))
end)
addToggleButton("Spawn Protection (Bubble)", "spawn_shield", nil, setSpawnProtection)
addToggleButton("Noclip / Pass-Through", "noclip_mode", nil, setNoclip)
addToggleButton("Invisibility (Best-Effort)", "invis_mode", nil, setInvisible)
addToggleButton("Fly Mode (Mobile + PC)", "fly_mode", nil, setFly)
addToggleButton("Infinite Jump", "inf_jump", nil, setInfiniteJump)
addToggleButton("Click-TP (Tap/Click)", "click_tp", nil, setClickTp)
addToggleButton("Low Gravity (35)", "low_grav", nil, setLowGravity)

addSection("Fun & Recovery")
addToggleButton("FOV Pulse", "fov_pulse", nil, setFovPulse)
addToggleButton("Local Headless", "headless_local", nil, setHeadlessLocal)
addActionButton("Rejoin Current Server", "HOP", function()
	TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
end)
addActionButton("Sit-Break / Unstick", "FIX", function()
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hum then hum.Sit = false; hum.PlatformStand = false end
	if hrp then
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = hrp.CFrame + Vector3.new(0, 4, 0)
	end
end)

addSection("Utils")
addActionButton("No Stun (Stats & Remote)", "RUN", function()
	local stats = LocalPlayer:FindFirstChild("StatsFolder")
	local stunned = stats and stats:FindFirstChild("Stunned")
	if stunned then stunned:Destroy() end
	local stunRemote = Remotes and Remotes:FindFirstChild("Stun")
	if stunRemote then stunRemote:Destroy() end
end)
addActionButton("HideName (PlayerHeader)", "RUN", function()
	local header = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Head") and LocalPlayer.Character.Head:FindFirstChild("PlayerHeader")
	if header then header:Destroy() end
end)
addActionButton("Strip Accessories & Clothes", "RUN", function()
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
addActionButton("Invite Dojo Players", "RUN", function()
	if not InviteRemote then return end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			pcall(function() InviteRemote:FireServer(plr.Name) end)
		end
	end
end)

addSection("Stats (Local Only)")
addActionButton("Read Stat Names & Values", "READ", inspectStatsToOutput)
addStatSetterRow("Stat Name", "Value", "SET LOCAL")
addActionButton("Set Local WalkSpeed = 36", "SPEED", function()
	StatOverrides.WalkSpeed = 36
	applyStatOverrides()
end)
addActionButton("Reset Local Speed & Jump", "RESET", function()
	StatOverrides.WalkSpeed = nil
	StatOverrides.JumpPower = nil
	local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = 16
		hum.JumpPower = 50
	end
end)

local _b = Instance.new("TextLabel")
_b.Size = UDim2.new(1, 0, 0, 20)
_b.Position = UDim2.new(0, 0, 1, -20)
_b.BackgroundTransparency = 1
_b.Font = Enum.Font.Gotham
_b.Text = "made by lik"
_b.TextColor3 = Color3.fromRGB(150, 175, 200)
_b.TextSize = 11
_b.Parent = da

-- Dedicated Fling & Target Window
local flingFrame = Instance.new("Frame")
flingFrame.Name = "FlingWindow"
flingFrame.Size = UDim2.new(0, 304, 0, 382)
flingFrame.Position = UDim2.new(0.32, 0, 0.14, 0)
flingFrame.BackgroundColor3 = Color3.fromRGB(22, 24, 30)
flingFrame.BorderSizePixel = 0
flingFrame.Visible = false
flingFrame.Active = true
flingFrame.Parent = ba
Instance.new("UICorner", flingFrame).CornerRadius = UDim.new(0, 10)
local flingStroke = Instance.new("UIStroke")
flingStroke.Color = Color3.fromRGB(0, 225, 255)
flingStroke.Thickness = 1.2
flingStroke.Transparency = 0.35
flingStroke.Parent = flingFrame

local flingTop = Instance.new("Frame")
flingTop.Size = UDim2.new(1, 0, 0, 36)
flingTop.BackgroundColor3 = Color3.fromRGB(30, 33, 42)
flingTop.BorderSizePixel = 0
flingTop.Parent = flingFrame
Instance.new("UICorner", flingTop).CornerRadius = UDim.new(0, 10)

local flingTitle = Instance.new("TextLabel")
flingTitle.Size = UDim2.new(1, -80, 1, 0)
flingTitle.Position = UDim2.new(0, 12, 0, 0)
flingTitle.BackgroundTransparency = 1
flingTitle.Font = Enum.Font.GothamBold
flingTitle.Text = "Fling & Target Panel"
flingTitle.TextColor3 = Color3.fromRGB(235, 245, 255)
flingTitle.TextSize = 13
flingTitle.TextXAlignment = Enum.TextXAlignment.Left
flingTitle.Parent = flingTop

local refreshBtn = Instance.new("TextButton")
refreshBtn.Size = UDim2.new(0, 44, 0, 22)
refreshBtn.Position = UDim2.new(1, -78, 0.5, -11)
refreshBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 64)
refreshBtn.Font = Enum.Font.GothamBold
refreshBtn.Text = "LIST"
refreshBtn.TextColor3 = Color3.fromRGB(0, 255, 170)
refreshBtn.TextSize = 10
refreshBtn.Parent = flingTop
Instance.new("UICorner", refreshBtn).CornerRadius = UDim.new(0, 5)

local flingCloseBtn = Instance.new("TextButton")
flingCloseBtn.Size = UDim2.new(0, 26, 0, 22)
flingCloseBtn.Position = UDim2.new(1, -32, 0.5, -11)
flingCloseBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 64)
flingCloseBtn.Font = Enum.Font.GothamBold
flingCloseBtn.Text = "X"
flingCloseBtn.TextColor3 = Color3.fromRGB(0, 255, 255)
flingCloseBtn.TextSize = 12
flingCloseBtn.Parent = flingTop
Instance.new("UICorner", flingCloseBtn).CornerRadius = UDim.new(0, 5)

local flingTargetLbl = Instance.new("TextLabel")
flingTargetLbl.Size = UDim2.new(1, -20, 0, 24)
flingTargetLbl.Position = UDim2.new(0, 10, 0, 42)
flingTargetLbl.BackgroundColor3 = Color3.fromRGB(16, 18, 23)
flingTargetLbl.Font = Enum.Font.GothamMedium
flingTargetLbl.Text = "Target: None"
flingTargetLbl.TextColor3 = Color3.fromRGB(0, 255, 255)
flingTargetLbl.TextSize = 11
flingTargetLbl.Parent = flingFrame
Instance.new("UICorner", flingTargetLbl).CornerRadius = UDim.new(0, 6)

local playerScroll = Instance.new("ScrollingFrame")
playerScroll.Size = UDim2.new(1, -20, 1, -214)
playerScroll.Position = UDim2.new(0, 10, 0, 72)
playerScroll.BackgroundColor3 = Color3.fromRGB(16, 18, 23)
playerScroll.BorderSizePixel = 0
playerScroll.ScrollBarThickness = 5
playerScroll.ScrollBarImageColor3 = Color3.fromRGB(0, 225, 255)
playerScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
playerScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
playerScroll.Parent = flingFrame
Instance.new("UICorner", playerScroll).CornerRadius = UDim.new(0, 8)

local pLayout = Instance.new("UIListLayout")
pLayout.Padding = UDim.new(0, 4)
pLayout.Parent = playerScroll
local pPad = Instance.new("UIPadding")
pPad.PaddingTop = UDim.new(0, 6)
pPad.PaddingLeft = UDim.new(0, 6)
pPad.PaddingRight = UDim.new(0, 6)
pPad.PaddingBottom = UDim.new(0, 6)
pPad.Parent = playerScroll

local specBtn = Instance.new("TextButton")
specBtn.Size = UDim2.new(0.5, -14, 0, 28)
specBtn.Position = UDim2.new(0, 10, 1, -134)
specBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 64)
specBtn.Font = Enum.Font.GothamBold
specBtn.Text = "SPECTATE: OFF"
specBtn.TextColor3 = Color3.fromRGB(0, 255, 255)
specBtn.TextSize = 10
specBtn.Parent = flingFrame
Instance.new("UICorner", specBtn).CornerRadius = UDim.new(0, 6)

local gotoBtn = Instance.new("TextButton")
gotoBtn.Size = UDim2.new(0.5, -14, 0, 28)
gotoBtn.Position = UDim2.new(0.5, 4, 1, -134)
gotoBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 64)
gotoBtn.Font = Enum.Font.GothamBold
gotoBtn.Text = "GOTO TP"
gotoBtn.TextColor3 = Color3.fromRGB(0, 255, 170)
gotoBtn.TextSize = 10
gotoBtn.Parent = flingFrame
Instance.new("UICorner", gotoBtn).CornerRadius = UDim.new(0, 6)

local resetTargetBtn = Instance.new("TextButton")
resetTargetBtn.Size = UDim2.new(1, -20, 0, 28)
resetTargetBtn.Position = UDim2.new(0, 10, 1, -100)
resetTargetBtn.BackgroundColor3 = Color3.fromRGB(68, 36, 44)
resetTargetBtn.Font = Enum.Font.GothamBold
resetTargetBtn.Text = "RESET TARGET (HP / KILL)"
resetTargetBtn.TextColor3 = Color3.fromRGB(255, 190, 190)
resetTargetBtn.TextSize = 10
resetTargetBtn.Parent = flingFrame
Instance.new("UICorner", resetTargetBtn).CornerRadius = UDim.new(0, 6)

local flingStartBtn = Instance.new("TextButton")
flingStartBtn.Size = UDim2.new(0.5, -14, 0, 32)
flingStartBtn.Position = UDim2.new(0, 10, 1, -62)
flingStartBtn.BackgroundColor3 = Color3.fromRGB(0, 255, 170)
flingStartBtn.Font = Enum.Font.GothamBold
flingStartBtn.Text = "FLING"
flingStartBtn.TextColor3 = Color3.fromRGB(16, 18, 23)
flingStartBtn.TextSize = 12
flingStartBtn.Parent = flingFrame
Instance.new("UICorner", flingStartBtn).CornerRadius = UDim.new(0, 7)

local flingStopBtn = Instance.new("TextButton")
flingStopBtn.Size = UDim2.new(0.5, -14, 0, 32)
flingStopBtn.Position = UDim2.new(0.5, 4, 1, -62)
flingStopBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 64)
flingStopBtn.Font = Enum.Font.GothamBold
flingStopBtn.Text = "STOP"
flingStopBtn.TextColor3 = Color3.fromRGB(0, 255, 255)
flingStopBtn.TextSize = 12
flingStopBtn.Parent = flingFrame
Instance.new("UICorner", flingStopBtn).CornerRadius = UDim.new(0, 7)

local flingCredit = Instance.new("TextLabel")
flingCredit.Size = UDim2.new(1, -20, 0, 18)
flingCredit.Position = UDim2.new(0, 10, 1, -24)
flingCredit.BackgroundTransparency = 1
flingCredit.Font = Enum.Font.Gotham
flingCredit.Text = "made by lik"
flingCredit.TextColor3 = Color3.fromRGB(150, 175, 200)
flingCredit.TextSize = 11
flingCredit.Parent = flingFrame

local selectedPlayer = nil
local function rebuildPlayerList()
	for _, child in ipairs(playerScroll:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local row = Instance.new("TextButton")
			row.Size = UDim2.new(1, 0, 0, 28)
			row.BackgroundColor3 = (plr == selectedPlayer) and Color3.fromRGB(0, 225, 255) or Color3.fromRGB(30, 33, 42)
			row.Font = Enum.Font.GothamMedium
			row.Text = plr.DisplayName .. " (@" .. plr.Name .. ")"
			row.TextColor3 = (plr == selectedPlayer) and Color3.fromRGB(16, 18, 23) or Color3.fromRGB(235, 245, 255)
			row.TextSize = 11
			row.Parent = playerScroll
			Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)

			row.MouseButton1Click:Connect(function()
				selectedPlayer = plr
				flingTargetLbl.Text = "Target: " .. plr.Name
				rebuildPlayerList()
			end)
		end
	end
end

specBtn.MouseButton1Click:Connect(function()
	Fling.Spectating = not Fling.Spectating
	local cam = workspace.CurrentCamera
	if Fling.Spectating and selectedPlayer and selectedPlayer.Character then
		local tHum = selectedPlayer.Character:FindFirstChildOfClass("Humanoid")
		if cam and tHum then
			cam.CameraSubject = tHum
			specBtn.Text = "SPECTATE: ON"
			setStatus("Spectating: " .. selectedPlayer.Name)
		end
	else
		Fling.Spectating = false
		restoreCamera()
		specBtn.Text = "SPECTATE: OFF"
		setStatus("Spectate OFF")
	end
end)

gotoBtn.MouseButton1Click:Connect(function()
	if not selectedPlayer or not selectedPlayer.Character then
		setStatus("GOTO: Select a player first")
		return
	end
	local tHrp = selectedPlayer.Character:FindFirstChild("HumanoidRootPart")
	local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if tHrp and hrp then
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.CFrame = tHrp.CFrame * CFrame.new(0, 0, 3)
		setStatus("TP'd to " .. selectedPlayer.Name)
	end
end)

resetTargetBtn.MouseButton1Click:Connect(function()
	resetTargetPlayer(selectedPlayer)
end)

flingOpenBtn.MouseButton1Click:Connect(function()
	rebuildPlayerList()
	flingFrame.Visible = not flingFrame.Visible
end)
refreshBtn.MouseButton1Click:Connect(rebuildPlayerList)
flingCloseBtn.MouseButton1Click:Connect(function()
	flingFrame.Visible = false
end)
flingStartBtn.MouseButton1Click:Connect(function()
	startFling(selectedPlayer)
end)
flingStopBtn.MouseButton1Click:Connect(stopFling)

-- Minimized Draggable Square Box
local miniBox = Instance.new("TextButton")
miniBox.Name = "MiniBox"
miniBox.Size = UDim2.new(0, 54, 0, 54)
miniBox.Position = mainFrame.Position
miniBox.BackgroundColor3 = Color3.fromRGB(22, 24, 30)
miniBox.Font = Enum.Font.GothamBold
miniBox.Text = "LIK"
miniBox.TextColor3 = Color3.fromRGB(0, 255, 255)
miniBox.TextSize = 15
miniBox.Visible = false
miniBox.Active = true
miniBox.Parent = ba
Instance.new("UICorner", miniBox).CornerRadius = UDim.new(0, 12)

local miniStroke = Instance.new("UIStroke")
miniStroke.Color = Color3.fromRGB(0, 255, 170)
miniStroke.Thickness = 1.5
miniStroke.Parent = miniBox

-- Draggable Mobile Fly UP / DN Controls
flyControlsFrame = Instance.new("Frame")
flyControlsFrame.Name = "FlyControls"
flyControlsFrame.Size = UDim2.new(0, 58, 0, 108)
flyControlsFrame.Position = UDim2.new(0.86, 0, 0.56, 0)
flyControlsFrame.BackgroundColor3 = Color3.fromRGB(22, 24, 30)
flyControlsFrame.BorderSizePixel = 0
flyControlsFrame.Visible = false
flyControlsFrame.Active = true
flyControlsFrame.Parent = ba
Instance.new("UICorner", flyControlsFrame).CornerRadius = UDim.new(0, 10)
local flyStroke = Instance.new("UIStroke")
flyStroke.Color = Color3.fromRGB(0, 225, 255)
flyStroke.Thickness = 1.2
flyStroke.Parent = flyControlsFrame

local upBtn = Instance.new("TextButton")
upBtn.Size = UDim2.new(1, -10, 0, 42)
upBtn.Position = UDim2.new(0, 5, 0, 6)
upBtn.BackgroundColor3 = Color3.fromRGB(30, 33, 42)
upBtn.Font = Enum.Font.GothamBold
upBtn.Text = "UP"
upBtn.TextColor3 = Color3.fromRGB(0, 255, 170)
upBtn.TextSize = 13
upBtn.Parent = flyControlsFrame
Instance.new("UICorner", upBtn).CornerRadius = UDim.new(0, 8)

local dnBtn = Instance.new("TextButton")
dnBtn.Size = UDim2.new(1, -10, 0, 42)
dnBtn.Position = UDim2.new(0, 5, 0, 58)
dnBtn.BackgroundColor3 = Color3.fromRGB(30, 33, 42)
dnBtn.Font = Enum.Font.GothamBold
dnBtn.Text = "DN"
dnBtn.TextColor3 = Color3.fromRGB(0, 255, 255)
dnBtn.TextSize = 13
dnBtn.Parent = flyControlsFrame
Instance.new("UICorner", dnBtn).CornerRadius = UDim.new(0, 8)

upBtn.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		Fly.Vertical = 1
	end
end)
upBtn.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		if Fly.Vertical == 1 then Fly.Vertical = 0 end
	end
end)
dnBtn.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		Fly.Vertical = -1
	end
end)
dnBtn.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		if Fly.Vertical == -1 then Fly.Vertical = 0 end
	end
end)

local function makeDraggable(dragHandle, targetFrame, onClickCallback)
	targetFrame = targetFrame or dragHandle
	local dragging = false
	local moved = false
	local dragInput, dragStart, startPos

	dragHandle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			moved = false
			dragStart = input.Position
			startPos = targetFrame.Position

			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					if not moved and onClickCallback then
						onClickCallback()
					end
				end
			end)
		end
	end)

	dragHandle.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dragging and input == dragInput then
			local delta = input.Position - dragStart
			if delta.Magnitude > 5 then moved = true end
			targetFrame.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)
end

makeDraggable(topBar, mainFrame)
makeDraggable(mainFrame, mainFrame)
makeDraggable(flingTop, flingFrame)
makeDraggable(flingFrame, flingFrame)
makeDraggable(flyControlsFrame, flyControlsFrame)
makeDraggable(miniBox, miniBox, function()
	mainFrame.Position = miniBox.Position
	miniBox.Visible = false
	mainFrame.Visible = true
end)

minBtn.MouseButton1Click:Connect(function()
	miniBox.Position = mainFrame.Position
	mainFrame.Visible = false
	miniBox.Visible = true
end)

task.spawn(function()
	while ba.Parent do
		if os.clock() >= idleAlertUntil then
			local rem = math.max(0, RUN_TIME - (os.clock() - START_CLOCK))
			local h = math.floor(rem / 3600)
			local m = math.floor((rem % 3600) / 60)
			local s = math.floor(rem % 60)
			setStatus(string.format("Active • Anti-AFK ON • %02d:%02d:%02d", h, m, s))
		end
		task.wait(1)
	end
end)

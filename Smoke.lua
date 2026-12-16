local WindUI
for _, u in ipairs({
	"https://github.com/Footagesus/WindUI/releases/latest/download/main.lua",
	"https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"
}) do
	local ok, lib = pcall(function() return loadstring(game:HttpGet(u))() end)
	if ok and type(lib) == "table" then WindUI = lib break end
end
if not WindUI then return end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local NetworkClient = game:GetService("NetworkClient")
local CoreGui = game:GetService("CoreGui")
local LP = Players.LocalPlayer

if getgenv and getgenv().ProHubCleanup then pcall(getgenv().ProHubCleanup) end

local alive, conns = true, {}
local function bind(sig, fn)
	local c = sig:Connect(fn)
	table.insert(conns, c)
	return c
end

local function make(cls, props, par)
	local i = Instance.new(cls)
	for k, v in pairs(props) do i[k] = v end
	if par then i.Parent = par end
	return i
end

local function parseColor3(c, fb)
	if typeof(c) == "Color3" then return c end
	if type(c) == "table" then
		if typeof(c.Color) == "Color3" then return c.Color end
		if typeof(c.Value) == "Color3" then return c.Value end
		if typeof(c[1]) == "Color3" then return c[1] end
		local r = c.R or c.r
		local g = c.G or c.g
		local b = c.B or c.b
		if type(r) == "number" and type(g) == "number" and type(b) == "number" then
			return (r > 1 or g > 1 or b > 1) and Color3.fromRGB(r, g, b) or Color3.new(r, g, b)
		end
	end
	return fb
end

local function getHudParent()
	if type(gethui) == "function" then
		local ok, ui = pcall(gethui)
		if ok and typeof(ui) == "Instance" then return ui end
	end
	local ok = pcall(function() local p = Instance.new("Folder") p.Parent = CoreGui p:Destroy() end)
	return ok and CoreGui or LP:WaitForChild("PlayerGui")
end

local hudParent = getHudParent()
for _, r in ipairs({ hudParent, CoreGui, LP:FindFirstChild("PlayerGui") }) do
	if r then
		local o = r:FindFirstChild("ProHubEspOverlay")
		if o then o:Destroy() end
	end
end

local function getExecutorName()
	for _, fn in ipairs({ identifyexecutor, getexecutorname, get_executor_name }) do
		if type(fn) == "function" then
			local ok, n = pcall(fn)
			if ok and type(n) == "string" and n ~= "" then
				local t = n:match("^%s*(.-)%s*$")
				return t:lower():find("arceus", 1, true) and "Arceus X" or t
			end
		end
	end
	return "Unknown"
end

local execName = getExecutorName()

local st = {
	showComments = false, notifications = true,
	superStrength = false, powerFling = false, flingPower = 450,
	thirdPerson = false, fpsBoost = false, fixSensitivity = false,
	fullbright = false, noFog = false, customFov = false, fov = 70,
	magicCircle = false, magicCircleColor = Color3.fromRGB(255, 75, 110),
	hat = false, hatStyle = "China Hat", hatColor = Color3.fromRGB(255, 215, 95),
	aura = false, auraColor = Color3.fromRGB(130, 225, 255),
	jumpCircle = false, jumpCircleColor = Color3.fromRGB(130, 225, 255),
	playerTrail = false, trailColor = Color3.fromRGB(130, 210, 255),
	worldTint = false, worldTintColor = Color3.fromRGB(210, 195, 255),
	espBox = false, espStyle = "Corner", espColor = Color3.fromRGB(255, 255, 255),
	espOpacity = 100, espFill = false, espHealth = true, espNames = false, espDistance = false, espMaxDist = 500,
	espLines = false, lineColor = Color3.fromRGB(255, 255, 255), lineThickness = 1.5, lineOpacity = 85, lineMaxDist = 500,
	pingOpt = false, antiRagdoll = false, antiGrab = false, antiBurn = false, antiKick = false, antiBlackHole = false, antiKickAC = false,
	fly = false, flySpeed = 60, walkSpeed = 16, jumpPower = 50, infJump = false, noclip = false
}

local function getRoot(char)
	return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso"))
end

-- Zero-allocation Hooks
pcall(function()
	if type(hookfunction) == "function" and type(LP.Kick) == "function" then
		local oldKick
		oldKick = hookfunction(LP.Kick, function(self, ...)
			if self == LP and st.antiKickAC then return nil end
			return oldKick(self, ...)
		end)
	end
end)

pcall(function()
	if type(hookmetamethod) == "function" then
		local oldIdx
		oldIdx = hookmetamethod(game, "__index", function(self, k)
			if not checkcaller() and typeof(self) == "Instance" and self:IsA("Humanoid") then
				local ch = LP.Character
				if ch and self:IsDescendantOf(ch) then
					if k == "WalkSpeed" and st.walkSpeed ~= 16 then return 16 end
					if k == "JumpPower" and st.jumpPower ~= 50 then return 50 end
				end
			end
			return oldIdx(self, k)
		end)
	end
end)

pcall(function()
	if type(hookmetamethod) == "function" and type(getnamecallmethod) == "function" then
		local badWords = { "anticheat", "antiexploit", "teleportdetect", "checker", "validationerror", "breach", "speedhack", "flyhack", "ban", "exploit" }
		local oldNc
		oldNc = hookmetamethod(game, "__namecall", function(self, ...)
			if not checkcaller() and st.antiKickAC then
				local m = getnamecallmethod()
				if m == "Kick" and self == LP then return nil end
				if (m == "FireServer" or m == "InvokeServer") and typeof(self) == "Instance" then
					local rn = self.Name:lower()
					if rn:find("kick", 1, true) then return nil end
					for i = 1, 10 do
						if rn:find(badWords[i], 1, true) then return nil end
					end
					local a1 = select(1, ...)
					if type(a1) == "string" then
						local al = a1:lower()
						for i = 1, 10 do
							if al:find(badWords[i], 1, true) then return nil end
						end
					end
				end
			end
			return oldNc(self, ...)
		end)
	end
end)

pcall(function()
	WindUI:AddTheme({
		Name = "ProHubDark", Accent = "#FFFFFF", Dialog = "#0A0A0D", Outline = "#22222A",
		Text = "#F2F2F7", Placeholder = "#8A8A98", Background = "#07070A", Button = "#131318", Icon = "#FFFFFF"
	})
end)

local Window = WindUI:CreateWindow({
	Title = "ProHub", Icon = "zap", Author = "Fling Things and Peoples", Folder = "ProHub",
	Size = UDim2.fromOffset(560, 400), MinSize = Vector2.new(440, 300),
	Transparent = true, Theme = "ProHubDark", SideBarWidth = 160, HasOutline = true
})

pcall(function()
	Window:EditOpenButton({
		Title = "ProHub", Icon = "zap", CornerRadius = UDim.new(1, 0), StrokeThickness = 1.5,
		Color = ColorSequence.new(Color3.fromRGB(8, 8, 10), Color3.fromRGB(18, 18, 22)),
		OnlyMobile = false, Enabled = true, Draggable = true
	})
end)

local function notify(msg, dur)
	if st.notifications then
		pcall(function() WindUI:Notify({ Title = "ProHub", Content = msg, Duration = dur or 2 }) end)
	end
end

local MainTab = Window:Tab({ Title = "Main", Icon = "house" })
local CombatTab = Window:Tab({ Title = "Combat", Icon = "swords" })
local VisualsTab = Window:Tab({ Title = "Visuals", Icon = "eye" })
local MiscTab = Window:Tab({ Title = "Misc", Icon = "layers" })
local PlayerTab = Window:Tab({ Title = "Player", Icon = "user" })
local SettingsTab = Window:Tab({ Title = "Settings", Icon = "settings" })

-- Zero-Gap Comments & Config Registry (Safe Layout Restore)
local regItems, cfgControls = {}, {}

local function findCardByTitle(titleStr)
	local roots = { CoreGui, LP:FindFirstChild("PlayerGui") }
	if type(gethui) == "function" then
		local ok, h = pcall(gethui)
		if ok and typeof(h) == "Instance" then table.insert(roots, 1, h) end
	end
	for _, root in ipairs(roots) do
		if root then
			for _, obj in ipairs(root:GetDescendants()) do
				if obj:IsA("TextLabel") and obj.Text == titleStr then
					local cur = obj.Parent
					while cur and cur.Parent do
						if cur.Parent:IsA("ScrollingFrame") then return cur, obj end
						cur = cur.Parent
					end
				end
			end
		end
	end
	return nil, nil
end

local function updateCardComments(item)
	local el = item.elem
	pcall(function() if el.SetTitle then el:SetTitle(item.title) end end)
	if not item.desc then return end
	if st.showComments then
		pcall(function() if el.SetDesc then el:SetDesc(item.desc) end end)
	end
	local card, titleLbl = item.card, item.titleLbl
	if not card or not card.Parent then
		card, titleLbl = findCardByTitle(item.title)
		item.card, item.titleLbl = card, titleLbl
	end
	if not card then return end

	local usc = card:FindFirstChildOfClass("UISizeConstraint")
	if item.origMinY == nil then
		item.origMinY = usc and usc.MinSize.Y or 0
		item.origAuto = card.AutomaticSize
		item.origSize = card.Size
	end

	local uiDesc = type(el) == "table" and type(el.UIElements) == "table" and el.UIElements.Desc or nil
	if typeof(uiDesc) == "Instance" and uiDesc:IsA("TextLabel") then
		uiDesc.Visible = st.showComments
	else
		for _, d in ipairs(card:GetDescendants()) do
			if d:IsA("TextLabel") and d ~= titleLbl and not d:FindFirstAncestorWhichIsA("GuiButton") then
				if d.Text == "" or d.Text == item.desc then d.Visible = st.showComments end
			end
		end
	end

	if st.showComments then
		if usc then usc.MinSize = Vector2.new(usc.MinSize.X, item.origMinY) end
		card.AutomaticSize = item.origAuto
		card.Size = item.origSize
	else
		if usc then usc.MinSize = Vector2.new(usc.MinSize.X, 0) end
		card.AutomaticSize = Enum.AutomaticSize.Y
	end
end

local function reg(elem, title, desc)
	table.insert(regItems, { elem = elem, title = title, desc = desc })
end

local function refreshUI()
	for _, item in ipairs(regItems) do updateCardComments(item) end
end

local function numVal(v, fb)
	if type(v) == "number" then return v end
	if type(v) == "table" then return tonumber(v.Value or v.Default or v.Current) or fb end
	return fb
end

local function addToggle(tab, key, title, desc, def, fn, noCfg)
	local el = tab:Toggle({
		Title = title, Value = def,
		Callback = function(v)
			local b = v and true or false
			if key then st[key] = b end
			if fn then fn(b) end
		end
	})
	reg(el, title, desc)
	if key and not noCfg then
		cfgControls[key] = {
			kind = "bool",
			get = function() return st[key] end,
			set = function(v)
				st[key] = v
				pcall(function() el:Set(v) end)
				if fn then fn(v) end
			end
		}
	end
	return el
end

local function addSlider(tab, key, title, desc, minV, maxV, defV, step, fn)
	local el = tab:Slider({
		Title = title, Step = step, Value = { Min = minV, Max = maxV, Default = defV },
		Callback = function(v)
			local n = numVal(v, defV)
			st[key] = n
			if fn then fn(n) end
		end
	})
	reg(el, title, desc)
	cfgControls[key] = {
		kind = "num",
		get = function() return st[key] end,
		set = function(v)
			st[key] = v
			pcall(function() el:Set(v) end)
			if fn then fn(v) end
		end
	}
	return el
end

local function addColor(tab, key, title, desc, defCol)
	local el = tab:Colorpicker({
		Title = title, Default = defCol, Value = defCol,
		Callback = function(c)
			st[key] = parseColor3(c, st[key])
		end
	})
	reg(el, title, desc)
	cfgControls[key] = {
		kind = "col",
		get = function() return { r = st[key].R, g = st[key].G, b = st[key].B } end,
		set = function(t)
			local c = Color3.new(t.r, t.g, t.b)
			st[key] = c
			pcall(function()
				if el.Set then el:Set(c) elseif el.SetValue then el:SetValue(c) end
			end)
		end
	}
	return el
end

local function addDropdown(tab, key, title, desc, vals, defV, fn)
	local el = tab:Dropdown({
		Title = title, Values = vals, Value = defV,
		Callback = function(v)
			local picked = type(v) == "table" and (v.Value or v[1]) or v
			if type(picked) == "string" and picked ~= "" then
				if key then st[key] = picked end
				if fn then fn(picked) end
			end
		end
	})
	pcall(function() if el.Set then el:Set(defV) end end)
	reg(el, title, desc)
	if key then
		cfgControls[key] = {
			kind = "str",
			get = function() return st[key] end,
			set = function(v)
				st[key] = v
				pcall(function() el:Set(v) end)
				if fn then fn(v) end
			end
		}
	end
	return el
end

local function addButton(tab, title, desc, fn)
	local el = tab:Button({ Title = title, Callback = fn })
	reg(el, title, desc)
	return el
end

-- ==========================================
-- MAIN TAB
-- ==========================================
local ExecutorInfo = MainTab:Paragraph({ Title = "Executor Info", Desc = "Executor: " .. execName })
local PlayerInfo = MainTab:Paragraph({ Title = "Player Info", Desc = string.format("Account Age: %d days", LP.AccountAge) })
local lastOnline = tostring(#Players:GetPlayers())
local PlaceInfo = MainTab:Paragraph({ Title = "Place Info", Desc = "Online: " .. lastOnline })
local ServerInfo = MainTab:Paragraph({ Title = "Server Info", Desc = string.format("Online: %d/%d", #Players:GetPlayers(), Players.MaxPlayers) })
local PingInfo = MainTab:Paragraph({ Title = "Ping Info", Desc = "Ping: 0 ms" })
local FpsInfo = MainTab:Paragraph({ Title = "Fps Info", Desc = "FPS: 60" })

-- ==========================================
-- COMBAT ENGINE & TAB
-- (FLING ALL, BURN ALL NO-TP, ROCKETS ALL NO-TP, SUPER STRENGTH, POWER FLING)
-- ==========================================
local flingAllBusy = false

local function getOtherAlivePlayers()
	local list = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LP and plr.Character then
			local h = plr.Character:FindFirstChildOfClass("Humanoid")
			local r = getRoot(plr.Character)
			if h and h.Health > 0 and r and r.Position.Y > -250 then
				table.insert(list, plr)
			end
		end
	end
	return list
end

local function runFlingAllOnce()
	if flingAllBusy then
		notify("Fling All is already running")
		return
	end
	local myChar = LP.Character
	local myRoot = getRoot(myChar)
	local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
	if not myRoot or not myHum or myHum.Health <= 0 then return end

	local queue = getOtherAlivePlayers()
	if #queue == 0 then
		notify("No players to fling")
		return
	end

	flingAllBusy = true
	task.spawn(function()
		local grabEv = ReplicatedStorage:FindFirstChild("GrabEvents")
		local setOwner = grabEv and grabEv:FindFirstChild("SetNetworkOwner")
		local createLine = grabEv and grabEv:FindFirstChild("CreateGrabLine")
		local destroyLine = grabEv and grabEv:FindFirstChild("DestroyGrabLine")

		local savedCF = myRoot.CFrame
		local oldFH = workspace.FallenPartsDestroyHeight
		if oldFH ~= oldFH then oldFH = -500 end
		pcall(function()
			workspace.FallenPartsDestroyHeight = 0/0
			myHum:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
		end)

		local flungCount = 0
		for idx, plr in ipairs(queue) do
			if not alive then break end
			myChar = LP.Character
			myRoot = getRoot(myChar)
			myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
			if not myRoot or not myHum or myHum.Health <= 0 then break end

			local tChar = plr and plr.Character
			local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
			local tHrp = getRoot(tChar)
			if tChar and tHum and tHum.Health > 0 and tHrp and tHrp.Position.Y > -250 then
				local startPos = tHrp.Position
				local angle = idx * 1.15
				local launchVec = Vector3.new(math.cos(angle) * 340, 620, math.sin(angle) * 340)

				myRoot.AssemblyLinearVelocity, myRoot.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
				myRoot.CFrame = tHrp.CFrame * CFrame.new(0, 0, 2.2)
				task.wait(0.03)

				if setOwner and setOwner:IsA("RemoteEvent") then
					pcall(function() setOwner:FireServer(tHrp, tHrp.CFrame) end)
					for _, pt in ipairs(tChar:GetChildren()) do
						if pt:IsA("BasePart") then pcall(function() setOwner:FireServer(pt, pt.CFrame) end) end
					end
				end
				if createLine and createLine:IsA("RemoteEvent") then
					pcall(function() createLine:FireServer(tHrp, Vector3.zero) end)
				end

				local t0 = os.clock()
				while (os.clock() - t0) < 0.1 do
					if type(isnetworkowner) == "function" and isnetworkowner(tHrp) then break end
					task.wait(0.02)
				end

				local bv = make("BodyVelocity", {
					MaxForce = Vector3.new(1e9, 1e9, 1e9),
					Velocity = launchVec,
					P = 1e6
				}, tHrp)

				local stepStart = os.clock()
				local stepIdx = 0
				local targetFlung = false
				while (os.clock() - stepStart) < 0.65 and alive do
					if not tHrp or not tHrp.Parent or not tHum or tHum.Health <= 0 then
						targetFlung = true
						break
					end
					if (tHrp.Position - startPos).Magnitude > 55 or tHrp.AssemblyLinearVelocity.Magnitude > 130 or tHrp.Position.Y < -200 then
						targetFlung = true
						break
					end

					stepIdx += 1
					pcall(function()
						tHum.PlatformStand = true
						tHrp.AssemblyLinearVelocity = launchVec
						tHrp.AssemblyAngularVelocity = Vector3.new(65, 85, 65)
					end)

					local tPart = tChar:FindFirstChild("UpperTorso") or tChar:FindFirstChild("Torso") or tHrp
					local off = Vector3.new(math.sin(stepIdx * 1.8) * 1.6, 0, math.cos(stepIdx * 1.8) * 1.6)
					myRoot.CFrame = CFrame.new(tPart.Position + off) * CFrame.Angles(math.rad(stepIdx * 75), math.rad(stepIdx * 110), 0)
					myRoot.Velocity = Vector3.new(9e7, 9e7, 9e7)
					myRoot.AssemblyLinearVelocity = Vector3.new(9e7, 9e7, 9e7)
					myRoot.RotVelocity = Vector3.new(9e7, 9e7, 9e7)
					myRoot.AssemblyAngularVelocity = Vector3.new(9e7, 9e7, 9e7)

					RunService.RenderStepped:Wait()
					if myRoot and myRoot.Parent then
						myRoot.CFrame = savedCF
						myRoot.Velocity, myRoot.AssemblyLinearVelocity = Vector3.zero, Vector3.zero
						myRoot.RotVelocity, myRoot.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
					end
					RunService.Heartbeat:Wait()
				end

				if bv and bv.Parent then bv:Destroy() end
				if destroyLine and destroyLine:IsA("RemoteEvent") and tHrp and tHrp.Parent then
					pcall(function() destroyLine:FireServer(tHrp) end)
				end
				if targetFlung then flungCount += 1 end
			end
		end

		pcall(function()
			if myHum and myHum.Parent then
				myHum:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
				myHum.PlatformStand = false
				myHum:ChangeState(Enum.HumanoidStateType.GettingUp)
			end
			workspace.FallenPartsDestroyHeight = oldFH
		end)

		if myChar and myRoot and myRoot.Parent then
			for _ = 1, 10 do
				if not myRoot or not myRoot.Parent then break end
				myRoot.CFrame = savedCF
				for _, pt in ipairs(myChar:GetDescendants()) do
					if pt:IsA("BasePart") then
						pt.Velocity, pt.AssemblyLinearVelocity = Vector3.zero, Vector3.zero
						pt.RotVelocity, pt.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
					end
				end
				RunService.Heartbeat:Wait()
			end
		end

		flingAllBusy = false
		notify(string.format("Fling All stopped (%d/%d flung)", flungCount, #queue))
	end)
end

-- Burn All WITHOUT Teleporting to Players
local burnAllBusy = false
local function runBurnAllNoTP()
	if burnAllBusy then return end
	local targets = getOtherAlivePlayers()
	if #targets == 0 then
		notify("No players to burn")
		return
	end

	burnAllBusy = true
	task.spawn(function()
		local grabEv = ReplicatedStorage:FindFirstChild("GrabEvents")
		local setOwner = grabEv and grabEv:FindFirstChild("SetNetworkOwner")
		local createLine = grabEv and grabEv:FindFirstChild("CreateGrabLine")
		local destroyLine = grabEv and grabEv:FindFirstChild("DestroyGrabLine")

		-- Collect fire/heat parts on the map without moving LP
		local fireParts = {}
		local looseFireParts = {}
		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("BasePart") and (not LP.Character or not obj:IsDescendantOf(LP.Character)) then
				local nl = obj.Name:lower()
				if nl:find("fire", 1, true) or nl:find("burn", 1, true) or nl:find("lava", 1, true) or nl:find("grill", 1, true) or nl:find("oven", 1, true) or nl:find("torch", 1, true) or obj:FindFirstChildOfClass("Fire") then
					table.insert(fireParts, obj)
					if not obj.Anchored then table.insert(looseFireParts, obj) end
				end
			end
		end

		-- Spawn a Campfire toy if none exist
		if #fireParts == 0 then
			local menuToys = ReplicatedStorage:FindFirstChild("MenuToys")
			local spawnFn = menuToys and menuToys:FindFirstChild("SpawnToyRemoteFunction")
			local myRoot = getRoot(LP.Character)
			if spawnFn and spawnFn:IsA("RemoteFunction") and myRoot then
				pcall(function() spawnFn:InvokeServer("Campfire", myRoot.CFrame * CFrame.new(0, 3, -8), Vector3.zero) end)
				task.wait(0.15)
				for _, obj in ipairs(workspace:GetDescendants()) do
					if obj:IsA("BasePart") and (obj.Name:lower():find("fire", 1, true) or obj:FindFirstChildOfClass("Fire")) then
						table.insert(fireParts, obj)
						if not obj.Anchored then table.insert(looseFireParts, obj) end
					end
				end
			end
		end

		local ignited = 0
		local activeEffects = {}

		for _, plr in ipairs(targets) do
			local char = plr.Character
			local hrp = getRoot(char)
			local torso = char and (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or hrp)
			if hrp and torso then
				ignited += 1
				-- 1. Remote touch trigger with map fire parts (no LP teleport)
				if type(firetouchinterest) == "function" then
					for i = 1, math.min(#fireParts, 6) do
						local fp = fireParts[i]
						if fp and fp.Parent then
							pcall(function()
								firetouchinterest(torso, fp, 0)
								firetouchinterest(torso, fp, 1)
								firetouchinterest(hrp, fp, 0)
								firetouchinterest(hrp, fp, 1)
							end)
						end
					end
				end

				-- 2. Move unanchored fire object directly onto the target player (not LP)
				local looseFire = looseFireParts[((ignited - 1) % math.max(#looseFireParts, 1)) + 1]
				if looseFire and looseFire.Parent then
					if setOwner and setOwner:IsA("RemoteEvent") then pcall(function() setOwner:FireServer(looseFire, looseFire.CFrame) end) end
					if createLine and createLine:IsA("RemoteEvent") then pcall(function() createLine:FireServer(looseFire, Vector3.zero) end) end
					pcall(function()
						looseFire.CanCollide = false
						looseFire.AssemblyLinearVelocity = Vector3.zero
						looseFire.CFrame = torso.CFrame
					end)
					if destroyLine and destroyLine:IsA("RemoteEvent") then pcall(function() destroyLine:FireServer(looseFire) end) end
				end

				-- 3. Attach full-body fire & smoke to target
				for _, pt in ipairs(char:GetChildren()) do
					if pt:IsA("BasePart") and pt.Name ~= "HumanoidRootPart" then
						local f = make("Fire", { Name = "ProHub_BurnFire", Heat = 14, Size = 6, Color = Color3.fromRGB(255, 115, 20), SecondaryColor = Color3.fromRGB(255, 45, 10) }, pt)
						table.insert(activeEffects, f)
					end
				end
				local pl = make("PointLight", { Name = "ProHub_BurnLight", Color = Color3.fromRGB(255, 120, 25), Brightness = 3, Range = 12 }, torso)
				table.insert(activeEffects, pl)
			end
		end

		notify(string.format("Ignited %d player(s)", ignited))
		task.wait(6)
		for _, ef in ipairs(activeEffects) do
			if ef and ef.Parent then ef:Destroy() end
		end
		burnAllBusy = false
	end)
end

-- Rockets All WITHOUT Teleporting to Players
local rocketsAllBusy = false

local function spawnSingleHomingRocket(startPos)
	local body = make("Part", {
		Name = "ProHub_HomingRocket", Size = Vector3.new(0.45, 0.45, 2.2), Color = Color3.fromRGB(225, 45, 45),
		Material = Enum.Material.SmoothPlastic, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CFrame = CFrame.new(startPos)
	}, workspace)
	make("SpecialMesh", { MeshType = Enum.MeshType.Cylinder }, body)
	local nose = make("Part", {
		Size = Vector3.new(0.5, 0.5, 0.65), Color = Color3.new(1, 1, 1), Material = Enum.Material.Neon,
		Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false
	}, body)
	make("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, nose)
	local flame = make("Part", {
		Size = Vector3.new(0.36, 0.36, 0.85), Color = Color3.fromRGB(255, 165, 30), Material = Enum.Material.Neon,
		Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false
	}, body)
	make("Smoke", { Color = Color3.fromRGB(215, 215, 220), Opacity = 0.4, Size = 0.7, RiseVelocity = 2 }, flame)
	return body, nose, flame
end

local function runRocketsAllNoTP()
	if rocketsAllBusy then return end
	local targets = getOtherAlivePlayers()
	if #targets == 0 then
		notify("No players to launch rockets at")
		return
	end

	rocketsAllBusy = true
	task.spawn(function()
		local grabEv = ReplicatedStorage:FindFirstChild("GrabEvents")
		local setOwner = grabEv and grabEv:FindFirstChild("SetNetworkOwner")
		local createLine = grabEv and grabEv:FindFirstChild("CreateGrabLine")
		local destroyLine = grabEv and grabEv:FindFirstChild("DestroyGrabLine")

		-- Gather any existing Firework/Rocket toys without moving LP
		local realToys = {}
		for _, obj in ipairs(workspace:GetDescendants()) do
			if (obj:IsA("Model") or obj:IsA("BasePart")) and (not LP.Character or not obj:IsDescendantOf(LP.Character)) then
				local nl = obj.Name:lower()
				if nl:find("firework", 1, true) or nl:find("missile", 1, true) or nl:find("rocket", 1, true) or nl:find("bomb", 1, true) then
					local pt = obj:IsA("BasePart") and obj or (obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true))
					if pt and not pt.Anchored then
						table.insert(realToys, { root = pt, model = obj:IsA("Model") and obj or nil })
					end
				end
			end
		end

		local swarm = {}
		for idx, plr in ipairs(targets) do
			local hrp = getRoot(plr.Character)
			if hrp then
				local ang = (idx / math.max(#targets, 1)) * math.pi * 2
				local startPos = hrp.Position + Vector3.new(math.cos(ang) * 48, 38 + (idx % 3) * 5, math.sin(ang) * 48)
				local b, n, f = spawnSingleHomingRocket(startPos)
				local toy = realToys[idx]
				if toy and toy.root and toy.root.Parent then
					if setOwner and setOwner:IsA("RemoteEvent") then pcall(function() setOwner:FireServer(toy.root, toy.root.CFrame) end) end
					if createLine and createLine:IsA("RemoteEvent") then pcall(function() createLine:FireServer(toy.root, Vector3.zero) end) end
				end
				table.insert(swarm, {
					plr = plr, hrp = hrp, startPos = startPos,
					body = b, nose = n, flame = f, toy = toy
				})
			end
		end

		notify(string.format("Launching %d rocket(s)...", #swarm))

		-- Homing flight loop (LP never moves)
		local totalSteps = 28
		for step = 1, totalSteps do
			if not alive then break end
			local alpha = step / totalSteps
			for _, item in ipairs(swarm) do
				local hrp = item.hrp
				local goal = (hrp and hrp.Parent) and (hrp.Position + Vector3.new(0, 0.5, 0)) or item.startPos
				local arc = math.sin(alpha * math.pi) * 6
				local pos = item.startPos:Lerp(goal, alpha) + Vector3.new(0, arc, 0)
				local cf = CFrame.lookAt(pos, goal + Vector3.new(0, -0.05, 0))
				item.body.CFrame = cf
				item.nose.CFrame = cf * CFrame.new(0, 0, -1.1)
				item.flame.CFrame = cf * CFrame.new(0, 0, 1.35)

				if item.toy and item.toy.root and item.toy.root.Parent then
					item.toy.root.AssemblyLinearVelocity = Vector3.zero
					item.toy.root.CFrame = cf * CFrame.Angles(math.rad(-90), 0, 0)
				end
			end
			RunService.Heartbeat:Wait()
		end

		-- Detonate all rockets simultaneously on every player (without TPing LP)
		for idx, item in ipairs(swarm) do
			if item.body and item.body.Parent then item.body:Destroy() end
			local hrp = item.hrp
			local char = item.plr and item.plr.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hrp and hrp.Parent then
				make("Explosion", {
					Position = hrp.Position, BlastRadius = 10, BlastPressure = 0, DestroyJointRadiusPercent = 0
				}, workspace)

				if item.toy and item.toy.root and item.toy.root.Parent then
					if type(firetouchinterest) == "function" then
						pcall(function()
							firetouchinterest(item.toy.root, hrp, 0)
							firetouchinterest(item.toy.root, hrp, 1)
						end)
					end
					local host = item.toy.model or item.toy.root
					for _, d in ipairs(host:GetDescendants()) do
						if d:IsA("ClickDetector") and type(fireclickdetector) == "function" then pcall(fireclickdetector, d)
						elseif d:IsA("RemoteEvent") then pcall(function() d:FireServer() end) end
					end
					if destroyLine and destroyLine:IsA("RemoteEvent") then pcall(function() destroyLine:FireServer(item.toy.root) end) end
				end

				-- Claim ownership directly from current position and launch target from explosion
				if setOwner and setOwner:IsA("RemoteEvent") then pcall(function() setOwner:FireServer(hrp, hrp.CFrame) end) end
				if createLine and createLine:IsA("RemoteEvent") then pcall(function() createLine:FireServer(hrp, Vector3.zero) end) end

				local ang = idx * 1.4
				local blastVel = Vector3.new(math.cos(ang) * 195, 265, math.sin(ang) * 195)
				pcall(function()
					if hum then hum.PlatformStand = true end
					local bv = make("BodyVelocity", { MaxForce = Vector3.new(1e9, 1e9, 1e9), Velocity = blastVel, P = 1e6 }, hrp)
					hrp.AssemblyLinearVelocity = blastVel
					hrp.AssemblyAngularVelocity = Vector3.new(35, 45, 35)
					task.delay(0.18, function() if bv and bv.Parent then bv:Destroy() end end)
				end)
				if destroyLine and destroyLine:IsA("RemoteEvent") then
					task.delay(0.15, function() if hrp and hrp.Parent then pcall(function() destroyLine:FireServer(hrp) end) end end)
				end
			end
		end

		rocketsAllBusy = false
	end)
end

local grabbedPart, grabbedModel = nil, nil

local function launchTargetWithPowerFling(target, mdl)
	if not st.powerFling or not target or not target.Parent then return end
	local cam = workspace.CurrentCamera
	local dir = cam and (cam.CFrame.LookVector + Vector3.new(0, 0.22, 0)).Unit or Vector3.new(0, 0.3, -1)
	local launchVel = dir * st.flingPower

	task.spawn(function()
		local parts = {}
		if mdl and mdl.Parent then
			local hum = mdl:FindFirstChildOfClass("Humanoid")
			if hum then pcall(function() hum.PlatformStand = true end) end
			for _, pt in ipairs(mdl:GetDescendants()) do
				if pt:IsA("BasePart") and not pt.Anchored then table.insert(parts, pt) end
			end
		end
		if #parts == 0 and not target.Anchored then table.insert(parts, target) end

		for _, pt in ipairs(parts) do
			pcall(function() pt.AssemblyLinearVelocity, pt.Velocity = launchVel, launchVel end)
		end

		local bv = nil
		if not target.Anchored then
			bv = make("BodyVelocity", { MaxForce = Vector3.new(1e8, 1e8, 1e8), Velocity = launchVel, P = 1e5 }, target)
		end
		task.wait(0.18)
		if bv and bv.Parent then bv:Destroy() end
	end)
end

local function resolveGrabbedTarget(gpFolder)
	local myChar = LP.Character
	for _, d in ipairs(gpFolder:GetDescendants()) do
		if d:IsA("WeldConstraint") or d:IsA("Weld") then
			for _, pt in ipairs({ d.Part0, d.Part1 }) do
				if pt and pt:IsA("BasePart") and not pt:IsDescendantOf(gpFolder) and (not myChar or not pt:IsDescendantOf(myChar)) then
					local mdl = pt:FindFirstAncestorOfClass("Model")
					if mdl == workspace then mdl = nil end
					return pt, mdl
				end
			end
		end
	end
	return nil, nil
end

bind(workspace.ChildAdded, function(child)
	if not alive or child.Name ~= "GrabParts" then return end
	task.spawn(function()
		for _ = 1, 10 do
			if not child or not child.Parent then break end
			local pt, mdl = resolveGrabbedTarget(child)
			if pt then
				grabbedPart, grabbedModel = pt, mdl
				break
			end
			task.wait(0.02)
		end
		if (st.powerFling or st.superStrength) and child and child.Parent then
			for _, d in ipairs(child:GetDescendants()) do
				if d:IsA("AlignPosition") then d.MaxForce, d.Responsiveness = 1e9, 200
				elseif d:IsA("BodyPosition") then d.MaxForce, d.P = Vector3.new(1e9, 1e9, 1e9), 1e5 end
			end
		end
	end)
end)

bind(workspace.ChildRemoved, function(child)
	if not alive or child.Name ~= "GrabParts" then return end
	local target, mdl = grabbedPart, grabbedModel
	grabbedPart, grabbedModel = nil, nil
	launchTargetWithPowerFling(target, mdl)
end)

addButton(CombatTab, "Fling All", "Flings every other player on the server and stops once everyone is flung", runFlingAllOnce)
addButton(CombatTab, "Burn All", "Ignites every other player on the server without teleporting to them", runBurnAllNoTP)
addButton(CombatTab, "Rockets All", "Launches homing explosive rockets at every player without teleporting", runRocketsAllNoTP)
addToggle(CombatTab, "superStrength", "Super Strength", "Maximizes grab hold force so heavy objects and players never slip", false)
addToggle(CombatTab, "powerFling", "Power Fling", "Launches grabbed players and objects across the map when released", false)
addSlider(CombatTab, "flingPower", "Fling Power", "Adjusts the throw launch velocity for Power Fling", 100, 1000, 450, 25)

-- ==========================================
-- VISUALS ENGINE
-- ==========================================
local fpsCache = {
	active = false, origQuality = nil, origShadows = Lighting.GlobalShadows, origSoftness = Lighting.ShadowSoftness,
	water = nil, effects = setmetatable({}, { __mode = "k" }), shadows = setmetatable({}, { __mode = "k" }), post = setmetatable({}, { __mode = "k" })
}

local function boostInstanceNoTexture(obj)
	if not st.fpsBoost or not obj or obj.Name:find("ProHub", 1, true) or obj:FindFirstAncestor("ProHubHalo") then return end
	if obj:IsA("BasePart") then
		if fpsCache.shadows[obj] == nil then fpsCache.shadows[obj] = obj.CastShadow end
		obj.CastShadow = false
	elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
		if fpsCache.effects[obj] == nil then fpsCache.effects[obj] = obj.Enabled end
		obj.Enabled = false
	end
end

bind(workspace.DescendantAdded, function(obj)
	if alive and st.fpsBoost then boostInstanceNoTexture(obj) end
end)

local function setFpsBoost(on)
	st.fpsBoost = on
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if on then
		if not fpsCache.active then
			fpsCache.active = true
			fpsCache.origShadows = Lighting.GlobalShadows
			fpsCache.origSoftness = Lighting.ShadowSoftness
			pcall(function() fpsCache.origQuality = settings().Rendering.QualityLevel end)
			if terrain then
				fpsCache.water = { ws = terrain.WaterWaveSize, wsp = terrain.WaterWaveSpeed, wr = terrain.WaterReflectance, wt = terrain.WaterTransparency }
			end
		end
		Lighting.GlobalShadows, Lighting.ShadowSoftness = false, 0
		pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
		if terrain then
			terrain.WaterWaveSize, terrain.WaterWaveSpeed, terrain.WaterReflectance, terrain.WaterTransparency = 0, 0, 0, 0
			if type(sethiddenproperty) == "function" then pcall(sethiddenproperty, terrain, "Decoration", false) end
		end
		for _, pe in ipairs(Lighting:GetChildren()) do
			if pe:IsA("PostEffect") and not pe.Name:find("ProHub", 1, true) then
				if fpsCache.post[pe] == nil then fpsCache.post[pe] = pe.Enabled end
				pe.Enabled = false
			end
		end
		task.spawn(function()
			local all = workspace:GetDescendants()
			for i = 1, #all do
				if not st.fpsBoost then break end
				boostInstanceNoTexture(all[i])
				if i % 800 == 0 then task.wait() end
			end
		end)
	elseif fpsCache.active then
		fpsCache.active = false
		if not st.fullbright then
			Lighting.GlobalShadows, Lighting.ShadowSoftness = fpsCache.origShadows, fpsCache.origSoftness
		end
		if fpsCache.origQuality then pcall(function() settings().Rendering.QualityLevel = fpsCache.origQuality end) end
		if terrain and fpsCache.water then
			terrain.WaterWaveSize, terrain.WaterWaveSpeed, terrain.WaterReflectance, terrain.WaterTransparency = fpsCache.water.ws, fpsCache.water.wsp, fpsCache.water.wr, fpsCache.water.wt
			if type(sethiddenproperty) == "function" then pcall(sethiddenproperty, terrain, "Decoration", true) end
		end
		for pe, was in pairs(fpsCache.post) do if pe and pe.Parent then pe.Enabled = was end end
		for ef, was in pairs(fpsCache.effects) do if ef and ef.Parent then ef.Enabled = was end end
		for pt, was in pairs(fpsCache.shadows) do if pt and pt.Parent then pt.CastShadow = was end end
		table.clear(fpsCache.post)
		table.clear(fpsCache.effects)
		table.clear(fpsCache.shadows)
	end
end

local origMouseDeltaSens = UIS.MouseDeltaSensitivity
local sensPatched = false

local function setFixSensitivity(on)
	st.fixSensitivity = on
	if on then
		origMouseDeltaSens = UIS.MouseDeltaSensitivity
		UIS.MouseDeltaSensitivity = 1
		if not sensPatched and type(getgc) == "function" then
			sensPatched = true
			pcall(function()
				for _, obj in ipairs(getgc(true)) do
					if type(obj) == "table" then
						if type(rawget(obj, "GamepadLinearToCurve")) == "function" then
							obj.GamepadLinearToCurve = function(p) return p end
						end
						if type(rawget(obj, "cameraSmoothing")) == "number" then rawset(obj, "cameraSmoothing", 0) end
						if type(rawget(obj, "smoothness")) == "number" and rawget(obj, "lastCameraTransform") ~= nil then rawset(obj, "smoothness", 0) end
					end
				end
			end)
		end
	else
		UIS.MouseDeltaSensitivity = origMouseDeltaSens
	end
end

local origCam = { Mode = LP.CameraMode, Min = LP.CameraMinZoomDistance, Max = LP.CameraMaxZoomDistance }
local function setThirdPerson(on)
	st.thirdPerson = on
	local cam = workspace.CurrentCamera
	if on then
		origCam = { Mode = LP.CameraMode, Min = LP.CameraMinZoomDistance, Max = LP.CameraMaxZoomDistance }
		LP.CameraMode, LP.CameraMinZoomDistance, LP.CameraMaxZoomDistance = Enum.CameraMode.Classic, 12, 128
		if cam then
			local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
			if h then cam.CameraSubject = h end
			cam.CameraType = Enum.CameraType.Custom
		end
		task.defer(function() if st.thirdPerson then LP.CameraMinZoomDistance = 0.5 end end)
	else
		LP.CameraMode, LP.CameraMinZoomDistance, LP.CameraMaxZoomDistance = origCam.Mode, origCam.Min, origCam.Max
		if LP.Character then
			for _, pt in ipairs(LP.Character:GetDescendants()) do
				if pt:IsA("BasePart") and not pt.Name:find("ProHub") then pt.LocalTransparencyModifier = 0 end
			end
		end
	end
end

local origLight = { B = Lighting.Brightness, T = Lighting.ClockTime, S = Lighting.GlobalShadows, A = Lighting.Ambient, O = Lighting.OutdoorAmbient }
local function setFullbright(on)
	st.fullbright = on
	if on then
		origLight = { B = Lighting.Brightness, T = Lighting.ClockTime, S = Lighting.GlobalShadows, A = Lighting.Ambient, O = Lighting.OutdoorAmbient }
		Lighting.Brightness, Lighting.ClockTime, Lighting.GlobalShadows = 2, 14, false
		Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178), Color3.fromRGB(178, 178, 178)
	else
		Lighting.Brightness, Lighting.ClockTime, Lighting.GlobalShadows, Lighting.Ambient, Lighting.OutdoorAmbient = origLight.B, origLight.T, st.fpsBoost and false or origLight.S, origLight.A, origLight.O
	end
end

local origFog = { E = Lighting.FogEnd, S = Lighting.FogStart }
local origAtm = setmetatable({}, { __mode = "k" })
local function setNoFog(on)
	st.noFog = on
	if on then
		origFog = { E = Lighting.FogEnd, S = Lighting.FogStart }
		Lighting.FogEnd, Lighting.FogStart = 100000, 0
		for _, v in ipairs(Lighting:GetChildren()) do
			if v:IsA("Atmosphere") then
				if origAtm[v] == nil then origAtm[v] = v.Density end
				v.Density = 0
			end
		end
	else
		Lighting.FogEnd, Lighting.FogStart = origFog.E, origFog.S
		for a, d in pairs(origAtm) do if a and a.Parent then a.Density = d end end
		table.clear(origAtm)
	end
end

local origFov = (workspace.CurrentCamera and workspace.CurrentCamera.FieldOfView) or 70
local function setCustomFov(on)
	st.customFov = on
	local cam = workspace.CurrentCamera
	if cam then
		if on then origFov = cam.FieldOfView cam.FieldOfView = st.fov else cam.FieldOfView = origFov end
	end
end

local function cleanupWorldTint()
	for _, n in ipairs({ "ProHubColorCorrection", "ProHubBloom" }) do
		local o = Lighting:FindFirstChild(n)
		if o then o:Destroy() end
	end
end

local HatNames = { "China Hat", "Halo" }

local function removeHat(c)
	if not c then return end
	for _, name in ipairs({ "ProHubHat", "ProHubHalo" }) do
		local obj = c:FindFirstChild(name)
		if obj then obj:Destroy() end
	end
end

local function removeMagicCircle(c)
	local r = getRoot(c)
	local mc = r and r:FindFirstChild("ProHub_MagicCircle")
	if mc then mc:Destroy() end
end

local function removeTrail(c)
	local r = getRoot(c)
	if not r then return end
	for _, n in ipairs({ "ProHubTrail", "ProHubTrailAtt0", "ProHubTrailAtt1" }) do
		local o = r:FindFirstChild(n)
		if o then o:Destroy() end
	end
end

local function spawnJumpCircle()
	local ch = LP.Character
	local hrp = getRoot(ch)
	if not hrp then return end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { ch }
	local res = workspace:Raycast(hrp.Position, Vector3.new(0, -6, 0), rp)
	local pos = res and res.Position or (hrp.Position - Vector3.new(0, 2.8, 0))
	local col = st.jumpCircleColor
	pcall(function()
		local p = make("Part", {
			Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
			Transparency = 1, Size = Vector3.new(1.0, 0.05, 1.0), CFrame = CFrame.new(pos + Vector3.new(0, 0.05, 0))
		}, workspace)
		for _, face in ipairs({ Enum.NormalId.Top, Enum.NormalId.Bottom }) do
			local sg = make("SurfaceGui", { Face = face, CanvasSize = Vector2.new(256, 256), LightInfluence = 0 }, p)
			local fr = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.88, 0.88), BackgroundColor3 = col, BackgroundTransparency = 0.74 }, sg)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, fr)
			local stObj = make("UIStroke", { Color = col, Thickness = 7, Transparency = 0.05 }, fr)
			TweenService:Create(fr, TweenInfo.new(0.55), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(stObj, TweenInfo.new(0.55), { Transparency = 1, Thickness = 1 }):Play()
		end
		TweenService:Create(p, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(8.2, 0.05, 8.2) }):Play()
		task.delay(0.6, function() if p and p.Parent then p:Destroy() end end)
	end)
end

local auraObjs = {}
local function clearAura()
	for _, v in ipairs(auraObjs) do pcall(function() v:Destroy() end) end
	table.clear(auraObjs)
end

local function ensureAura(ch)
	local hrp = getRoot(ch)
	local head = ch and ch:FindFirstChild("Head")
	if not hrp or not head then return end
	if hrp:FindFirstChild("ProHub_AuraLight") and ch:FindFirstChild("ProHub_AuraFloor") then return end
	clearAura()
	local ac = st.auraColor
	local acLight = ac:Lerp(Color3.new(1, 1, 1), 0.35)
	local acBright = ac:Lerp(Color3.new(1, 1, 1), 0.65)
	pcall(function()
		local pl = make("PointLight", { Name = "ProHub_AuraLight", Color = ac, Brightness = 2.5, Range = 11, Enabled = not st.jumpCircle }, hrp)
		table.insert(auraObjs, pl)

		local fp = make("Part", {
			Name = "ProHub_AuraFloor", Anchored = false, CanCollide = false, CanQuery = false, Massless = true,
			Transparency = 1, Size = Vector3.new(6.8, 0.05, 6.8), CFrame = hrp.CFrame * CFrame.new(0, -2.85, 0)
		}, ch)
		make("WeldConstraint", { Part0 = hrp, Part1 = fp }, fp)
		for _, face in ipairs({ Enum.NormalId.Top, Enum.NormalId.Bottom }) do
			local fsg = make("SurfaceGui", { Face = face, CanvasSize = Vector2.new(320, 320), LightInfluence = 0 }, fp)
			local glw = make("Frame", {
				Name = "AuraGlow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.65, 0.65), BackgroundColor3 = ac, BackgroundTransparency = 0.62, Visible = not st.jumpCircle
			}, fsg)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, glw)
			for i = 1, 4 do
				local sc = 0.94 - (i - 1) * 0.19
				local r = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(sc, sc), BackgroundTransparency = 1 }, fsg)
				make("UICorner", { CornerRadius = UDim.new(1, 0) }, r)
				local rst = make("UIStroke", { Thickness = 7 - i, Color = acLight }, r)
				make("UIGradient", {
					Color = ColorSequence.new(ac, Color3.new(1, 1, 1)),
					Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 0.15), NumberSequenceKeypoint.new(0.8, 0.75), NumberSequenceKeypoint.new(1, 0.95) })
				}, rst)
			end
		end
		table.insert(auraObjs, fp)

		local hp = make("Part", {
			Name = "ProHub_AuraHalo", Anchored = false, CanCollide = false, CanQuery = false, Massless = true,
			Transparency = 1, Size = Vector3.new(3.1, 0.05, 3.1), CFrame = head.CFrame * CFrame.new(0, 1.15, 0) * CFrame.Angles(math.rad(15), 0, math.rad(-15))
		}, ch)
		make("WeldConstraint", { Part0 = head, Part1 = hp }, hp)
		for _, face in ipairs({ Enum.NormalId.Top, Enum.NormalId.Bottom }) do
			local hsg = make("SurfaceGui", { Face = face, AlwaysOnTop = true, CanvasSize = Vector2.new(240, 240), LightInfluence = 0 }, hp)
			for i = 1, 2 do
				local sc = i == 1 and 0.84 or 0.72
				local hr = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(sc, sc), BackgroundTransparency = 1 }, hsg)
				make("UICorner", { CornerRadius = UDim.new(1, 0) }, hr)
				local hst = make("UIStroke", { Thickness = i == 1 and 8 or 4, Color = i == 1 and acBright or ac }, hr)
				make("UIGradient", {
					Color = ColorSequence.new(ac, Color3.new(1, 1, 1)),
					Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.1), NumberSequenceKeypoint.new(1, 0.65) })
				}, hst)
			end
		end
		table.insert(auraObjs, hp)
	end)
end

-- ESP Overlay
local EspGui = make("ScreenGui", { Name = "ProHubEspOverlay", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, hudParent)
local EspFolder = make("Folder", { Name = "Boxes" }, EspGui)
local LinesFolder = make("Folder", { Name = "Lines" }, EspGui)
local espEntries, lineEntries = {}, {}
local origHumNames = setmetatable({}, { __mode = "k" })

local function restoreNicknames()
	for h, p in pairs(origHumNames) do
		if h and h.Parent and h:IsA("Humanoid") then
			pcall(function() h.DisplayDistanceType, h.HealthDisplayType = p.D, p.H end)
		end
	end
	table.clear(origHumNames)
end

local function getEspBox(plr)
	local e = espEntries[plr]
	if e and e.root and e.root.Parent then return e end
	local root = make("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 3 }, EspFolder)
	local fill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3 }, root)
	local fCorner = make("UICorner", {}, fill)
	local out = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 4 }, root)
	local oCorner = make("UICorner", {}, out)
	local oStroke = make("UIStroke", { Thickness = 1.5 }, out)
	local corners = {}
	for idx, d in ipairs({
		{ Vector2.new(0, 0), UDim2.fromScale(0, 0), true }, { Vector2.new(0, 0), UDim2.fromScale(0, 0), false },
		{ Vector2.new(1, 0), UDim2.fromScale(1, 0), true }, { Vector2.new(1, 0), UDim2.fromScale(1, 0), false },
		{ Vector2.new(0, 1), UDim2.fromScale(0, 1), true }, { Vector2.new(0, 1), UDim2.fromScale(0, 1), false },
		{ Vector2.new(1, 1), UDim2.fromScale(1, 1), true }, { Vector2.new(1, 1), UDim2.fromScale(1, 1), false }
	}) do
		corners[idx] = { f = make("Frame", { AnchorPoint = d[1], Position = d[2], BorderSizePixel = 0, ZIndex = 5 }, root), h = d[3] }
	end
	local hpBg = make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(0, -4, 0, 0), Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = Color3.fromRGB(12, 12, 16), BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 4 }, root)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, hpBg)
	local hpFill = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, ZIndex = 5 }, hpBg)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, hpFill)
	local nameLbl = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -3), Size = UDim2.fromOffset(160, 14), BackgroundTransparency = 1, TextColor3 = Color3.new(1, 1, 1), TextStrokeColor3 = Color3.fromRGB(10, 10, 14), TextStrokeTransparency = 0.35, Font = Enum.Font.GothamBold, TextSize = 10, ZIndex = 6 }, root)
	local distLbl = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 3), Size = UDim2.fromOffset(120, 13), BackgroundTransparency = 1, TextColor3 = Color3.fromRGB(220, 220, 230), TextStrokeColor3 = Color3.fromRGB(10, 10, 14), TextStrokeTransparency = 0.35, Font = Enum.Font.GothamBold, TextSize = 9, Visible = false, ZIndex = 6 }, root)
	e = { root = root, fill = fill, fCorner = fCorner, out = out, oCorner = oCorner, oStroke = oStroke, corners = corners, hpBg = hpBg, hpFill = hpFill, nameLbl = nameLbl, distLbl = distLbl }
	espEntries[plr] = e
	return e
end

bind(Players.PlayerRemoving, function(plr)
	if espEntries[plr] and espEntries[plr].root then espEntries[plr].root:Destroy() end
	espEntries[plr] = nil
	if lineEntries[plr] then lineEntries[plr]:Destroy() end
	lineEntries[plr] = nil
end)

local lastJumpCircle, wasInAir, magicAngle = 0, false, 0
local function updateVisuals(dt)
	local cam = workspace.CurrentCamera
	if st.fixSensitivity then UIS.MouseDeltaSensitivity = 1 end

	if st.thirdPerson then
		if LP.CameraMode ~= Enum.CameraMode.Classic then LP.CameraMode = Enum.CameraMode.Classic end
		if LP.CameraMinZoomDistance > 0.5 then LP.CameraMinZoomDistance = 0.5 end
		if LP.CameraMaxZoomDistance < 128 then LP.CameraMaxZoomDistance = 128 end
		if cam then
			if cam.CameraType == Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Custom end
			local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
			if h and cam.CameraSubject ~= h then cam.CameraSubject = h end
			local head = LP.Character and LP.Character:FindFirstChild("Head")
			if head and (cam.CFrame.Position - head.Position).Magnitude > 2 then
				for _, pt in ipairs(LP.Character:GetDescendants()) do
					if pt:IsA("BasePart") and pt.Name ~= "HumanoidRootPart" and not pt.Name:find("ProHub") and not pt:FindFirstAncestor("ProHubHalo") and pt.LocalTransparencyModifier ~= 0 then
						pt.LocalTransparencyModifier = 0
					end
				end
			end
		end
	end

	if st.fpsBoost then Lighting.GlobalShadows, Lighting.ShadowSoftness = false, 0 end

	if st.fullbright then
		Lighting.Brightness, Lighting.ClockTime, Lighting.GlobalShadows = 2, 14, false
		Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178), Color3.fromRGB(178, 178, 178)
	end
	if st.noFog then
		Lighting.FogEnd = 100000
		for _, v in ipairs(Lighting:GetChildren()) do
			if v:IsA("Atmosphere") then
				if origAtm[v] == nil then origAtm[v] = v.Density end
				v.Density = 0
			end
		end
	end
	if st.customFov and cam and math.abs(cam.FieldOfView - st.fov) > 0.1 then cam.FieldOfView = st.fov end

	if st.worldTint then
		local cc = Lighting:FindFirstChild("ProHubColorCorrection") or make("ColorCorrectionEffect", { Name = "ProHubColorCorrection", Saturation = 0.18, Contrast = 0.08 }, Lighting)
		cc.Enabled, cc.TintColor = true, st.worldTintColor
		local bl = Lighting:FindFirstChild("ProHubBloom") or make("BloomEffect", { Name = "ProHubBloom", Intensity = 0.45, Size = 22, Threshold = 1.15 }, Lighting)
		bl.Enabled = true
	end

	local myHum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
	if myHum then
		local state = myHum:GetState()
		local inAir = (state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall or myHum.FloorMaterial == Enum.Material.Air)
		if wasInAir and not inAir and st.jumpCircle and (tick() - lastJumpCircle) > 0.15 then
			lastJumpCircle = tick()
			spawnJumpCircle()
		end
		wasInAir = inAir
	end

	local myHrp = getRoot(LP.Character)
	if st.magicCircle and myHrp then
		local mc = myHrp:FindFirstChild("ProHub_MagicCircle")
		if not mc then
			mc = make("Folder", { Name = "ProHub_MagicCircle" }, myHrp)
			local outerAtts, innerAtts = {}, {}
			for i = 1, 20 do
				outerAtts[i] = make("Attachment", { Name = "Out" .. i }, mc)
				innerAtts[i] = make("Attachment", { Name = "In" .. i }, mc)
			end
			local function addBeam(a0, a1, w)
				make("Beam", { Attachment0 = a0, Attachment1 = a1, Width0 = w, Width1 = w, FaceCamera = true, LightEmission = 1, Transparency = NumberSequence.new(0) }, mc)
			end
			for i = 1, 20 do
				local nxt = (i == 20) and 1 or (i + 1)
				addBeam(outerAtts[i], outerAtts[nxt], 0.16)
				addBeam(innerAtts[i], innerAtts[nxt], 0.12)
			end
			addBeam(innerAtts[1], innerAtts[9], 0.18)
			addBeam(innerAtts[9], innerAtts[17], 0.18)
			addBeam(innerAtts[17], innerAtts[5], 0.18)
			addBeam(innerAtts[5], innerAtts[13], 0.18)
			addBeam(innerAtts[13], innerAtts[1], 0.18)
		end
		magicAngle = (magicAngle + (dt or 0.016) * math.rad(55)) % (math.pi * 2)
		for i = 1, 20 do
			local ang = magicAngle + math.rad((i - 1) * 18)
			local oa = mc:FindFirstChild("Out" .. i)
			local ia = mc:FindFirstChild("In" .. i)
			if oa then oa.Position = Vector3.new(math.cos(ang) * 4.3, -2.88, math.sin(ang) * 4.3) end
			if ia then ia.Position = Vector3.new(math.cos(ang) * 3.65, -2.88, math.sin(ang) * 3.65) end
		end
		for _, b in ipairs(mc:GetChildren()) do
			if b:IsA("Beam") then b.Color = ColorSequence.new(st.magicCircleColor) end
		end
	elseif myHrp then
		removeMagicCircle(LP.Character)
	end

	-- Hats: China Hat or Enhanced Multi-Layered Halo
	if st.hat and LP.Character then
		local head = LP.Character:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			local hc = st.hatColor
			local hcBright = hc:Lerp(Color3.new(1, 1, 1), 0.55)

			if st.hatStyle == "Halo" then
				local oldChina = LP.Character:FindFirstChild("ProHubHat")
				if oldChina then oldChina:Destroy() end

				local haloFolder = LP.Character:FindFirstChild("ProHubHalo")
				if not haloFolder then
					haloFolder = make("Folder", { Name = "ProHubHalo" }, LP.Character)
					local ring1 = make("Part", {
						Name = "ProHub_InnerRing", Size = Vector3.new(1.8, 1.8, 0.25), Material = Enum.Material.Neon, Transparency = 0.04,
						CanCollide = false, CanTouch = false, CanQuery = false, Massless = true, CastShadow = false
					}, haloFolder)
					make("SpecialMesh", { MeshType = Enum.MeshType.FileMesh, MeshId = "rbxassetid://3270017", Scale = Vector3.new(1.62, 1.62, 0.44) }, ring1)
					make("Weld", { Name = "W1", Part0 = head, Part1 = ring1, C0 = CFrame.new(0, 1.05, 0) * CFrame.Angles(math.rad(90), 0, 0) }, ring1)
					make("PointLight", { Name = "ProHub_HaloLight", Brightness = 1.8, Range = 8 }, ring1)

					local ring2 = make("Part", {
						Name = "ProHub_OuterRing", Size = Vector3.new(2.25, 2.25, 0.15), Material = Enum.Material.Neon, Transparency = 0.48,
						CanCollide = false, CanTouch = false, CanQuery = false, Massless = true, CastShadow = false
					}, haloFolder)
					make("SpecialMesh", { MeshType = Enum.MeshType.FileMesh, MeshId = "rbxassetid://3270017", Scale = Vector3.new(2.12, 2.12, 0.2) }, ring2)
					make("Weld", { Name = "W2", Part0 = head, Part1 = ring2, C0 = CFrame.new(0, 1.05, 0) * CFrame.Angles(math.rad(90), 0, 0) }, ring2)

					for i = 1, 6 do
						local orb = make("Part", {
							Name = "ProHub_Orb" .. i, Shape = Enum.PartType.Ball, Size = Vector3.new(0.16, 0.16, 0.16),
							Material = Enum.Material.Neon, Transparency = 0.05,
							CanCollide = false, CanTouch = false, CanQuery = false, Massless = true, CastShadow = false
						}, haloFolder)
						make("Weld", { Name = "OW" .. i, Part0 = head, Part1 = orb }, orb)
					end
				end

				local tNow = tick()
				local hoverY = 1.06 + math.sin(tNow * 3.0) * 0.06
				local tilt = math.sin(tNow * 1.8) * 0.08
				local r1 = haloFolder:FindFirstChild("ProHub_InnerRing")
				local r2 = haloFolder:FindFirstChild("ProHub_OuterRing")
				if r1 then
					r1.Color = hc
					local lt = r1:FindFirstChild("ProHub_HaloLight")
					if lt then lt.Color = hc end
					local w1 = r1:FindFirstChild("W1")
					if w1 then w1.C0 = CFrame.new(0, hoverY, 0) * CFrame.Angles(math.rad(90) + tilt, 0, tilt) end
				end
				if r2 then
					r2.Color = hcBright
					local w2 = r2:FindFirstChild("W2")
					if w2 then w2.C0 = CFrame.new(0, hoverY + 0.02, 0) * CFrame.Angles(math.rad(90) - tilt, tNow * 1.5, -tilt) end
				end
				for i = 1, 6 do
					local orb = haloFolder:FindFirstChild("ProHub_Orb" .. i)
					if orb then
						orb.Color = (i % 2 == 0) and hcBright or hc
						local ow = orb:FindFirstChild("OW" .. i)
						if ow then
							local a = (tNow * 2.2) + (i * (math.pi * 2 / 6))
							ow.C0 = CFrame.new(math.cos(a) * 1.05, hoverY + math.sin(a * 2) * 0.04, math.sin(a) * 1.05)
						end
					end
				end
			else
				local oldHalo = LP.Character:FindFirstChild("ProHubHalo")
				if oldHalo then oldHalo:Destroy() end

				local hat = LP.Character:FindFirstChild("ProHubHat")
				if not hat then
					hat = make("Part", {
						Name = "ProHubHat", Size = Vector3.new(2.3, 0.65, 2.3), Material = Enum.Material.Neon, Transparency = 0.18,
						CanCollide = false, CanTouch = false, CanQuery = false, Massless = true, CastShadow = false
					}, LP.Character)
					make("SpecialMesh", { Name = "HatMesh", MeshType = Enum.MeshType.FileMesh, MeshId = "rbxassetid://1033714", Scale = Vector3.new(1.75, 0.72, 1.75) }, hat)
					make("Weld", { Name = "HatWeld", Part0 = head, Part1 = hat, C0 = CFrame.new(0, 0.85, 0) }, hat)
				end
				hat.Color = hc
			end
		end
	elseif LP.Character then
		removeHat(LP.Character)
	end

	-- Aura
	if st.aura and LP.Character then
		ensureAura(LP.Character)
		local ac = st.auraColor
		local acLight = ac:Lerp(Color3.new(1, 1, 1), 0.35)
		local acBright = ac:Lerp(Color3.new(1, 1, 1), 0.65)
		local pl = myHrp and myHrp:FindFirstChild("ProHub_AuraLight")
		if pl then
			pl.Enabled = not st.jumpCircle
			pl.Color = ac
		end
		for _, partName in ipairs({ "ProHub_AuraFloor", "ProHub_AuraHalo" }) do
			local ap = LP.Character:FindFirstChild(partName)
			if ap then
				for i, d in ipairs(ap:GetDescendants()) do
					if d:IsA("UIGradient") then
						d.Rotation = (tick() * (150 + i * 40)) % 360
						d.Color = ColorSequence.new(ac, Color3.new(1, 1, 1))
					elseif d:IsA("UIStroke") then
						d.Color = (partName == "ProHub_AuraHalo" and d.Thickness == 8) and acBright or acLight
					elseif d.Name == "AuraGlow" then
						d.Visible = not st.jumpCircle
						d.BackgroundColor3 = ac
					end
				end
			end
		end
	elseif #auraObjs > 0 then
		clearAura()
	end

	if st.playerTrail and myHrp then
		local a0 = myHrp:FindFirstChild("ProHubTrailAtt0") or make("Attachment", { Name = "ProHubTrailAtt0", Position = Vector3.new(0, 1.4, 0) }, myHrp)
		local a1 = myHrp:FindFirstChild("ProHubTrailAtt1") or make("Attachment", { Name = "ProHubTrailAtt1", Position = Vector3.new(0, -1.4, 0) }, myHrp)
		local tr = myHrp:FindFirstChild("ProHubTrail") or make("Trail", {
			Name = "ProHubTrail", Attachment0 = a0, Attachment1 = a1, Lifetime = 0.65, MinLength = 0.05, FaceCamera = true, LightEmission = 0.85,
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.6, 0.55), NumberSequenceKeypoint.new(1, 1) }),
			WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.15) })
		}, myHrp)
		tr.Color = ColorSequence.new(st.trailColor, st.trailColor:Lerp(Color3.new(1, 1, 1), 0.4))
	end

	-- ESP Boxes & Lines
	if not cam then return end
	local camPos = cam.CFrame.Position
	local hideNick = st.espBox and st.espNames
	if not st.espBox then
		for _, e in pairs(espEntries) do if e.root then e.root.Visible = false end end
		if next(origHumNames) ~= nil then restoreNicknames() end
	end
	if not st.espLines then
		for _, l in pairs(lineEntries) do if l then l.Visible = false end end
	end

	local sTrans = 1 - (math.clamp(st.espOpacity, 0, 100) / 100)
	local fTrans = st.espFill and math.clamp(1 - (st.espOpacity / 100) * 0.25, 0.75, 1) or 1
	local isCorner = (st.espStyle == "Corner")
	local rad = (st.espStyle == "Rounded") and UDim.new(0, 6) or UDim.new(0, 0)
	local orig2D = Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y)
	local lTrans = 1 - (math.clamp(st.lineOpacity, 0, 100) / 100)

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LP then
			local ch = plr.Character
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			local hrp = getRoot(ch)
			if hum then
				if hideNick then
					if not origHumNames[hum] then origHumNames[hum] = { D = hum.DisplayDistanceType, H = hum.HealthDisplayType } end
					if hum.DisplayDistanceType ~= Enum.HumanoidDisplayDistanceType.None then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
					if hum.HealthDisplayType ~= Enum.HumanoidHealthDisplayType.AlwaysOff then hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff end
				elseif origHumNames[hum] then
					local p = origHumNames[hum]
					pcall(function() hum.DisplayDistanceType, hum.HealthDisplayType = p.D, p.H end)
					origHumNames[hum] = nil
				end
			end

			local alivePlr = hum and hum.Health > 0 and hrp
			local dist = alivePlr and (hrp.Position - camPos).Magnitude or 9e9

			if st.espBox then
				local e = espEntries[plr]
				if alivePlr and dist <= st.espMaxDist then
					local head = ch:FindFirstChild("Head")
					local tSp, onT = cam:WorldToViewportPoint(head and (head.Position + Vector3.new(0, 0.75, 0)) or (hrp.Position + Vector3.new(0, 2.7, 0)))
					local bSp, onB = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3, 0))
					if (onT or onB) and tSp.Z > 0.1 and bSp.Z > 0.1 then
						e = getEspBox(plr)
						local h = math.max(14, math.abs(bSp.Y - tSp.Y))
						local w = math.max(9, h * 0.58)
						e.root.Position, e.root.Size, e.root.Visible = UDim2.fromOffset((tSp.X + bSp.X) * 0.5 - w * 0.5, math.min(tSp.Y, bSp.Y)), UDim2.fromOffset(w, h), true
						e.fill.BackgroundColor3, e.fill.BackgroundTransparency, e.fCorner.CornerRadius = st.espColor, fTrans, rad
						e.out.Visible = not isCorner
						if not isCorner then e.oCorner.CornerRadius, e.oStroke.Color, e.oStroke.Transparency = rad, st.espColor, sTrans end
						local sl = math.clamp(math.floor(w * 0.28), 4, 16)
						for _, c in ipairs(e.corners) do
							c.f.Visible = isCorner
							if isCorner then
								c.f.BackgroundColor3, c.f.BackgroundTransparency = st.espColor, sTrans
								c.f.Size = c.h and UDim2.fromOffset(sl, 1.5) or UDim2.fromOffset(1.5, sl)
							end
						end
						e.hpBg.Visible = st.espHealth
						if st.espHealth then
							local fr = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
							e.hpFill.Size, e.hpFill.BackgroundColor3 = UDim2.fromScale(1, fr), Color3.fromHSV(fr * 0.33, 0.85, 0.95)
						end
						e.nameLbl.Visible = st.espNames
						if st.espNames then e.nameLbl.Text = plr.DisplayName end
						e.distLbl.Visible = st.espDistance
						if st.espDistance then e.distLbl.Text = tostring(math.floor(dist)) .. "M" end
					elseif e and e.root then e.root.Visible = false end
				elseif e and e.root then e.root.Visible = false end
			end

			if st.espLines then
				local ln = lineEntries[plr]
				if alivePlr and dist <= st.lineMaxDist then
					local sp, onS = cam:WorldToViewportPoint(hrp.Position)
					if onS and sp.Z > 0.1 then
						if not ln or not ln.Parent then
							ln = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, ZIndex = 2 }, LinesFolder)
							lineEntries[plr] = ln
						end
						local t2 = Vector2.new(sp.X, sp.Y)
						local dl = t2 - orig2D
						ln.Position, ln.Size, ln.Rotation = UDim2.fromOffset((orig2D.X + t2.X) * 0.5, (orig2D.Y + t2.Y) * 0.5), UDim2.fromOffset(dl.Magnitude, st.lineThickness), math.deg(math.atan2(dl.Y, dl.X))
						ln.BackgroundColor3, ln.BackgroundTransparency, ln.Visible = st.lineColor, lTrans, true
					elseif ln then ln.Visible = false end
				elseif ln then ln.Visible = false end
			end
		end
	end
end

-- ==========================================
-- VISUALS TAB
-- ==========================================
local syncVisuals = false
local MagicCircleToggle, HatToggle, AuraToggle

addToggle(VisualsTab, "fpsBoost", "Fps Boost", "Maximizes FPS by disabling shadows, particles, and heavy effects without altering textures", false, setFpsBoost)
addToggle(VisualsTab, "fixSensitivity", "Fix Sensitivity", "Removes camera smoothing and acceleration for crisp 1:1 sensitivity", false, setFixSensitivity)
addToggle(VisualsTab, "thirdPerson", "Third Person", "Unlocks third-person camera while allowing 1st person zoom", false, setThirdPerson)

MagicCircleToggle = addToggle(VisualsTab, "magicCircle", "Magic Circle", "Displays a glowing rotating magic pentagram circle under your feet", false, function(v)
	if syncVisuals then return end
	if v then
		if st.aura then
			syncVisuals = true
			st.aura = false
			clearAura()
			if AuraToggle then pcall(function() AuraToggle:Set(false) end) end
			syncVisuals = false
		end
	else
		removeMagicCircle(LP.Character)
	end
end)
addColor(VisualsTab, "magicCircleColor", "Magic Circle Color", "Sets the color of the Magic Circle", st.magicCircleColor)

HatToggle = addToggle(VisualsTab, "hat", "Hats", "Equips a glowing China Hat or multi-layered Halo above your head", false, function(v)
	if syncVisuals then return end
	if v then
		if st.aura then
			syncVisuals = true
			st.aura = false
			clearAura()
			if AuraToggle then pcall(function() AuraToggle:Set(false) end) end
			syncVisuals = false
		end
	else
		removeHat(LP.Character)
	end
end)
addDropdown(VisualsTab, "hatStyle", "Hat Style", "Selects China Hat or Halo", HatNames, "China Hat")
addColor(VisualsTab, "hatColor", "Hat Color", "Sets the color of your equipped hat", st.hatColor)

AuraToggle = addToggle(VisualsTab, "aura", "Aura", "Displays rotating floor rings, a tilted halo, and glow light", false, function(v)
	if syncVisuals then return end
	if v then
		syncVisuals = true
		if st.magicCircle then
			st.magicCircle = false
			removeMagicCircle(LP.Character)
			if MagicCircleToggle then pcall(function() MagicCircleToggle:Set(false) end) end
		end
		if st.hat then
			st.hat = false
			removeHat(LP.Character)
			if HatToggle then pcall(function() HatToggle:Set(false) end) end
		end
		syncVisuals = false
	else
		clearAura()
	end
end)
addColor(VisualsTab, "auraColor", "Aura Color", "Sets the color of the Aura rings, halo, and light", st.auraColor)

addToggle(VisualsTab, "jumpCircle", "Jump Circles", "Spawns a glowing expanding circle on the ground when landing", false)
addColor(VisualsTab, "jumpCircleColor", "Jump Circles Color", "Sets the color of the Jump Circles", st.jumpCircleColor)
addToggle(VisualsTab, "playerTrail", "Player Trail", "Leaves a glowing ribbon trail behind your character", false, function(v) if not v then removeTrail(LP.Character) end end)
addColor(VisualsTab, "trailColor", "Trail Color", "Sets the color of your motion trail", st.trailColor)
addToggle(VisualsTab, "worldTint", "World Bloom & Tint", "Applies soft bloom and color grading to the game world", false, function(v) if not v then cleanupWorldTint() end end)
addColor(VisualsTab, "worldTintColor", "World Tint Color", "Sets the color tint for world lighting", st.worldTintColor)
addToggle(VisualsTab, "espBox", "ESP Box", "Draws bounding boxes around players", false, function(v) if not v then restoreNicknames() end end)
addDropdown(VisualsTab, "espStyle", "Box Style", "Selects Corner, Full, or Rounded ESP box style", { "Corner", "Full", "Rounded" }, "Corner")
addColor(VisualsTab, "espColor", "Box Color", "Sets the color of ESP boxes", st.espColor)
addSlider(VisualsTab, "espOpacity", "Box Opacity", "Controls the visibility opacity of ESP boxes", 10, 100, 100, 1)
addToggle(VisualsTab, "espFill", "Fill Box", "Adds a subtle fill inside ESP boxes", false)
addToggle(VisualsTab, "espHealth", "Health Bar", "Displays a health bar next to each ESP box", true)
addToggle(VisualsTab, "espNames", "Show Names", "Shows player names above boxes and hides built-in nicknames", false, function(v) if not v then restoreNicknames() end end)
addToggle(VisualsTab, "espDistance", "Show Distance", "Shows distance in meters below each ESP box", false)
addSlider(VisualsTab, "espMaxDist", "Max Distance", "Sets the maximum render distance for ESP boxes", 50, 2000, 500, 25)
addToggle(VisualsTab, "espLines", "ESP Lines", "Draws tracer lines from the bottom of the screen to players", false)
addColor(VisualsTab, "lineColor", "Line Color", "Sets the color of ESP tracer lines", st.lineColor)
addSlider(VisualsTab, "lineThickness", "Line Thickness", "Adjusts the thickness of ESP tracer lines", 1, 5, 1.5, 0.5)
addSlider(VisualsTab, "lineOpacity", "Line Opacity", "Controls the opacity of ESP tracer lines", 10, 100, 85, 1)
addSlider(VisualsTab, "lineMaxDist", "Line Distance", "Sets the maximum distance for ESP tracer lines", 50, 2000, 500, 25)
addToggle(VisualsTab, "fullbright", "Fullbright", "Removes dark shadows and brightens the entire map", false, setFullbright)
addToggle(VisualsTab, "noFog", "No Fog", "Removes distance fog and atmospheric haze", false, setNoFog)
addToggle(VisualsTab, "customFov", "Custom Fov", "Enables custom camera field of view", false, setCustomFov)
addSlider(VisualsTab, "fov", "Fov", "Adjusts your camera field of view angle", 50, 120, 70, 1, function(v) if st.customFov and workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = v end end)

-- ==========================================
-- MISC ENGINE (PING OPT, ANTI RAGDOLL & PROTECTIONS)
-- ==========================================
local origReplicationLag = 0
local function setPingOpt(on)
	st.pingOpt = on
	local netSet = nil
	pcall(function() netSet = settings():GetService("NetworkSettings") end)
	if on then
		pcall(function() NetworkClient:SetOutgoingKBPSLimit(math.huge) end)
		if netSet then
			pcall(function()
				origReplicationLag = netSet.IncomingReplicationLag
				netSet.IncomingReplicationLag = 0
			end)
		end
		if type(setfflag) == "function" then
			pcall(setfflag, "DFIntS2PhysicsSenderRate", "60")
			pcall(setfflag, "DFIntDataSenderMaxBandwidthBps", "100000000")
		end
	else
		pcall(function() NetworkClient:SetOutgoingKBPSLimit(0) end)
		if netSet then pcall(function() netSet.IncomingReplicationLag = origReplicationLag end) end
	end
end

local origFireTouch = setmetatable({}, { __mode = "k" })
local lastSafeCF = nil

local function isFireHazard(obj)
	if not obj:IsA("BasePart") then return false end
	local nl = obj.Name:lower()
	return nl:find("fire", 1, true) or nl:find("burn", 1, true) or nl:find("lava", 1, true) or nl:find("magma", 1, true) or nl:find("campfire", 1, true) or nl:find("grill", 1, true) or nl:find("oven", 1, true) or obj:FindFirstChildOfClass("Fire") ~= nil
end

local function applyAntiBurnOnce()
	local c = LP.Character
	if c then
		for _, pt in ipairs(c:GetDescendants()) do
			if pt:IsA("Fire") then pcall(function() pt:Destroy() end) end
		end
	end
	task.spawn(function()
		local all = workspace:GetDescendants()
		for i = 1, #all do
			if not st.antiBurn then break end
			local obj = all[i]
			if isFireHazard(obj) and (not LP.Character or not obj:IsDescendantOf(LP.Character)) then
				if origFireTouch[obj] == nil then origFireTouch[obj] = obj.CanTouch end
				obj.CanTouch = false
			end
			if i % 700 == 0 then task.wait() end
		end
	end)
end

local function restoreBurnParts()
	for pt, was in pairs(origFireTouch) do
		if pt and pt.Parent and pt:IsA("BasePart") then pcall(function() pt.CanTouch = was end) end
	end
	table.clear(origFireTouch)
end

local function scrubCharForces(inst)
	if not inst or not inst.Parent then return end
	if st.antiBurn and inst:IsA("Fire") then
		pcall(function() inst:Destroy() end)
		return
	end
	if st.antiGrab and (inst:IsA("AlignPosition") or inst:IsA("AlignOrientation") or inst:IsA("BodyPosition") or inst:IsA("BodyVelocity") or inst:IsA("BodyGyro") or inst:IsA("BallSocketConstraint") or inst:IsA("RopeConstraint")) then
		pcall(function() inst:Destroy() end)
		return
	end
	if st.antiBlackHole and (inst:IsA("LineForce") or inst:IsA("VectorForce") or inst:IsA("AlignPosition") or inst:IsA("AlignOrientation") or inst:IsA("BodyPosition") or inst:IsA("BodyVelocity") or inst:IsA("BodyThrust") or inst:IsA("RocketPropulsion")) then
		pcall(function() inst:Destroy() end)
	end
end

local charDescConn = nil
local function hookCharacterProtections(c)
	if charDescConn then charDescConn:Disconnect() charDescConn = nil end
	if not c then return end
	charDescConn = c.DescendantAdded:Connect(scrubCharForces)
	for _, d in ipairs(c:GetDescendants()) do scrubCharForces(d) end
end
if LP.Character then hookCharacterProtections(LP.Character) end

bind(workspace.DescendantAdded, function(obj)
	if not alive then return end
	if st.antiBurn and isFireHazard(obj) and (not LP.Character or not obj:IsDescendantOf(LP.Character)) then
		if origFireTouch[obj] == nil then origFireTouch[obj] = obj.CanTouch end
		obj.CanTouch = false
	end
	if st.antiBlackHole and obj.Parent == workspace then
		local nl = obj.Name:lower()
		if nl:find("blackhole", 1, true) or nl:find("singularity", 1, true) or nl:find("vortex", 1, true) then
			pcall(function() obj:Destroy() end)
		end
	end
end)

local bhOverlap = OverlapParams.new()
bhOverlap.FilterType = Enum.RaycastFilterType.Exclude
bhOverlap.MaxParts = 16
local lastBhCheck = 0

local function updateMisc()
	local c = LP.Character
	local r, h = getRoot(c), c and c:FindFirstChildOfClass("Humanoid")
	if not c or not r or not h then return end

	if st.antiRagdoll and not st.fly and not flingAllBusy then
		if h.PlatformStand then h.PlatformStand = false end
		if h.Sit then h.Sit = false end
		local state = h:GetState()
		if state == Enum.HumanoidStateType.Ragdoll or state == Enum.HumanoidStateType.FallingDown or state == Enum.HumanoidStateType.Physics then
			pcall(function() h:ChangeState(Enum.HumanoidStateType.GettingUp) end)
		end
	end

	if st.antiGrab then
		local held = LP:FindFirstChild("IsHeld")
		if held and held:IsA("BoolValue") and held.Value then
			pcall(function()
				local ce = ReplicatedStorage:FindFirstChild("CharacterEvents")
				local str = ce and ce:FindFirstChild("Struggle")
				if str and str:IsA("RemoteEvent") then
					str:FireServer(LP)
					str:FireServer()
				end
				local ge = ReplicatedStorage:FindFirstChild("GrabEvents")
				local eg = ge and ge:FindFirstChild("EndGrabEarly")
				if eg and eg:IsA("RemoteEvent") then eg:FireServer() end
			end)
			r.AssemblyLinearVelocity, r.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
			h.PlatformStand, h.Sit = false, false
			pcall(function() h:ChangeState(Enum.HumanoidStateType.GettingUp) end)
		end
	end

	if not flingAllBusy and (st.antiKick or st.antiBlackHole) then
		local pos, vel, ang = r.Position, r.AssemblyLinearVelocity.Magnitude, r.AssemblyAngularVelocity.Magnitude
		local nan = (pos.X ~= pos.X) or (pos.Y ~= pos.Y) or (pos.Z ~= pos.Z)
		local dy = workspace.FallenPartsDestroyHeight or -500
		local maxV = st.antiBlackHole and 135 or 250
		local maxA = st.antiBlackHole and 85 or 160

		if not nan and pos.Y > (dy + 35) and pos.Y < 5000 and vel < 95 and ang < 55 then
			lastSafeCF = r.CFrame
		elseif nan or pos.Y < (dy + 25) or vel > maxV or ang > maxA then
			r.AssemblyLinearVelocity, r.AssemblyAngularVelocity, h.PlatformStand, h.Sit = Vector3.zero, Vector3.zero, false, false
			r.CFrame = lastSafeCF and (lastSafeCF + Vector3.new(0, 2, 0)) or CFrame.new(0, 50, 0)
		end

		if st.antiBlackHole then
			local now = os.clock()
			if (now - lastBhCheck) >= 0.12 then
				lastBhCheck = now
				bhOverlap.FilterDescendantsInstances = { c }
				for _, pt in ipairs(workspace:GetPartBoundsInRadius(r.Position, 32, bhOverlap)) do
					if pt:IsA("BasePart") and not pt.Anchored and (pt.AssemblyLinearVelocity.Magnitude > 95 or pt.AssemblyAngularVelocity.Magnitude > 45) then
						pt.CanCollide, pt.CanTouch = false, false
					end
				end
			end
		end
	end
end

-- ==========================================
-- MISC & PLAYER TABS
-- ==========================================
addToggle(MiscTab, "pingOpt", "Ping Optimization", "Removes outgoing bandwidth limits and replication lag to minimize ping", false, setPingOpt)
addToggle(MiscTab, "antiRagdoll", "Anti Ragdoll", "Prevents ragdoll stun and keeps your character upright on impact", false)
addToggle(MiscTab, "antiGrab", "Anti Grab", "Breaks free from player grabs and removes fling constraints", false, function(v) if v and LP.Character then hookCharacterProtections(LP.Character) end end)
addToggle(MiscTab, "antiBurn", "Anti Burn", "Extinguishes fire and disables fire touch hazards without lag", false, function(v) if v then applyAntiBurnOnce() else restoreBurnParts() end end)
addToggle(MiscTab, "antiKick", "Anti Kick", "Protects against void flings and out-of-bounds kicks", false)
addToggle(MiscTab, "antiBlackHole", "Anti Black Hole", "Protects against black hole suction and flying debris", false, function(v) if v and LP.Character then hookCharacterProtections(LP.Character) end end)
addToggle(MiscTab, "antiKickAC", "Anti Kick AC", "Blocks anti-cheat kick calls and detection remotes", false)

-- Fly & Player Movement (Supports Mobile Jump Ascend)
local flyBV, flyBG = nil, nil
local function stopFly()
	if flyBV then flyBV:Destroy() flyBV = nil end
	if flyBG then flyBG:Destroy() flyBG = nil end
	local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
	if h then h.PlatformStand = false end
end

local function updateFly()
	local c = LP.Character
	local r, h = getRoot(c), c and c:FindFirstChildOfClass("Humanoid")
	local cam = workspace.CurrentCamera
	if not st.fly or not c or not r or not h or not cam then
		if flyBV or flyBG then stopFly() end
		return
	end

	h.PlatformStand = true
	if not flyBV or flyBV.Parent ~= r then
		if flyBV then flyBV:Destroy() end
		flyBV = make("BodyVelocity", { Name = "ProHub_FlyBV", MaxForce = Vector3.new(1e9, 1e9, 1e9) }, r)
	end
	if not flyBG or flyBG.Parent ~= r then
		if flyBG then flyBG:Destroy() end
		flyBG = make("BodyGyro", { Name = "ProHub_FlyBG", MaxTorque = Vector3.new(1e9, 1e9, 1e9), P = 9e4 }, r)
	end

	flyBG.CFrame = cam.CFrame
	local md = h.MoveDirection
	local cf = cam.CFrame
	local flatLook = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
	flatLook = flatLook.Magnitude > 1e-4 and flatLook.Unit or Vector3.new(0, 0, -1)
	local flatRight = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
	flatRight = flatRight.Magnitude > 1e-4 and flatRight.Unit or Vector3.new(1, 0, 0)

	local dir = Vector3.zero
	if md.Magnitude > 0.05 then
		dir = (cf.LookVector * md:Dot(flatLook)) + (cf.RightVector * md:Dot(flatRight))
	end
	local up = ((UIS:IsKeyDown(Enum.KeyCode.Space) or h.Jump) and st.flySpeed) or (UIS:IsKeyDown(Enum.KeyCode.LeftControl) and -st.flySpeed) or 0
	flyBV.Velocity = (dir.Magnitude > 0 and dir.Unit * st.flySpeed or Vector3.zero) + Vector3.new(0, up, 0)
end

local function restoreCollision()
	local c = LP.Character
	if not c then return end
	for _, pt in ipairs(c:GetDescendants()) do
		if pt:IsA("BasePart") and (pt.Name == "Torso" or pt.Name == "UpperTorso" or pt.Name == "LowerTorso" or pt.Name == "HumanoidRootPart" or pt.Name == "Head") then
			pt.CanCollide = true
		end
	end
end

addToggle(PlayerTab, "fly", "Fly", "Enables smooth directional flight in the direction of your camera", false, function(v) if not v then stopFly() end end)
addSlider(PlayerTab, "flySpeed", "Fly Speed", "Adjusts your flight movement speed", 15, 300, 60, 5)
addSlider(PlayerTab, "walkSpeed", "WalkSpeed", "Adjusts your character walking speed", 16, 250, 16, 1, function(v)
	local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
	if h then h.WalkSpeed = v end
end)
addSlider(PlayerTab, "jumpPower", "Jump Power", "Adjusts your character jump height power", 50, 300, 50, 1, function(v)
	local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
	if h then h.UseJumpPower = true h.JumpPower = v end
end)
addToggle(PlayerTab, "infJump", "Infinity Jump", "Allows jumping repeatedly while in mid-air", false)
addToggle(PlayerTab, "noclip", "Noclip", "Lets your character walk through walls and solid objects", false, function(v) if not v then restoreCollision() end end)

bind(UIS.JumpRequest, function()
	if alive and st.infJump then
		local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
		if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
	end
end)

bind(RunService.Stepped, function()
	if alive and st.noclip and LP.Character then
		for _, pt in ipairs(LP.Character:GetDescendants()) do
			if pt:IsA("BasePart") and pt.CanCollide then pt.CanCollide = false end
		end
	end
end)

bind(LP.CharacterAdded, function(c)
	lastSafeCF = nil
	hookCharacterProtections(c)
	local h = c:WaitForChild("Humanoid", 5)
	if h then h.WalkSpeed, h.UseJumpPower, h.JumpPower = st.walkSpeed, true, st.jumpPower end
end)

-- ==========================================
-- SETTINGS & CONFIG SYSTEM
-- ==========================================
addToggle(SettingsTab, "notifications", "Script Notifications", "Enables or disables popup notifications", true)
addToggle(SettingsTab, "showComments", "Show Comments On Functions", "Shows or hides descriptions under functions", false, function() refreshUI() end)

local cfgFolder, memCfgs = "ProHub_Configs", {}
local hasW, hasR, hasIf, hasDel, hasLs = type(writefile) == "function", type(readfile) == "function", type(isfile) == "function", type(delfile) == "function", type(listfiles) == "function"
local function ensureDir() if type(makefolder) == "function" and type(isfolder) == "function" then pcall(function() if not isfolder(cfgFolder) then makefolder(cfgFolder) end end) end end
ensureDir()

local function cleanName(s) return type(s) == "string" and (s:gsub('[\\/:*?"<>|%.]', ""):match("^%s*(.-)%s*$") or "") or "" end
local function writeJson(fn, tbl)
	local ok, enc = pcall(function() return HttpService:JSONEncode(tbl) end)
	if not ok then return false end
	memCfgs[fn] = enc
	if hasW then ensureDir() pcall(function() writefile(cfgFolder .. "/" .. fn .. ".json", enc) end) end
	return true
end
local function readJson(fn)
	local raw = memCfgs[fn]
	if not raw and hasR and hasIf then
		local p = cfgFolder .. "/" .. fn .. ".json"
		local ok, ex = pcall(isfile, p)
		if ok and ex then local rOk, txt = pcall(readfile, p) if rOk then raw, memCfgs[fn] = txt, txt end end
	end
	if not raw then return nil end
	local ok, dec = pcall(function() return HttpService:JSONDecode(raw) end)
	return (ok and type(dec) == "table") and dec or nil
end
local function listCfgs()
	local out, seen = {}, {}
	local function add(n) local s = cleanName(n) if s ~= "" and not seen[s] then seen[s] = true table.insert(out, s) end end
	if hasLs then
		ensureDir()
		local ok, fs = pcall(listfiles, cfgFolder)
		if ok and type(fs) == "table" then for _, f in ipairs(fs) do local b = tostring(f):match("([^/\\]+)%.json$") if b and b:sub(1, 4) == "cfg_" then add(b:sub(5)) end end end
	end
	for k in pairs(memCfgs) do if k:sub(1, 4) == "cfg_" then add(k:sub(5)) end end
	if #out == 0 then table.insert(out, "default") end
	table.sort(out)
	return out
end

local meta = readJson("_meta") or { auto = false, sel = "default" }
local selCfg = cleanName(meta.sel)
if selCfg == "" then selCfg = "default" end
local autoLoad = meta.auto == true
local function saveMeta() writeJson("_meta", { auto = autoLoad, sel = selCfg }) end

local CfgDrop
local function applyCfg(name, isAuto)
	local t = cleanName(name)
	if t == "" then return end
	local data = readJson("cfg_" .. t)
	if not data then if not isAuto then notify("Config not found: " .. t) end return end
	syncVisuals = true
	for k, c in pairs(cfgControls) do
		local v = data[k]
		if v ~= nil then
			if (c.kind == "bool" and type(v) == "boolean")
				or (c.kind == "num" and type(v) == "number")
				or (c.kind == "str" and type(v) == "string")
				or (c.kind == "col" and type(v) == "table" and type(v.r) == "number") then
				c.set(v)
			end
		end
	end
	if st.hatStyle ~= "China Hat" and st.hatStyle ~= "Halo" then st.hatStyle = "China Hat" end
	if st.aura then
		st.magicCircle, st.hat = false, false
		if MagicCircleToggle then pcall(function() MagicCircleToggle:Set(false) end) end
		if HatToggle then pcall(function() HatToggle:Set(false) end) end
	end
	syncVisuals = false
	refreshUI()
	selCfg = t
	saveMeta()
	notify((isAuto and "Auto-loaded config: " or "Loaded config: ") .. t)
end

local CfgInput = SettingsTab:Input({ Title = "Config Name", Placeholder = "default", Callback = function(txt) local t = cleanName(txt) if t ~= "" then selCfg = t end end })
reg(CfgInput, "Config Name", "Enter a name for saving or loading a config")

CfgDrop = addDropdown(SettingsTab, nil, "Select Config", "Choose an existing config from the list", listCfgs(), selCfg, function(val)
	local t = cleanName(val)
	if t ~= "" then selCfg = t saveMeta() end
end)

local function refreshDrop()
	local l = listCfgs()
	pcall(function() if CfgDrop.Refresh then CfgDrop:Refresh(l) end end)
end

addButton(SettingsTab, "Save Config", "Saves current settings into the selected config", function()
	local t = cleanName(selCfg)
	if t == "" then t = "default" end
	selCfg = t
	local snap = {}
	for k, c in pairs(cfgControls) do snap[k] = c.get() end
	if writeJson("cfg_" .. t, snap) then saveMeta() refreshDrop() notify("Saved config: " .. t) end
end)

addButton(SettingsTab, "Load Config", "Loads settings from the selected config", function() applyCfg(selCfg, false) end)

addButton(SettingsTab, "Delete Config", "Deletes the selected config file", function()
	local t = cleanName(selCfg)
	if t == "" then return end
	memCfgs["cfg_" .. t] = nil
	if hasDel and hasIf then pcall(function() local p = cfgFolder .. "/cfg_" .. t .. ".json" if isfile(p) then delfile(p) end end) end
	selCfg = listCfgs()[1] or "default"
	saveMeta()
	refreshDrop()
	notify("Deleted config: " .. t)
end)

addButton(SettingsTab, "Refresh Configs", "Updates the list of saved configs", function() refreshDrop() notify("Configs refreshed") end)

addToggle(SettingsTab, nil, "Auto Load Config", "Automatically loads the selected config on startup", autoLoad, function(v) autoLoad = v saveMeta() end)

if autoLoad then task.defer(function() applyCfg(selCfg, true) end) end

-- ==========================================
-- TELEMETRY & RUNTIME LOOPS
-- ==========================================
local univId = (game.GameId and game.GameId > 0) and game.GameId or nil
task.spawn(function()
	while alive do
		if not univId and game.PlaceId and game.PlaceId > 0 then
			local ok, raw = pcall(function() return game:HttpGet("https://apis.roblox.com/universes/v1/places/" .. tostring(game.PlaceId) .. "/universe") end)
			if ok and type(raw) == "string" then
				local dOk, dec = pcall(function() return HttpService:JSONDecode(raw) end)
				if dOk and type(dec) == "table" and type(dec.universeId) == "number" then univId = dec.universeId end
			end
		end
		if univId and univId > 0 then
			local ok, raw = pcall(function() return game:HttpGet("https://games.roblox.com/v1/games?universeIds=" .. tostring(univId)) end)
			if ok and type(raw) == "string" then
				local dOk, dec = pcall(function() return HttpService:JSONDecode(raw) end)
				if dOk and type(dec) == "table" and dec.data and dec.data[1] and type(dec.data[1].playing) == "number" then
					lastOnline = tostring(dec.data[1].playing)
				end
			end
		else
			lastOnline = tostring(#Players:GetPlayers())
		end
		pcall(function() PlaceInfo:SetDesc("Online: " .. lastOnline) end)
		task.wait(10)
	end
end)

bind(RunService.Heartbeat, function()
	if alive then pcall(updateMisc) end
end)

local frames, elapsed = 0, 0
bind(RunService.RenderStepped, function(dt)
	if not alive then return end
	pcall(updateVisuals, dt)
	pcall(updateFly)

	local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
	if h then
		if st.walkSpeed ~= 16 and h.WalkSpeed ~= st.walkSpeed then h.WalkSpeed = st.walkSpeed end
		if st.jumpPower ~= 50 then h.UseJumpPower = true if h.JumpPower ~= st.jumpPower then h.JumpPower = st.jumpPower end end
	end

	frames += 1
	elapsed += dt
	if elapsed >= 0.5 then
		local fps = math.floor(frames / elapsed + 0.5)
		local ok, pV = pcall(function() return math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
		local ping = (ok and pV) or math.floor(LP:GetNetworkPing() * 1000)
		frames, elapsed = 0, 0
		pcall(function()
			ExecutorInfo:SetDesc("Executor: " .. execName)
			PlayerInfo:SetDesc(string.format("Account Age: %d days", LP.AccountAge))
			PlaceInfo:SetDesc("Online: " .. lastOnline)
			ServerInfo:SetDesc(string.format("Online: %d/%d", #Players:GetPlayers(), Players.MaxPlayers))
			PingInfo:SetDesc(string.format("Ping: %d ms", ping))
			FpsInfo:SetDesc(string.format("FPS: %d", fps))
		end)
	end
end)

if getgenv then
	getgenv().ProHubCleanup = function()
		alive = false
		stopFly()
		if charDescConn then charDescConn:Disconnect() end
		if st.fpsBoost then setFpsBoost(false) end
		if st.fixSensitivity then setFixSensitivity(false) end
		if st.pingOpt then setPingOpt(false) end
		clearAura()
		removeHat(LP.Character)
		removeMagicCircle(LP.Character)
		removeTrail(LP.Character)
		cleanupWorldTint()
		restoreNicknames()
		restoreBurnParts()
		restoreCollision()
		if st.thirdPerson then setThirdPerson(false) end
		if st.fullbright then setFullbright(false) end
		if st.noFog then setNoFog(false) end
		if st.customFov then setCustomFov(false) end
		for _, c in ipairs(conns) do if c.Connected then c:Disconnect() end end
		if EspGui and EspGui.Parent then EspGui:Destroy() end
		pcall(function() Window:Destroy() end)
	end
end

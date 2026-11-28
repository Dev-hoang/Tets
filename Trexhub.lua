local getGlobalEnv = getgenv or function()
	return _G
end

local globalEnv = getGlobalEnv()

local DEFAULT_CONFIG = {
	Team = "Pirates",
	FastTween = true,
	AutoHop = false,
	HopWhenIdle = false,
	FpsBoost = true,
	FpsCap = 60,
	RemoveSFX = true,
	BlockAcc = true,
	BlackScreen = false,
	DisableIslandLOD = false,
	["Buy Haki"] = {
		Skyjump = true,
		Buso = true,
		Soru = true,
		Observation = true,
	},
	CursedDualKatana = false,
	SoulGuitar = false,
	FarmBoneForx2EXP = true,
	WebhookEnabled = false,
	WebhookUrl = "",
	WebhookIntervalMinutes = 5,
}

local function mergeDefaultConfig(targetTable, defaultTable)
	for key, defaultValue in pairs(defaultTable) do
		if type(defaultValue) == "table" then
			if type(targetTable[key]) ~= "table" then
				targetTable[key] = {}
			end
			mergeDefaultConfig(targetTable[key], defaultValue)
		elseif targetTable[key] == nil then
			targetTable[key] = defaultValue
		end
	end
	return targetTable
end

if type(globalEnv.Config) ~= "table" and type(Config) == "table" then
	globalEnv.Config = Config
elseif type(globalEnv.Config) ~= "table" then
	globalEnv.Config = {}
end

Config = mergeDefaultConfig(globalEnv.Config, DEFAULT_CONFIG)
globalEnv.Config = Config

TweenDebounce = false

local isfolder = isfolder or function()
	return false
end
local makefolder = makefolder or function() end
local isfile = isfile or function()
	return false
end
local readfile = readfile or function()
	return ""
end
local writefile = writefile or function() end
local setfpscap = setfpscap or function() end
local firesignal = firesignal or function() end
local getconnections = getconnections or get_signal_cons or function()
	return {}
end
local hookfunction = hookfunction
local sethiddenproperty = sethiddenproperty or function() end
local setscriptable = setscriptable or function() end
local fireclickdetector = fireclickdetector or function() end
local firetouchinterest = firetouchinterest or function() end
local fireproximityprompt = fireproximityprompt
	or function(promptInstance)
		if promptInstance and promptInstance:IsA("ProximityPrompt") then
			pcall(function()
				promptInstance:InputHoldBegin()
				task.wait(math.max(promptInstance.HoldDuration or 0, 0.05))
				promptInstance:InputHoldEnd()
			end)
		end
	end
local httpRequest = request
	or http_request
	or (syn and syn.request)
	or (http and http.request)
	or (fluxus and fluxus.request)

local gethui = gethui
	or function()
		local ok, coreGui = pcall(function()
			return game:GetService("CoreGui")
		end)
		if ok and coreGui then
			return coreGui
		end
		local lp = game:GetService("Players").LocalPlayer
		return lp and lp:FindFirstChild("PlayerGui") or nil
	end

local function ensureDirectoryPath(folderPath)
	if not isfolder(folderPath) then
		pcall(makefolder, folderPath)
	end
end

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local LogService = game:GetService("LogService")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
	Players.PlayerAdded:Wait()
	LocalPlayer = Players.LocalPlayer
end
repeat
	task.wait()
until LocalPlayer:FindFirstChild("PlayerGui")

if type(globalEnv.TRexHub) == "table" and type(globalEnv.TRexHub.Cleanup) == "function" then
	pcall(globalEnv.TRexHub.Cleanup)
end

local CURRENT_SESSION_ID = HttpService:GenerateGUID(false)
local sessionConnections = {}
local sessionCleanupCallbacks = {}

local function trackSessionConnection(connection)
	if connection then
		table.insert(sessionConnections, connection)
	end
	return connection
end

local function registerCleanupCallback(callback)
	if type(callback) == "function" then
		table.insert(sessionCleanupCallbacks, callback)
	end
end

local function isSessionActive()
	return not _G.Stop and type(globalEnv.TRexHub) == "table" and globalEnv.TRexHub.SessionId == CURRENT_SESSION_ID
end

local function cleanupCurrentSession()
	for _, connection in ipairs(sessionConnections) do
		pcall(function()
			connection:Disconnect()
		end)
	end
	table.clear(sessionConnections)

	for _, callback in ipairs(sessionCleanupCallbacks) do
		pcall(callback)
	end
	table.clear(sessionCleanupCallbacks)
end

globalEnv.TRexHub = {
	Loaded = true,
	SessionId = CURRENT_SESSION_ID,
	Cleanup = cleanupCurrentSession,
}

local function findAvailableServerJobId(maxAllowedPlayers)
	if not httpRequest then
		return nil
	end
	local limitCap = tonumber(maxAllowedPlayers) or 11
	local apiUrl = string.format(
		"https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100",
		game.PlaceId
	)
	local ok, response = pcall(httpRequest, { Url = apiUrl, Method = "GET" })
	if not ok or type(response) ~= "table" or not response.Body then
		return nil
	end
	local decodedOk, decoded = pcall(HttpService.JSONDecode, HttpService, response.Body)
	if not decodedOk or type(decoded) ~= "table" or type(decoded.data) ~= "table" then
		return nil
	end
	for _, entry in ipairs(decoded.data) do
		local serverId = entry and entry.id
		local playing = tonumber(entry.playing) or 0
		local maxPlayers = tonumber(entry.maxPlayers) or 12
		if
			serverId
			and tostring(serverId) ~= tostring(game.JobId)
			and playing > 0
			and playing <= math.min(limitCap, maxPlayers - 1)
		then
			return tostring(serverId)
		end
	end
	return nil
end

Hop = function(maxAllowedPlayers)
	if not isSessionActive() then
		return
	end
	local targetJobId = findAvailableServerJobId(maxAllowedPlayers)
	if targetJobId then
		pcall(function()
			TeleportService:TeleportToPlaceInstance(game.PlaceId, targetJobId, LocalPlayer)
		end)
	else
		pcall(function()
			TeleportService:Teleport(game.PlaceId, LocalPlayer)
		end)
	end
end

_G.NR = Config.BlackScreen == true
pcall(function()
	RunService:Set3dRenderingEnabled(not _G.NR)
end)

if Config.FpsCap then
	pcall(setfpscap, Config.FpsCap)
end

if Config.RemoveSFX then
	local function muteContainerSounds(container)
		if not container then
			return
		end
		for _, descendant in ipairs(container:GetDescendants()) do
			if descendant:IsA("Sound") then
				descendant.Volume = 0
			end
		end
		trackSessionConnection(container.DescendantAdded:Connect(function(descendant)
			if descendant:IsA("Sound") then
				task.defer(function()
					pcall(function()
						descendant.Volume = 0
					end)
				end)
			end
		end))
	end

	pcall(muteContainerSounds, workspace)
	pcall(muteContainerSounds, ReplicatedStorage)
end

local function getCommFRemote()
	local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
	return remotesFolder and remotesFolder:FindFirstChild("CommF_") or nil
end

local function selectConfiguredTeam()
	local targetTeam = (Config.Team == "Marines") and "Marines" or "Pirates"
	local commF = getCommFRemote()
	if commF then
		pcall(function()
			commF:InvokeServer("SetTeam", targetTeam)
		end)
	end

	local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
	local mainGui = playerGui and (playerGui:FindFirstChild("Main (minimal)") or playerGui:FindFirstChild("Main"))
	local chooseTeam = mainGui and mainGui:FindFirstChild("ChooseTeam")
	local container = chooseTeam and chooseTeam:FindFirstChild("Container")
	local teamSlot = container and container:FindFirstChild(targetTeam)
	local buttonFrame = teamSlot and teamSlot:FindFirstChild("Frame")
	local teamButton = buttonFrame and buttonFrame:FindFirstChild("TextButton")

	if teamButton then
		for _, signalConn in ipairs(getconnections(teamButton.Activated)) do
			pcall(function()
				signalConn:Function()
			end)
		end
	end
end

if not LocalPlayer.Team then
	local waitStart = os.clock()
	repeat
		selectConfiguredTeam()
		task.wait(1)
	until LocalPlayer.Team or (os.clock() - waitStart) > 30 or not isSessionActive()
end

do
	local oldPlatform = workspace:FindFirstChild("TRexHub_WaterWalk")
		or workspace:FindFirstChild("BananaCat_WaterWalk")
		or workspace:FindFirstChild("WaterWalk")
	if oldPlatform then
		pcall(function()
			oldPlatform:Destroy()
		end)
	end

	local waterPlatform = Instance.new("Part")
	waterPlatform.Name = "TRexHub_WaterWalk"
	waterPlatform.Anchored = true
	waterPlatform.CanCollide = true
	waterPlatform.Transparency = 1
	waterPlatform.Size = Vector3.new(2048, 1, 2048)
	waterPlatform.Position = Vector3.new(0, -3.5, 0)
	waterPlatform.Parent = workspace

	registerCleanupCallback(function()
		if waterPlatform and waterPlatform.Parent then
			waterPlatform:Destroy()
		end
	end)

	task.spawn(function()
		while isSessionActive() do
			pcall(function()
				local character = LocalPlayer.Character
				local rootPart = character and character:FindFirstChild("HumanoidRootPart")
				if rootPart and waterPlatform and waterPlatform.Parent then
					local mapFolder = workspace:FindFirstChild("Map")
					local waterBasePlane = mapFolder and mapFolder:FindFirstChild("WaterBase-Plane")
					local surfaceY = waterBasePlane and (waterBasePlane.Position.Y - 9) or -3.5
					waterPlatform.Position = Vector3.new(rootPart.Position.X, surfaceY, rootPart.Position.Z)
				end
			end)
			task.wait(0.25)
		end
	end)
end

do
	local isReconnecting = false
	local lastReconnectClock = 0

	local function handleUnexpectedDisconnect(reason)
		if isReconnecting or not isSessionActive() or (os.clock() - lastReconnectClock) < 8 then
			return
		end
		isReconnecting = true
		lastReconnectClock = os.clock()

		task.spawn(function()
			warn("[T-rex hub] Phat hien ngat ket noi (" .. tostring(reason) .. ") -> Dang ket noi lai...")
			task.wait(2)
			while isSessionActive() do
				local targetJobId = findAvailableServerJobId(11)
				if targetJobId then
					pcall(function()
						TeleportService:TeleportToPlaceInstance(game.PlaceId, targetJobId, LocalPlayer)
					end)
				else
					pcall(function()
						TeleportService:Teleport(game.PlaceId, LocalPlayer)
					end)
				end
				task.wait(5)
			end
			isReconnecting = false
		end)
	end

	UnifiedReconnect = handleUnexpectedDisconnect

	pcall(function()
		local promptGui = CoreGui:FindFirstChild("RobloxPromptGui") or CoreGui:WaitForChild("RobloxPromptGui", 5)
		local promptOverlay = promptGui and promptGui:FindFirstChild("promptOverlay")
		if promptOverlay then
			trackSessionConnection(promptOverlay.ChildAdded:Connect(function(child)
				if child.Name == "ErrorPrompt" then
					handleUnexpectedDisconnect("ErrorPrompt")
				end
			end))
			if promptOverlay:FindFirstChild("ErrorPrompt") then
				handleUnexpectedDisconnect("ExistingErrorPrompt")
			end
		end
	end)

	trackSessionConnection(LogService.MessageOut:Connect(function(message, messageType)
		if messageType == Enum.MessageType.MessageError then
			local lowerMsg = string.lower(tostring(message))
			if
				string.find(lowerMsg, "disconnected", 1, true)
				or string.find(lowerMsg, "kick", 1, true)
				or string.find(lowerMsg, "teleport failed", 1, true)
				or string.find(lowerMsg, "connection attempt failed", 1, true)
			then
				handleUnexpectedDisconnect(message)
			end
		end
	end))
end

local reportThrottleMap = {}
local function Report(errorText)
	local message = tostring(errorText or "Unknown error")
	local now = os.clock()
	if reportThrottleMap[message] and (now - reportThrottleMap[message]) < 15 then
		return
	end
	reportThrottleMap[message] = now
	warn("[T-rex hub] " .. message)
end

local function formatNumberWithCommas(numberValue)
	local formatted = tostring(math.floor(tonumber(numberValue) or 0))
	while true do
		local updated, count = formatted:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		formatted = updated
		if count == 0 then
			break
		end
	end
	return formatted
end

local hasBoughtSkyjump = false
local hasBoughtBuso = false
local hasBoughtSoru = false
local hasBoughtObservation = false

local DISCORD_INVITE_URL = "https://discord.gg/fzHkYauwbG"
local OWNER_NAME = "duy mèo"
local DEV_NAME = "hoàng"

-- Tim kiem va tao hinh anh/icon Trai T-Rex trong Blox Fruits
local function resolveTRexFruitImage()
	local function extractImageFromObj(obj)
		if not obj then
			return nil
		end
		if obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
			if obj.Image and obj.Image ~= "" then
				return obj.Image
			end
		elseif obj:IsA("Decal") or obj:IsA("Texture") then
			if obj.Texture and obj.Texture ~= "" then
				return obj.Texture
			end
		elseif obj:IsA("Tool") then
			if obj.TextureId and obj.TextureId ~= "" then
				return obj.TextureId
			end
		end
		for _, desc in ipairs(obj:GetDescendants()) do
			if (desc:IsA("ImageLabel") or desc:IsA("ImageButton")) and desc.Image and desc.Image ~= "" then
				return desc.Image
			elseif (desc:IsA("Decal") or desc:IsA("Texture")) and desc.Texture and desc.Texture ~= "" then
				return desc.Texture
			end
		end
		return nil
	end

	-- 1. Quet trong ReplicatedStorage / PlayerGui de lay icon goc cua Trai T-Rex trong Blox Fruits
	for _, container in ipairs({ ReplicatedStorage, LocalPlayer:FindFirstChild("PlayerGui") }) do
		if container then
			for _, item in ipairs(container:GetDescendants()) do
				local lowerName = string.lower(item.Name)
				if string.find(lowerName, "t-rex", 1, true) or string.find(lowerName, "trex", 1, true) then
					local foundImg = extractImageFromObj(item)
					if foundImg then
						return foundImg
					end
				end
			end
		end
	end

	-- 2. Fallback Asset ID icon Trai T-Rex Blox Fruits
	return "rbxassetid://15693481884"
end

-- Hieu ung Intro khi bat script: Hien chu "T-rex hub" that dep cung hinh anh Trai T-Rex
local function playTRexStartupIntro(parentGui, trexImageId)
	local introOverlay = Instance.new("Frame")
	introOverlay.Name = "TRexIntroOverlay"
	introOverlay.Size = UDim2.new(1, 0, 1, 0)
	introOverlay.BackgroundColor3 = Color3.fromRGB(5, 12, 8)
	introOverlay.BackgroundTransparency = 0.25
	introOverlay.ZIndex = 200
	introOverlay.Parent = parentGui

	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.new(0.5, 0, 0.5, 0)
	card.Size = UDim2.new(0, 400, 0, 210)
	card.BackgroundColor3 = Color3.fromRGB(11, 24, 17)
	card.BackgroundTransparency = 0.05
	card.ZIndex = 201
	card.Parent = introOverlay

	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UDim.new(0, 24)
	cardCorner.Parent = card

	local cardStroke = Instance.new("UIStroke")
	cardStroke.Color = Color3.fromRGB(74, 222, 128)
	cardStroke.Thickness = 2
	cardStroke.Parent = card

	local cardGrad = Instance.new("UIGradient")
	cardGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(22, 54, 36)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(9, 19, 13)),
	})
	cardGrad.Rotation = 45
	cardGrad.Parent = card

	local fruitHalo = Instance.new("Frame")
	fruitHalo.AnchorPoint = Vector2.new(0.5, 0.5)
	fruitHalo.Position = UDim2.new(0.5, 0, 0, 56)
	fruitHalo.Size = UDim2.new(0, 82, 0, 82)
	fruitHalo.BackgroundColor3 = Color3.fromRGB(20, 83, 45)
	fruitHalo.BackgroundTransparency = 0.25
	fruitHalo.ZIndex = 202
	fruitHalo.Parent = card
	local haloCorner = Instance.new("UICorner")
	haloCorner.CornerRadius = UDim.new(1, 0)
	haloCorner.Parent = fruitHalo
	local haloStroke = Instance.new("UIStroke")
	haloStroke.Color = Color3.fromRGB(163, 230, 53)
	haloStroke.Thickness = 1.8
	haloStroke.Parent = fruitHalo

	local fruitImg = Instance.new("ImageLabel")
	fruitImg.AnchorPoint = Vector2.new(0.5, 0.5)
	fruitImg.Position = UDim2.new(0.5, 0, 0.5, 0)
	fruitImg.Size = UDim2.new(0, 68, 0, 68)
	fruitImg.BackgroundTransparency = 1
	fruitImg.Image = trexImageId
	fruitImg.ScaleType = Enum.ScaleType.Fit
	fruitImg.ZIndex = 203
	fruitImg.Parent = fruitHalo

	local titleLbl = Instance.new("TextLabel")
	titleLbl.AnchorPoint = Vector2.new(0.5, 0)
	titleLbl.Position = UDim2.new(0.5, 0, 0, 105)
	titleLbl.Size = UDim2.new(1, -24, 0, 38)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = Enum.Font.GothamBlack
	titleLbl.Text = "T-rex hub"
	titleLbl.TextColor3 = Color3.fromRGB(74, 222, 128)
	titleLbl.TextSize = 32
	titleLbl.ZIndex = 203
	titleLbl.Parent = card

	local titleGrad = Instance.new("UIGradient")
	titleGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(163, 230, 53)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(74, 222, 128)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(45, 212, 191)),
	})
	titleGrad.Parent = titleLbl

	local subLbl = Instance.new("TextLabel")
	subLbl.AnchorPoint = Vector2.new(0.5, 0)
	subLbl.Position = UDim2.new(0.5, 0, 0, 144)
	subLbl.Size = UDim2.new(1, -24, 0, 20)
	subLbl.BackgroundTransparency = 1
	subLbl.Font = Enum.Font.GothamBold
	subLbl.Text = "BLOX FRUITS • KAITUN EDITION • NO KEY"
	subLbl.TextColor3 = Color3.fromRGB(167, 214, 188)
	subLbl.TextSize = 11.5
	subLbl.ZIndex = 203
	subLbl.Parent = card

	local creditLbl = Instance.new("TextLabel")
	creditLbl.AnchorPoint = Vector2.new(0.5, 0)
	creditLbl.Position = UDim2.new(0.5, 0, 0, 168)
	creditLbl.Size = UDim2.new(1, -24, 0, 22)
	creditLbl.BackgroundTransparency = 1
	creditLbl.Font = Enum.Font.GothamMedium
	creditLbl.Text = "Owner: " .. OWNER_NAME .. "  •  Dev: " .. DEV_NAME
	creditLbl.TextColor3 = Color3.fromRGB(163, 230, 53)
	creditLbl.TextSize = 12
	creditLbl.ZIndex = 203
	creditLbl.Parent = card

	local scale = Instance.new("UIScale")
	scale.Scale = 0.75
	scale.Parent = card

	TweenService:Create(scale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(fruitImg, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
		Rotation = 8,
		Size = UDim2.new(0, 74, 0, 74),
	}):Play()

	task.delay(2.3, function()
		if introOverlay and introOverlay.Parent then
			TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In), { Scale = 0.85 }):Play()
			TweenService:Create(introOverlay, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(card, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(titleLbl, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
			TweenService:Create(subLbl, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
			TweenService:Create(creditLbl, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
			TweenService:Create(fruitImg, TweenInfo.new(0.3), { ImageTransparency = 1 }):Play()
			TweenService:Create(fruitHalo, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(cardStroke, TweenInfo.new(0.3), { Transparency = 1 }):Play()
			TweenService:Create(haloStroke, TweenInfo.new(0.3), { Transparency = 1 }):Play()
			task.wait(0.38)
			pcall(function()
				introOverlay:Destroy()
			end)
		end
	end)
end

local function createKaitunHUD(sessionTiming)
	sessionTiming = sessionTiming or {}
	local sessionStartUnix = tonumber(sessionTiming.StartTime) or os.time()
	local previousTotalSeconds = tonumber(sessionTiming.OldSessionTime) or 0
	local trexFruitImage = resolveTRexFruitImage()

	local HUD_ICONS = {
		ChevronDown = "rbxassetid://7733717447",
		Minus = "rbxassetid://7734000129",
		Target = "rbxassetid://7743872758",
		Shield = "rbxassetid://7734056608",
		Cpu = "rbxassetid://7733765398",
		Crown = "rbxassetid://7733765045",
		Coins = "rbxassetid://7743866529",
		Gem = "rbxassetid://7733954760",
		Swords = "rbxassetid://7743872929",
		Check = "rbxassetid://7733715400",
		Users = "rbxassetid://7743876054",
		Copy = "rbxassetid://7733765307",
	}

	-- Bang mau xanh la cay chu dao cho T-rex hub
	local THEME = {
		DashboardBg = Color3.fromRGB(8, 16, 12),
		DeckBg = Color3.fromRGB(13, 26, 19),
		CardGlow = Color3.fromRGB(20, 44, 30),
		BorderGlass = Color3.fromRGB(34, 94, 58),
		GreenPrimary = Color3.fromRGB(34, 197, 94),
		GreenBright = Color3.fromRGB(74, 222, 128),
		GreenDark = Color3.fromRGB(20, 83, 45),
		GreenMint = Color3.fromRGB(110, 231, 183),
		GreenLime = Color3.fromRGB(163, 230, 53),
		GreenTeal = Color3.fromRGB(45, 212, 191),
		GreenEmerald = Color3.fromRGB(16, 185, 129),
		ErrorRed = Color3.fromRGB(248, 113, 113),
		TextPure = Color3.fromRGB(236, 253, 245),
		TextSub = Color3.fromRGB(167, 214, 188),
		FontTitle = Enum.Font.GothamBold,
		FontBody = Enum.Font.GothamMedium,
		FontNumbers = Enum.Font.GothamBlack,
		Quick = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		SpringBouncy = TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		SpringExpand = TweenInfo.new(0.38, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		SpringCollapse = TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.In),
	}

	local uiContainer = gethui() or CoreGui
	for _, child in ipairs(uiContainer:GetChildren()) do
		if child.Name == "TRexHubKaitunUI" or child.Name == "BananaCatKaitunUI" then
			pcall(function()
				child:Destroy()
			end)
		end
	end
	for _, effect in ipairs(Lighting:GetChildren()) do
		if effect.Name == "TRexHubKaitunBlur" or effect.Name == "BananaCatKaitunBlur" then
			pcall(function()
				effect:Destroy()
			end)
		end
	end

	local activeTweens = {}
	local function playUiTween(instance, properties, tweenInfo)
		if not instance then
			return nil
		end
		if activeTweens[instance] then
			pcall(function()
				activeTweens[instance]:Cancel()
			end)
		end
		local tween = TweenService:Create(instance, tweenInfo or THEME.Quick, properties)
		activeTweens[instance] = tween
		tween:Play()
		return tween
	end

	local function cancelUiTween(instance)
		if instance and activeTweens[instance] then
			pcall(function()
				activeTweens[instance]:Cancel()
			end)
			activeTweens[instance] = nil
		end
	end

	local uiState = {
		IsOpen = true,
		CurrentIslandTask = "Đang farm cấp độ • Sẵn sàng",
		CurrentIslandSub = "Hoàn thành: Khởi động hệ thống Kaitun",
		IslandTransitionId = 0,
		LastIslandTransitionAt = 0,
		Labels = {},
	}

	local function bindTweenOnce(tween, expectedTransitionId, callback)
		if not tween or type(callback) ~= "function" then
			return
		end
		tween.Completed:Once(function()
			if expectedTransitionId and uiState.IslandTransitionId ~= expectedTransitionId then
				return
			end
			callback()
		end)
	end

	local function createUiElement(className, properties)
		local instance = Instance.new(className)
		local childList = {}
		local targetParent = nil
		for key, value in pairs(properties or {}) do
			if type(key) == "number" then
				table.insert(childList, value)
			elseif key == "Parent" then
				targetParent = value
			else
				instance[key] = value
			end
		end
		for _, child in ipairs(childList) do
			if typeof(child) == "Instance" then
				child.Parent = instance
			end
		end
		if targetParent then
			instance.Parent = targetParent
		end
		return instance
	end

	local isCompactMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local currentCamera = workspace.CurrentCamera

	local screenGui = createUiElement("ScreenGui", {
		Name = "TRexHubKaitunUI",
		Parent = uiContainer,
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})

	local blurEffect = createUiElement("BlurEffect", {
		Name = "TRexHubKaitunBlur",
		Parent = Lighting,
		Size = 18,
	})

	registerCleanupCallback(function()
		if screenGui and screenGui.Parent then
			screenGui:Destroy()
		end
		if blurEffect and blurEffect.Parent then
			blurEffect:Destroy()
		end
	end)

	-- Hien Intro T-rex hub + Trai T-rex khi bat script
	playTRexStartupIntro(screenGui, trexFruitImage)

	-- =========================================================================
	-- DYNAMIC ISLAND (GIAO DIEN BINH THUONG DEP MAT - HIEN DANG LAM GI & DA LAM GI)
	-- =========================================================================
	local islandWidth = isCompactMobile and 340 or 440
	local islandHeight = isCompactMobile and 48 or 54
	local islandTopOffset = isCompactMobile and 34 or 40
	local islandDefaultSize = UDim2.fromOffset(islandWidth, islandHeight)
	local islandAnchorPos = UDim2.new(0.5, 0, 0, islandTopOffset)
	local dashboardCenterPos = UDim2.new(0.5, 0, 0.52, 0)

	local dynamicIslandButton = createUiElement("TextButton", {
		Name = "DynamicIsland",
		Parent = screenGui,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = islandAnchorPos,
		Size = islandDefaultSize,
		BackgroundColor3 = THEME.DashboardBg,
		BackgroundTransparency = 0.06,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 90,
		createUiElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
	})

	local islandBorderGradient = createUiElement("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, THEME.GreenBright),
			ColorSequenceKeypoint.new(0.5, THEME.GreenLime),
			ColorSequenceKeypoint.new(1, THEME.GreenTeal),
		}),
		Rotation = 45,
	})

	createUiElement("UIStroke", {
		Parent = dynamicIslandButton,
		Color = Color3.new(1, 1, 1),
		Thickness = 1.6,
		Transparency = 0.15,
		islandBorderGradient,
	})

	-- Icon Trai T-Rex ngay tren Dynamic Island
	local islandFruitBadge = createUiElement("Frame", {
		Parent = dynamicIslandButton,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0),
		Size = UDim2.new(0, 36, 0, 36),
		BackgroundColor3 = THEME.GreenDark,
		BackgroundTransparency = 0.25,
		ZIndex = 91,
		createUiElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
		createUiElement("UIStroke", { Color = THEME.GreenLime, Thickness = 1.2, Transparency = 0.2 }),
	})

	createUiElement("ImageLabel", {
		Parent = islandFruitBadge,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 28, 0, 28),
		BackgroundTransparency = 1,
		Image = trexFruitImage,
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 92,
	})

	local statusPulseRing = createUiElement("Frame", {
		Parent = dynamicIslandButton,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 54, 0, 16),
		Size = UDim2.new(0, 8, 0, 8),
		BackgroundColor3 = THEME.GreenBright,
		BackgroundTransparency = 1,
		ZIndex = 91,
		createUiElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
	})

	local statusDot = createUiElement("Frame", {
		Parent = dynamicIslandButton,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 54, 0, 16),
		Size = UDim2.new(0, 8, 0, 8),
		BackgroundColor3 = THEME.GreenBright,
		ZIndex = 92,
		createUiElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
	})

	local compactTaskClip = createUiElement("Frame", {
		Parent = dynamicIslandButton,
		Position = UDim2.new(0, 64, 0, 4),
		Size = UDim2.new(1, -104, 1, -8),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 91,
	})

	local compactTaskLabel = createUiElement("TextLabel", {
		Name = "CompactTaskLabel",
		Parent = compactTaskClip,
		Position = UDim2.new(0, 0, 0, 1),
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
		Font = THEME.FontTitle,
		Text = "T-rex hub • Đang farm cấp độ...",
		TextColor3 = THEME.TextPure,
		TextSize = isCompactMobile and 11.5 or 12.5,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 92,
	})

	local compactDoneLabel = createUiElement("TextLabel", {
		Name = "CompactDoneLabel",
		Parent = compactTaskClip,
		Position = UDim2.new(0, 0, 0, 22),
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundTransparency = 1,
		Font = THEME.FontBody,
		Text = "Đã xong: 0 Melee • 0 Vật phẩm hiếm",
		TextColor3 = THEME.GreenMint,
		TextSize = isCompactMobile and 10 or 11,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 92,
	})

	local islandChevronIcon = createUiElement("ImageLabel", {
		Parent = dynamicIslandButton,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.new(0, 16, 0, 16),
		BackgroundTransparency = 1,
		Image = HUD_ICONS.ChevronDown,
		ImageColor3 = THEME.GreenBright,
		Rotation = 180,
		ZIndex = 92,
	})

	local function pulseStatusIndicator(accentColor)
		statusPulseRing.BackgroundColor3 = accentColor or statusDot.BackgroundColor3
		statusPulseRing.Size = UDim2.new(0, 8, 0, 8)
		statusPulseRing.BackgroundTransparency = 0.3
		playUiTween(
			statusPulseRing,
			{ Size = UDim2.new(0, 24, 0, 24), BackgroundTransparency = 1 },
			TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		)
	end

	local function sweepIslandGradient()
		islandBorderGradient.Rotation = 45
		playUiTween(
			islandBorderGradient,
			{ Rotation = 225 },
			TweenInfo.new(0.6, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		)
	end

	local function updateDynamicIslandText(doingText, doneText, accentColor)
		local formattedDoing = tostring(doingText or "Đang hoạt động")
		local formattedDone = tostring(doneText or uiState.CurrentIslandSub)

		compactDoneLabel.Text = formattedDone
		uiState.CurrentIslandSub = formattedDone

		if uiState.CurrentIslandTask == formattedDoing then
			return
		end

		uiState.CurrentIslandTask = formattedDoing
		uiState.IslandTransitionId += 1
		local transitionId = uiState.IslandTransitionId
		local now = os.clock()
		local isRapidUpdate = (uiState.LastIslandTransitionAt > 0) and ((now - uiState.LastIslandTransitionAt) < 0.65)
		uiState.LastIslandTransitionAt = now

		if isRapidUpdate then
			cancelUiTween(compactTaskLabel)
			cancelUiTween(dynamicIslandButton)
			cancelUiTween(statusDot)
			compactTaskLabel.Text = formattedDoing
			compactTaskLabel.Position = UDim2.new(0, 0, 0, 1)
			compactTaskLabel.TextTransparency = 0
			dynamicIslandButton.Size = islandDefaultSize
			statusDot.Size = UDim2.new(0, 8, 0, 8)
			statusDot.BackgroundColor3 = accentColor or THEME.GreenBright
			return
		end

		bindTweenOnce(
			playUiTween(compactTaskLabel, { Position = UDim2.new(0, 0, 0, -16), TextTransparency = 1 }, THEME.Quick),
			transitionId,
			function()
				compactTaskLabel.Text = formattedDoing
				compactTaskLabel.Position = UDim2.new(0, 0, 0, 16)
				playUiTween(
					compactTaskLabel,
					{ Position = UDim2.new(0, 0, 0, 1), TextTransparency = 0 },
					THEME.SpringBouncy
				)
			end
		)

		bindTweenOnce(
			playUiTween(
				dynamicIslandButton,
				{ Size = UDim2.fromOffset(islandWidth + 20, islandHeight - 3) },
				TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			),
			transitionId,
			function()
				bindTweenOnce(
					playUiTween(
						dynamicIslandButton,
						{ Size = UDim2.fromOffset(islandWidth - 4, islandHeight + 3) },
						TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
					),
					transitionId,
					function()
						playUiTween(dynamicIslandButton, { Size = islandDefaultSize }, THEME.SpringBouncy)
					end
				)
			end
		)

		pulseStatusIndicator(accentColor)
		sweepIslandGradient()

		if accentColor then
			bindTweenOnce(
				playUiTween(statusDot, { BackgroundColor3 = accentColor, Size = UDim2.new(0, 11, 0, 11) }, THEME.Quick),
				transitionId,
				function()
					playUiTween(statusDot, { Size = UDim2.new(0, 8, 0, 8) }, THEME.SpringBouncy)
				end
			)
		end
	end

	-- =========================================================================
	-- DASHBOARD CHINH (HIEN NGUOI CHOI, T-REX HUB, TRAI T-REX, TIEN TRINH & BANG OWNER/DEV/DISCORD)
	-- =========================================================================
	local dashboardFrame = createUiElement("Frame", {
		Name = "Dashboard",
		Parent = screenGui,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = dashboardCenterPos,
		Size = UDim2.new(0, 620, 0, 535),
		BackgroundColor3 = THEME.DashboardBg,
		BackgroundTransparency = 0.1,
		ClipsDescendants = true,
		Visible = true,
		ZIndex = 50,
	})

	local dashboardScale = createUiElement("UIScale", { Parent = dashboardFrame, Scale = 1 })
	local function refreshViewportScale()
		local viewport = (currentCamera and currentCamera.ViewportSize) or Vector2.new(1280, 720)
		if isCompactMobile or viewport.X < 760 or viewport.Y < 600 then
			dashboardScale.Scale = math.clamp(math.min(viewport.X / 690, viewport.Y / 605), 0.55, 0.84)
		else
			dashboardScale.Scale = 1
		end
	end

	if currentCamera then
		trackSessionConnection(currentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(refreshViewportScale))
		refreshViewportScale()
	end

	local dashboardCorner = createUiElement("UICorner", {
		Parent = dashboardFrame,
		CornerRadius = UDim.new(0, 24),
	})

	createUiElement("UIStroke", {
		Parent = dashboardFrame,
		Color = Color3.new(1, 1, 1),
		Thickness = 1.6,
		Transparency = 0.15,
		createUiElement("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, THEME.GreenBright),
				ColorSequenceKeypoint.new(0.5, THEME.GreenLime),
				ColorSequenceKeypoint.new(1, THEME.BorderGlass),
			}),
			Rotation = 45,
		}),
	})

	local glassReflectionFrame = createUiElement("Frame", {
		Parent = dashboardFrame,
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.93,
		BorderSizePixel = 0,
		ZIndex = 50,
		createUiElement("UICorner", { CornerRadius = UDim.new(0, 24) }),
		createUiElement("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, THEME.GreenMint),
				ColorSequenceKeypoint.new(0.25, THEME.GreenBright),
				ColorSequenceKeypoint.new(1, THEME.DashboardBg),
			}),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.8),
				NumberSequenceKeypoint.new(0.35, 0.92),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Rotation = 65,
		}),
	})

	local innerRimFrame = createUiElement("Frame", {
		Parent = dashboardFrame,
		Position = UDim2.new(0, 1, 0, 1),
		Size = UDim2.new(1, -2, 1, -2),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 50,
		createUiElement("UICorner", { CornerRadius = UDim.new(0, 23) }),
		createUiElement("UIStroke", {
			Color = Color3.new(1, 1, 1),
			Thickness = 1,
			Transparency = 0.75,
			createUiElement("UIGradient", {
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, THEME.GreenBright),
					ColorSequenceKeypoint.new(0.4, THEME.GreenPrimary),
					ColorSequenceKeypoint.new(1, THEME.GreenDark),
				}),
				Rotation = 90,
			}),
		}),
	})

	-- Header Bar voi Icon Trai T-Rex & Chu T-rex hub
	local headerBar = createUiElement("Frame", {
		Parent = dashboardFrame,
		Size = UDim2.new(1, 0, 0, 52),
		BackgroundColor3 = THEME.DeckBg,
		BackgroundTransparency = 0.35,
		ZIndex = 52,
		createUiElement("UICorner", { CornerRadius = UDim.new(0, 24) }),
		createUiElement("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, THEME.CardGlow),
				ColorSequenceKeypoint.new(1, THEME.DeckBg),
			}),
			Rotation = 90,
		}),
	})

	local headerFruitHolder = createUiElement("Frame", {
		Parent = headerBar,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 14, 0.5, 0),
		Size = UDim2.new(0, 36, 0, 36),
		BackgroundColor3 = THEME.GreenDark,
		BackgroundTransparency = 0.2,
		ZIndex = 53,
		createUiElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
		createUiElement("UIStroke", { Color = THEME.GreenLime, Thickness = 1.3 }),
	})

	createUiElement("ImageLabel", {
		Parent = headerFruitHolder,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 28, 0, 28),
		BackgroundTransparency = 1,
		Image = trexFruitImage,
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 54,
	})

	createUiElement("TextLabel", {
		Parent = headerBar,
		Position = UDim2.new(0, 58, 0, 0),
		Size = UDim2.new(0, 160, 1, 0),
		BackgroundTransparency = 1,
		Font = THEME.FontNumbers,
		Text = "T-rex hub",
		TextColor3 = THEME.GreenBright,
		TextSize = 21,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 53,
		createUiElement("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, THEME.GreenLime),
				ColorSequenceKeypoint.new(0.5, THEME.GreenBright),
				ColorSequenceKeypoint.new(1, THEME.GreenTeal),
			}),
		}),
	})

	createUiElement("Frame", {
		Parent = headerBar,
		Position = UDim2.new(0, 175, 0.5, -11),
		Size = UDim2.new(0, 128, 0, 22),
		BackgroundColor3 = THEME.GreenDark,
		BackgroundTransparency = 0.25,
		ZIndex = 53,
		createUiElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
		createUiElement("UIStroke", { Color = THEME.GreenBright, Thickness = 1, Transparency = 0.3 }),
		createUiElement("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 9, 0.5, 0),
			Size = UDim2.new(0, 6, 0, 6),
			BackgroundColor3 = THEME.GreenLime,
			BorderSizePixel = 0,
			ZIndex = 54,
			createUiElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
		}),
		createUiElement("TextLabel", {
			Position = UDim2.new(0, 20, 0, 0),
			Size = UDim2.new(1, -24, 1, 0),
			BackgroundTransparency = 1,
			Font = THEME.FontTitle,
			Text = "KAITUN • NO KEY",
			TextColor3 = THEME.GreenBright,
			TextSize = 10.5,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 54,
		}),
	})

	local minimizeButton = createUiElement("TextButton", {
		Parent = headerBar,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.new(0, 30, 0, 30),
		BackgroundColor3 = THEME.DeckBg,
		BackgroundTransparency = 0.25,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 54,
		createUiElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
		createUiElement("UIStroke", { Color = THEME.BorderGlass, Thickness = 1, Transparency = 0.35 }),
		createUiElement("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.new(0, 14, 0, 14),
			BackgroundTransparency = 1,
			Image = HUD_ICONS.Minus,
			ImageColor3 = THEME.TextPure,
			ZIndex = 55,
		}),
	})

	minimizeButton.MouseEnter:Connect(function()
		playUiTween(minimizeButton, { BackgroundColor3 = THEME.GreenDark }, THEME.Quick)
	end)
	minimizeButton.MouseLeave:Connect(function()
		playUiTween(minimizeButton, { BackgroundColor3 = THEME.DeckBg }, THEME.Quick)
	end)

	local isDraggingWindow = false
	local latestDragInput = nil
	local dragOriginPointer = nil
	local dragOriginPosition = nil

	headerBar.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			isDraggingWindow = true
			dragOriginPointer = input.Position
			dragOriginPosition = dashboardFrame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					isDraggingWindow = false
				end
			end)
		end
	end)

	headerBar.InputChanged:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch
		then
			latestDragInput = input
		end
	end)

	trackSessionConnection(UserInputService.InputChanged:Connect(function(input)
		if input == latestDragInput and isDraggingWindow and uiState.IsOpen then
			local delta = input.Position - dragOriginPointer
			dashboardFrame.Position = UDim2.new(
				dragOriginPosition.X.Scale,
				dragOriginPosition.X.Offset + delta.X,
				dragOriginPosition.Y.Scale,
				dragOriginPosition.Y.Offset + delta.Y
			)
		end
	end))

	local function createGlassCard(parentInstance, position, size, accentColor)
		return createUiElement("Frame", {
			Parent = parentInstance,
			Position = position,
			Size = size,
			BackgroundColor3 = THEME.DeckBg,
			BackgroundTransparency = 0.4,
			ZIndex = 52,
			createUiElement("UICorner", { CornerRadius = UDim.new(0, 12) }),
			createUiElement("UIStroke", {
				Name = "Stroke",
				Color = Color3.new(1, 1, 1),
				Thickness = 1.1,
				Transparency = 0.32,
				createUiElement("UIGradient", {
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, accentColor),
						ColorSequenceKeypoint.new(1, THEME.BorderGlass),
					}),
					Rotation = 45,
				}),
			}),
			createUiElement("UIGradient", {
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, THEME.CardGlow),
					ColorSequenceKeypoint.new(1, THEME.DeckBg),
				}),
				Rotation = 90,
			}),
		})
	end

	-- The Thong Tin Nguoi Choi
	local profileCard =
		createGlassCard(dashboardFrame, UDim2.new(0, 14, 0, 58), UDim2.new(1, -28, 0, 44), THEME.GreenPrimary)
	createUiElement("ImageLabel", {
		Parent = profileCard,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0),
		Size = UDim2.new(0, 32, 0, 32),
		BackgroundTransparency = 1,
		Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=150&h=150",
		ZIndex = 53,
		createUiElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
		createUiElement("UIStroke", { Color = THEME.GreenBright, Thickness = 1.2, Transparency = 0.25 }),
	})
	createUiElement("TextLabel", {
		Parent = profileCard,
		Position = UDim2.new(0, 48, 0, 4),
		Size = UDim2.new(0, 270, 0, 18),
		BackgroundTransparency = 1,
		Font = THEME.FontTitle,
		Text = string.format("%s (@%s)", tostring(LocalPlayer.DisplayName), tostring(LocalPlayer.Name)),
		TextColor3 = THEME.TextPure,
		TextSize = 13.5,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 53,
	})
	local playerSubInfoLabel = createUiElement("TextLabel", {
		Parent = profileCard,
		Position = UDim2.new(0, 48, 0, 22),
		Size = UDim2.new(0, 270, 0, 16),
		BackgroundTransparency = 1,
		Font = THEME.FontBody,
		Text = "Phe: " .. tostring(LocalPlayer.Team and LocalPlayer.Team.Name or Config.Team) .. " • Trái đang dùng: Đang kiểm tra...",
		TextColor3 = THEME.GreenMint,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 53,
	})
	local uptimeLabel = createUiElement("TextLabel", {
		Parent = profileCard,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.new(0, 240, 1, 0),
		BackgroundTransparency = 1,
		Font = THEME.FontBody,
		Text = "Phiên: 0s | Tổng: 0s",
		TextColor3 = THEME.GreenBright,
		TextSize = 11.5,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 53,
	})

	-- The Nhiem Vu Dang Farm (Ben trai)
	local missionCard =
		createGlassCard(dashboardFrame, UDim2.new(0, 14, 0, 108), UDim2.new(0, 365, 0, 126), THEME.GreenBright)
	createUiElement("Frame", {
		Parent = missionCard,
		Position = UDim2.new(0, 12, 0, 10),
		Size = UDim2.new(0, 165, 0, 20),
		BackgroundColor3 = THEME.GreenDark,
		BackgroundTransparency = 0.25,
		ZIndex = 53,
		createUiElement("UICorner", { CornerRadius = UDim.new(1, 0) }),
		createUiElement("UIStroke", { Color = THEME.GreenBright, Thickness = 1, Transparency = 0.35 }),
		createUiElement("ImageLabel", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 8, 0.5, 0),
			Size = UDim2.new(0, 12, 0, 12),
			BackgroundTransparency = 1,
			Image = HUD_ICONS.Target,
			ImageColor3 = THEME.GreenBright,
			ZIndex = 54,
		}),
		createUiElement("TextLabel", {
			Position = UDim2.new(0, 24, 0, 0),
			Size = UDim2.new(1, -26, 1, 0),
			BackgroundTransparency = 1,
			Font = THEME.FontTitle,
			Text = "ĐANG FARM / NHIỆM VỤ",
			TextColor3 = THEME.GreenBright,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 54,
		}),
	})

	local mainTaskLabel = createUiElement("TextLabel", {
		Parent = missionCard,
		Position = UDim2.new(0, 12, 0, 36),
		Size = UDim2.new(1, -24, 0, 82),
		BackgroundTransparency = 1,
		Font = THEME.FontBody,
		Text = "Đang khởi tạo T-rex hub Kaitun...",
		TextColor3 = THEME.TextPure,
		TextSize = 13.5,
		TextWrapped = true,
		RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 53,
	})

	-- Cot Phai: Nhiem vu phu + Trang thai he thong
	local rightColumn = createUiElement("Frame", {
		Parent = dashboardFrame,
		Position = UDim2.new(0, 387, 0, 108),
		Size = UDim2.new(0, 219, 0, 126),
		BackgroundTransparency = 1,
		ZIndex = 52,
	})

	local sideTaskCard = createGlassCard(rightColumn, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 59), THEME.GreenTeal)
	createUiElement("ImageLabel", {
		Parent = sideTaskCard,
		Position = UDim2.new(0, 10, 0, 7),
		Size = UDim2.new(0, 13, 0, 13),
		BackgroundTransparency = 1,
		Image = HUD_ICONS.Shield,
		ImageColor3 = THEME.GreenTeal,
		ZIndex = 53,
	})
	createUiElement("TextLabel", {
		Parent = sideTaskCard,
		Position = UDim2.new(0, 28, 0, 6),
		Size = UDim2.new(1, -38, 0, 14),
		BackgroundTransparency = 1,
		Font = THEME.FontTitle,
		Text = "NHIỆM VỤ PHỤ",
		TextColor3 = THEME.GreenTeal,
		TextSize = 10.5,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 53,
	})
	local sideTaskLabel = createUiElement("TextLabel", {
		Parent = sideTaskCard,
		Position = UDim2.new(0, 10, 0, 23),
		Size = UDim2.new(1, -20, 0, 32),
		BackgroundTransparency = 1,
		Font = THEME.FontBody,
		Text = "Không có",
		TextColor3 = THEME.TextSub,
		TextSize = 12,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 53,
	})

	local engineControllerCard =
		createGlassCard(rightColumn, UDim2.new(0, 0, 0, 67), UDim2.new(1, 0, 0, 59), THEME.GreenPrimary)
	createUiElement("ImageLabel", {
		Parent = engineControllerCard,
		Position = UDim2.new(0, 10, 0, 7),
		Size = UDim2.new(0, 13, 0, 13),
		BackgroundTransparency = 1,
		Image = HUD_ICONS.Cpu,
		ImageColor3 = THEME.GreenPrimary,
		ZIndex = 53,
	})
	createUiElement("TextLabel", {
		Parent = engineControllerCard,
		Position = UDim2.new(0, 28, 0, 6),
		Size = UDim2.new(1, -38, 0, 14),
		BackgroundTransparency = 1,
		Font = THEME.FontTitle,
		Text = "TRẠNG THÁI HỆ THỐNG",
		TextColor3 = THEME.GreenPrimary,
		TextSize = 10.5,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 53,
	})
	local debugLineLabel = createUiElement("TextLabel", {
		Parent = engineControllerCard,
		Position = UDim2.new(0, 10, 0, 23),
		Size = UDim2.new(1, -20, 0, 32),
		BackgroundTransparency = 1,
		Font = THEME.FontBody,
		Text = "Hoạt động ổn định",
		TextColor3 = THEME.TextSub,
		TextSize = 12,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 53,
	})

	-- Hang Chi So Nguoi Choi: Level, Beli, Fragments
	local currenciesRow = createUiElement("Frame", {
		Parent = dashboardFrame,
		Position = UDim2.new(0, 14, 0, 240),
		Size = UDim2.new(1, -28, 0, 60),
		BackgroundTransparency = 1,
		ZIndex = 52,
	})

	local function createMetricCard(xPos, accentColor, iconAsset, titleText, initialText)
		local card = createGlassCard(currenciesRow, UDim2.new(0, xPos, 0, 0), UDim2.new(0, 188, 1, 0), accentColor)
		createUiElement("ImageLabel", {
			Parent = card,
			Position = UDim2.new(0, 10, 0, 7),
			Size = UDim2.new(0, 13, 0, 13),
			BackgroundTransparency = 1,
			Image = iconAsset,
			ImageColor3 = accentColor,
			ZIndex = 53,
		})
		createUiElement("TextLabel", {
			Parent = card,
			Position = UDim2.new(0, 28, 0, 7),
			Size = UDim2.new(1, -38, 0, 14),
			BackgroundTransparency = 1,
			Font = THEME.FontTitle,
			Text = titleText,
			TextColor3 = accentColor,
			TextSize = 10.5,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 53,
		})
		return createUiElement("TextLabel", {
			Parent = card,
			Position = UDim2.new(0, 12, 0, 23),
			Size = UDim2.new(1, -24, 0, 30),
			BackgroundTransparency = 1,
			Font = THEME.FontNumbers,
			Text = initialText,
			TextColor3 = THEME.TextPure,
			TextSize = 17.5,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 53,
		})
	end

	local levelLabel = createMetricCard(0, THEME.GreenBright, HUD_ICONS.Crown, "CẤP ĐỘ (LEVEL)", "0")
	local beliLabel = createMetricCard(202, THEME.GreenLime, HUD_ICONS.Coins, "TIỀN BELI", "$ 0")
	local fragmentsLabel = createMetricCard(404, THEME.GreenMint, HUD_ICONS.Gem, "ĐIỂM F (FRAGMENTS)", "0")

	-- The Tien Trinh Kaitun: Script Da Lam Duoc Gi
	local arsenalCard =
		createGlassCard(dashboardFrame, UDim2.new(0, 14, 0, 306), UDim2.new(1, -28, 0, 136), THEME.GreenEmerald)
	createUiElement("ImageLabel", {
		Parent = arsenalCard,
		Position = UDim2.new(0, 12, 0, 8),
		Size = UDim2.new(0, 14, 0, 14),
		BackgroundTransparency = 1,
		Image = HUD_ICONS.Check,
		ImageColor3 = THEME.GreenEmerald,
		ZIndex = 53,
	})
	createUiElement("TextLabel", {
		Parent = arsenalCard,
		Position = UDim2.new(0, 32, 0, 8),
		Size = UDim2.new(1, -44, 0, 14),
		BackgroundTransparency = 1,
		Font = THEME.FontTitle,
		Text = "TIẾN TRÌNH KAITUN • SCRIPT ĐÃ LÀM ĐƯỢC GÌ",
		TextColor3 = THEME.GreenEmerald,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 53,
	})
	local arsenalLabel = createUiElement("TextLabel", {
		Parent = arsenalCard,
		Position = UDim2.new(0, 14, 0, 27),
		Size = UDim2.new(1, -28, 0, 102),
		BackgroundTransparency = 1,
		Font = THEME.FontBody,
		Text = "Đang quét dữ liệu Võ thuật, Kiếm/Súng & Haki đã mở khóa...",
		TextColor3 = THEME.TextPure,
		TextSize = 13,
		TextWrapped = true,
		RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 53,
	})

	-- =========================================================================
	-- BANG NGUOI SO HUU (OWNER: DUY MEO • DEV: HOANG • LINK DISCORD)
	-- =========================================================================
	local ownerCard =
		createGlassCard(dashboardFrame, UDim2.new(0, 14, 0, 448), UDim2.new(1, -28, 0, 74), THEME.GreenLime)
	createUiElement("ImageLabel", {
		Parent = ownerCard,
		Position = UDim2.new(0, 12, 0, 8),
		Size = UDim2.new(0, 14, 0, 14),
		BackgroundTransparency = 1,
		Image = HUD_ICONS.Users,
		ImageColor3 = THEME.GreenLime,
		ZIndex = 53,
	})
	createUiElement("TextLabel", {
		Parent = ownerCard,
		Position = UDim2.new(0, 32, 0, 8),
		Size = UDim2.new(0, 220, 0, 14),
		BackgroundTransparency = 1,
		Font = THEME.FontTitle,
		Text = "BẢNG NGƯỜI SỞ HỮU • T-REX HUB",
		TextColor3 = THEME.GreenLime,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 53,
	})

	createUiElement("TextLabel", {
		Parent = ownerCard,
		Position = UDim2.new(0, 14, 0, 25),
		Size = UDim2.new(0, 360, 0, 20),
		BackgroundTransparency = 1,
		Font = THEME.FontTitle,
		Text = "Owner: " .. OWNER_NAME .. "   |   Dev: " .. DEV_NAME,
		TextColor3 = THEME.TextPure,
		TextSize = 13.5,
		RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 53,
	})

	local discordLinkLabel = createUiElement("TextLabel", {
		Parent = ownerCard,
		Position = UDim2.new(0, 14, 0, 46),
		Size = UDim2.new(0, 385, 0, 20),
		BackgroundTransparency = 1,
		Font = THEME.FontBody,
		Text = "Discord Server: " .. DISCORD_INVITE_URL,
		TextColor3 = THEME.GreenBright,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 53,
	})

	local copyDiscordBtn = createUiElement("TextButton", {
		Parent = ownerCard,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.new(0, 152, 0, 34),
		BackgroundColor3 = THEME.GreenDark,
		BackgroundTransparency = 0.2,
		Text = "  Copy Link Discord",
		Font = THEME.FontTitle,
		TextColor3 = THEME.GreenBright,
		TextSize = 12,
		AutoButtonColor = false,
		ZIndex = 54,
		createUiElement("UICorner", { CornerRadius = UDim.new(0, 10) }),
		createUiElement("UIStroke", { Color = THEME.GreenBright, Thickness = 1.2, Transparency = 0.25 }),
	})

	copyDiscordBtn.MouseEnter:Connect(function()
		playUiTween(copyDiscordBtn, { BackgroundColor3 = THEME.GreenPrimary, TextColor3 = THEME.DashboardBg }, THEME.Quick)
	end)
	copyDiscordBtn.MouseLeave:Connect(function()
		playUiTween(copyDiscordBtn, { BackgroundColor3 = THEME.GreenDark, TextColor3 = THEME.GreenBright }, THEME.Quick)
	end)
	copyDiscordBtn.MouseButton1Click:Connect(function()
		pcall(function()
			if setclipboard then
				setclipboard(DISCORD_INVITE_URL)
			elseif toclipboard then
				toclipboard(DISCORD_INVITE_URL)
			end
		end)
		copyDiscordBtn.Text = "✓ Đã Copy Discord!"
		discordLinkLabel.Text = "Discord Server: " .. DISCORD_INVITE_URL .. " (Đã sao chép)"
		task.delay(2, function()
			if copyDiscordBtn and copyDiscordBtn.Parent then
				copyDiscordBtn.Text = "  Copy Link Discord"
			end
			if discordLinkLabel and discordLinkLabel.Parent then
				discordLinkLabel.Text = "Discord Server: " .. DISCORD_INVITE_URL
			end
		end)
	end)

	for _, card in ipairs({ missionCard, sideTaskCard, engineControllerCard, arsenalCard, ownerCard }) do
		card.MouseEnter:Connect(function()
			playUiTween(card, { BackgroundTransparency = 0.24 }, THEME.Quick)
		end)
		card.MouseLeave:Connect(function()
			playUiTween(card, { BackgroundTransparency = 0.4 }, THEME.Quick)
		end)
	end

	uiState.Labels.Task1 = { Lbl = mainTaskLabel, Card = missionCard }
	uiState.Labels.MainTextLabel = uiState.Labels.Task1
	uiState.Labels.Task2 = { Lbl = sideTaskLabel, Card = sideTaskCard }
	uiState.Labels.DebugLine = { Lbl = debugLineLabel, Card = engineControllerCard }
	uiState.Labels.Currencies = { Lbl = levelLabel, Card = currenciesRow }
	uiState.Labels.Melees = { Lbl = arsenalLabel, Card = arsenalCard }
	uiState.Labels.LiveTime = { Lbl = uptimeLabel, Card = profileCard }

	local function setDashboardOpen(shouldOpen)
		uiState.IsOpen = shouldOpen
		if shouldOpen then
			dashboardFrame.Visible = true
			dashboardFrame.Position = islandAnchorPos
			dashboardFrame.Size = islandDefaultSize
			dashboardFrame.BackgroundTransparency = 0.1
			dashboardCorner.CornerRadius = UDim.new(1, 0)
			glassReflectionFrame.UICorner.CornerRadius = UDim.new(1, 0)
			innerRimFrame.UICorner.CornerRadius = UDim.new(1, 0)

			playUiTween(islandChevronIcon, { Rotation = 180 }, THEME.SpringBouncy)
			pulseStatusIndicator(THEME.GreenBright)
			sweepIslandGradient()
			playUiTween(
				dashboardFrame,
				{ Position = dashboardCenterPos, Size = UDim2.new(0, 620, 0, 535) },
				THEME.SpringExpand
			)
			playUiTween(dashboardCorner, { CornerRadius = UDim.new(0, 24) }, THEME.SpringExpand)
			playUiTween(glassReflectionFrame.UICorner, { CornerRadius = UDim.new(0, 24) }, THEME.SpringExpand)
			playUiTween(innerRimFrame.UICorner, { CornerRadius = UDim.new(0, 23) }, THEME.SpringExpand)
			playUiTween(blurEffect, { Size = 18 }, THEME.Quick)

			bindTweenOnce(
				playUiTween(
					dynamicIslandButton,
					{ Size = UDim2.fromOffset(islandWidth + 18, islandHeight + 4) },
					THEME.Quick
				),
				nil,
				function()
					playUiTween(dynamicIslandButton, { Size = islandDefaultSize }, THEME.SpringExpand)
				end
			)
		else
			playUiTween(islandChevronIcon, { Rotation = 0 }, THEME.SpringBouncy)
			local collapseTween = playUiTween(
				dashboardFrame,
				{ Position = islandAnchorPos, Size = islandDefaultSize },
				THEME.SpringCollapse
			)
			playUiTween(dashboardCorner, { CornerRadius = UDim.new(1, 0) }, THEME.SpringCollapse)
			playUiTween(glassReflectionFrame.UICorner, { CornerRadius = UDim.new(1, 0) }, THEME.SpringCollapse)
			playUiTween(innerRimFrame.UICorner, { CornerRadius = UDim.new(1, 0) }, THEME.SpringCollapse)
			playUiTween(blurEffect, { Size = 0 }, THEME.Quick)

			bindTweenOnce(collapseTween, nil, function()
				if uiState.IsOpen then
					return
				end
				dashboardFrame.Visible = false
				bindTweenOnce(
					playUiTween(
						dynamicIslandButton,
						{ Size = UDim2.fromOffset(islandWidth + 22, islandHeight + 4) },
						THEME.Quick
					),
					nil,
					function()
						playUiTween(dynamicIslandButton, { Size = islandDefaultSize }, THEME.SpringExpand)
					end
				)
				pulseStatusIndicator(THEME.GreenBright)
				sweepIslandGradient()
			end)
		end
	end

	local function toggleUI(explicitOpen)
		if explicitOpen == nil then
			setDashboardOpen(not uiState.IsOpen)
		else
			setDashboardOpen(explicitOpen and true or false)
		end
	end

	dynamicIslandButton.MouseButton1Click:Connect(function()
		toggleUI()
	end)
	minimizeButton.MouseButton1Click:Connect(function()
		toggleUI(false)
	end)

	trackSessionConnection(UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if not gameProcessed and input.KeyCode == Enum.KeyCode.RightControl then
			toggleUI()
		end
	end))

	local function getPlayerStatNumber(statKey)
		if type(ScriptStorage) == "table" and type(ScriptStorage.PlayerData) == "table" then
			return tonumber(ScriptStorage.PlayerData[statKey]) or 0
		end
		local dataFolder = LocalPlayer:FindFirstChild("Data")
		local statObj = dataFolder and dataFolder:FindFirstChild(statKey)
		return statObj and tonumber(statObj.Value) or 0
	end

	local function getPlayerStatString(statKey)
		if type(ScriptStorage) == "table" and type(ScriptStorage.PlayerData) == "table" and ScriptStorage.PlayerData[statKey] then
			return tostring(ScriptStorage.PlayerData[statKey])
		end
		local dataFolder = LocalPlayer:FindFirstChild("Data")
		local statObj = dataFolder and dataFolder:FindFirstChild(statKey)
		return statObj and tostring(statObj.Value) or "Không có"
	end

	local function setText(labelName, textValue)
		local entry = uiState.Labels[labelName]
		local formatted = tostring(textValue or "")
		if entry and entry.Lbl then
			entry.Lbl.Text = formatted
		end
		if labelName == "Task1" or labelName == "MainTextLabel" then
			local cleanMain = formatted:gsub("\n.*", ""):gsub("<[^>]->", "")
			local lowerMain = cleanMain:lower()
			local accent = THEME.GreenBright
			if lowerMain:find("error", 1, true) or lowerMain:find("loi", 1, true) then
				accent = THEME.ErrorRed
			elseif lowerMain:find("waiting", 1, true) or lowerMain:find("loading", 1, true) then
				accent = THEME.GreenLime
			end
			updateDynamicIslandText("Đang làm: " .. cleanMain, nil, accent)
		end
	end

	local isAutoBuyingHaki = false
	local lastAutoBuyHakiClock = 0

	local function tryAutoPurchaseHakiAsync()
		if isAutoBuyingHaki or (os.clock() - lastAutoBuyHakiClock) < 15 then
			return
		end
		local buyHakiCfg = Config["Buy Haki"]
		if type(buyHakiCfg) ~= "table" then
			return
		end
		isAutoBuyingHaki = true
		lastAutoBuyHakiClock = os.clock()

		task.spawn(function()
			local commF = getCommFRemote()
			if commF then
				local currentBeli = getPlayerStatNumber("Beli")
				if buyHakiCfg.Skyjump and not hasBoughtSkyjump and currentBeli >= 10000 then
					local ok, res = pcall(commF.InvokeServer, commF, "BuyHaki", "Geppo")
					if ok and (res == 1 or res == 2) then
						hasBoughtSkyjump = true
					end
				end
				currentBeli = getPlayerStatNumber("Beli")
				if buyHakiCfg.Buso and not hasBoughtBuso and currentBeli >= 25000 then
					local ok, res = pcall(commF.InvokeServer, commF, "BuyHaki", "Buso")
					if ok and (res == 1 or res == 2) then
						hasBoughtBuso = true
					end
				end
				currentBeli = getPlayerStatNumber("Beli")
				if buyHakiCfg.Soru and not hasBoughtSoru and currentBeli >= 100000 then
					local ok, res = pcall(commF.InvokeServer, commF, "BuyHaki", "Soru")
					if ok and (res == 1 or res == 2) then
						hasBoughtSoru = true
					end
				end
				currentBeli = getPlayerStatNumber("Beli")
				if buyHakiCfg.Observation and not hasBoughtObservation and currentBeli >= 750000 then
					local ok, res = pcall(commF.InvokeServer, commF, "KenTalk", "Buy")
					if ok and (res == 1 or res == 2) then
						hasBoughtObservation = true
					end
				end
			end
			isAutoBuyingHaki = false
		end)
	end

	local MELEE_BADGES = {
		{ Name = "Superhuman", Tag = "Superhuman" },
		{ Name = "Death Step", Tag = "Death Step" },
		{ Name = "Sharkman Karate", Tag = "Sharkman" },
		{ Name = "Electric Claw", Tag = "Electric Claw" },
		{ Name = "Dragon Talon", Tag = "Dragon Talon" },
		{ Name = "Godhuman", Tag = "Godhuman" },
		{ Name = "Sanguine Art", Tag = "Sanguine Art" },
	}

	local RARE_ITEM_BADGES = {
		{ Name = "Cursed Dual Katana", Tag = "CDK" },
		{ Name = "Yama", Tag = "Yama" },
		{ Name = "Tushita", Tag = "Tushita" },
		{ Name = "Soul Guitar", Tag = "Soul Guitar" },
		{ Name = "Valkyrie Helm", Tag = "Valkyrie Helm" },
		{ Name = "Mirror Fractal", Tag = "Mirror Fractal" },
	}

	local lastTimeSaveUnix = 0

	local function syncRuntimeUI()
		local currentSessionElapsed = math.max(0, os.time() - sessionStartUnix)
		local cumulativeElapsed = currentSessionElapsed + previousTotalSeconds
		local nowUnix = os.time()

		if (nowUnix - lastTimeSaveUnix) >= 10 then
			lastTimeSaveUnix = nowUnix
			pcall(function()
				ensureDirectoryPath("TRexHubKaitunGodMax")
				writefile("TRexHubKaitunGodMax/.tdif-" .. LocalPlayer.Name, tostring(cumulativeElapsed))
			end)
		end

		local sessionStr = tostring(currentSessionElapsed) .. "s"
		local totalStr = tostring(cumulativeElapsed) .. "s"
		if type(DispTime) == "function" then
			local callSucceeded, executionResult = pcall(DispTime, currentSessionElapsed, true)
			if callSucceeded and executionResult then
				sessionStr = executionResult
			end
			local callSucceededCurrent, executionResultCurrent = pcall(DispTime, cumulativeElapsed, true)
			if callSucceededCurrent and executionResultCurrent then
				totalStr = executionResultCurrent
			end
		end

		local currentLevel = getPlayerStatNumber("Level")
		local currentDevilFruit = getPlayerStatString("DevilFruit")
		local teamName = LocalPlayer.Team and LocalPlayer.Team.Name or tostring(Config.Team)

		playerSubInfoLabel.Text = string.format("Phe: %s • Trái ác quỷ: %s", teamName, currentDevilFruit)
		setText("LiveTime", string.format("Phiên: %s | Tổng: %s", sessionStr, totalStr))
		levelLabel.Text = formatNumberWithCommas(currentLevel)
		beliLabel.Text = "$ " .. formatNumberWithCommas(getPlayerStatNumber("Beli"))
		fragmentsLabel.Text = formatNumberWithCommas(getPlayerStatNumber("Fragments"))

		tryAutoPurchaseHakiAsync()

		local unlockedMeleesCount = 0
		local unlockedItemsCount = 0
		local meleeChunks = {}
		local rareChunks = {}
		local hakiDoneList = {}

		if hasBoughtSkyjump then
			table.insert(hakiDoneList, "Geppo")
		end
		if hasBoughtBuso then
			table.insert(hakiDoneList, "Buso")
		end
		if hasBoughtSoru then
			table.insert(hakiDoneList, "Soru")
		end
		if hasBoughtObservation then
			table.insert(hakiDoneList, "Ken")
		end

		if type(ScriptStorage) == "table" then
			local taskInfo = ScriptStorage.Task or {}
			local rawMainTask = tostring(taskInfo.MainTask or "Đang farm cấp độ")
			local mainTaskDisplay = rawMainTask
			if taskInfo.QuestDebug and taskInfo.QuestDebug ~= "" then
				mainTaskDisplay = mainTaskDisplay
					.. '\n<font color="#86EFAC">'
					.. tostring(taskInfo.QuestDebug)
					.. "</font>"
			end
			mainTaskLabel.Text = mainTaskDisplay
			setText("Task2", tostring(taskInfo.SideTask or "Không có"))

			local meleesMap = ScriptStorage.Melees or {}
			local backpackMap = ScriptStorage.Backpack or {}

			for _, badge in ipairs(MELEE_BADGES) do
				local mastery = tonumber(meleesMap[badge.Name])
				if mastery and mastery >= 0 then
					unlockedMeleesCount += 1
					table.insert(
						meleeChunks,
						string.format('<font color="#4ADE80"><b>%s</b></font> (%d)', badge.Tag, mastery)
					)
				else
					table.insert(meleeChunks, string.format('<font color="#4B725A">%s</font>', badge.Tag))
				end
			end

			for _, item in ipairs(RARE_ITEM_BADGES) do
				if backpackMap[item.Name] then
					unlockedItemsCount += 1
					table.insert(rareChunks, string.format('<font color="#A3E635"><b>✓ %s</b></font>', item.Tag))
				end
			end

			local doneSummary = string.format(
				"Đã xong: Lv.%s • %d/%d Melee • %d/%d Vật phẩm",
				formatNumberWithCommas(currentLevel),
				unlockedMeleesCount,
				#MELEE_BADGES,
				unlockedItemsCount,
				#RARE_ITEM_BADGES
			)
			updateDynamicIslandText("Đang làm: " .. rawMainTask, doneSummary, THEME.GreenBright)
		else
			for _, badge in ipairs(MELEE_BADGES) do
				table.insert(meleeChunks, string.format('<font color="#4B725A">%s</font>', badge.Tag))
			end
			local doneSummary = string.format(
				"Đã xong: Lv.%s • Haki: %s",
				formatNumberWithCommas(currentLevel),
				#hakiDoneList > 0 and table.concat(hakiDoneList, ", ") or "Đang kiểm tra"
			)
			updateDynamicIslandText(nil, doneSummary, THEME.GreenBright)
		end

		local line1 = "<b>Võ thuật:</b> " .. table.concat(meleeChunks, " • ")
		local line2 = "<b>Vật phẩm hiếm:</b> "
			.. (#rareChunks > 0 and table.concat(rareChunks, "  ") or '<font color="#86EFAC">Chưa mở khóa</font>')
		local line3 = "<b>Haki đã mua:</b> "
			.. (#hakiDoneList > 0 and ('<font color="#4ADE80">' .. table.concat(hakiDoneList, ", ") .. "</font>")
				or '<font color="#86EFAC">Tự động mua khi đủ Beli</font>')

		arsenalLabel.Text = line1 .. "\n" .. line2 .. "\n" .. line3
	end

	setDashboardOpen(true)

	return {
		Instances = {
			Task1 = mainTaskLabel,
			MainTextLabel = mainTaskLabel,
			Task2 = sideTaskLabel,
			DebugLine = debugLineLabel,
			Currencies = levelLabel,
			Melees = arsenalLabel,
			LiveTime = uptimeLabel,
		},
		SetText = setText,
		SyncRuntimeUI = syncRuntimeUI,
		ToggleUI = toggleUI,
		ToggleInterface = toggleUI,
		BlurManager = {},
		State = uiState,
		GUI = screenGui,
	}
end

-- Khoi tao vong lap chinh cho T-rex hub
task.spawn(function()
	local hud = createKaitunHUD({
		StartTime = os.time(),
		OldSessionTime = 0,
	})
	hud.SetText("Task1", "T-rex hub | Đang farm & thực thi nhiệm vụ Kaitun")
	hud.SetText("Task2", "Tự động mua Haki & mở khóa vật phẩm")
	hud.SetText("DebugLine", "Giao diện Xanh Lá • Sẵn sàng")

	while isSessionActive() do
		pcall(function()
			hud.SyncRuntimeUI()
		end)
		task.wait(1)
	end
end)

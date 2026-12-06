-- Noguchi Hop Server - Trex  Onyx API integration
-- Giữ giao diện chính; chỉ giữ các chức năng hop có endpoint Trex  Onyx.

local genv = getgenv()
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local LocalPlayer = Players.LocalPlayer

genv.Config = genv.Config or {}
local Config = genv.Config
Config.HopSelected = Config.HopSelected or "Dough King"
Config.AutoHop = Config.AutoHop == true
Config.AutoDoughKing = Config.AutoDoughKing == true
Config.AutoRipIndra = Config.AutoRipIndra == true
Config.AutoDarkbeard = Config.AutoDarkbeard == true
Config.AutoSoulReaper = Config.AutoSoulReaper == true

local function saveConfig()
    pcall(function()
        if not isfolder("noguchi") then
            makefolder("noguchi")
        end
        writefile("noguchi/saved.config", HttpService:JSONEncode({
            HopSelected = Config.HopSelected,
            AutoHop = Config.AutoHop,
            AutoDoughKing = Config.AutoDoughKing,
            AutoRipIndra = Config.AutoRipIndra,
            AutoDarkbeard = Config.AutoDarkbeard,
            AutoSoulReaper = Config.AutoSoulReaper
        }))
    end)
end

local function loadConfig()
    pcall(function()
        if isfile("noguchi/saved.config") then
            local data = HttpService:JSONDecode(readfile("noguchi/saved.config"))
            if type(data) == "table" then
                for k, v in pairs(data) do
                    Config[k] = v
                end
            end
        end
    end)
end
loadConfig()

local QUANTUM_BASE = "https://api.quantumonyx.cc/api/logs/"
local ENDPOINTS = {
    ["Rip Indra"] = {key = "ripindra", sea = 3},
    ["Dough King"] = {key = "doughking", sea = 3},
    ["Full Moon"] = {key = "fullmoon", sea = 3},
    ["Darkbeard"] = {key = "darkbeard", sea = 2},
    ["Soul Reaper"] = {key = "soulreaper", sea = 3},
    ["Cake Prince"] = {key = "cakeprince", sea = 3},
    ["Pirate Raid"] = {key = "pirate", sea = 3}
}
local MAX_AGE = {default = 85, fullmoon = 480, darkbeard = 90, pirate = 150}
local SEA2_PLACES = {[4442272183] = true, [79091703265657] = true}
local SEA3_PLACES = {[7449423635] = true, [100117331123089] = true, [6516141723] = true}
local ALPHABET = "4vB1jY6tF3hD8pL5cG0sAkQ9mZ2xW7nR"
local BASE8 = {{7,9},{5,9},{12,21},{6,21},{9,15},{9,13},{21,20},{21,14}}
local REVERSE = {}
for i = 1, #ALPHABET do
    REVERSE[ALPHABET:sub(i,i)] = i - 1
end

local function getSea()
    local place = tonumber(game.PlaceId) or 0
    if place == 2753915549 or place == 4442272183 or place == 79091703265657 then
        return 2
    end
    if place == 7449423635 or place == 100117331123089 or place == 6516141723 then
        return 3
    end
    -- Nếu PlaceId phụ của game thay đổi, xác định Sea bằng map folder khi có.
    if workspace:FindFirstChild("Map") then
        if workspace.Map:FindFirstChild("Turtle") or workspace.Map:FindFirstChild("HauntedCastle") then
            return 3
        end
    end
    return nil
end

local function decodeJobId(raw)
    if type(raw) ~= "string" then return nil end
    local s = raw:gsub("^%s+", ""):gsub("%s+$", "")
    local uuidPattern = "^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$"
    if s:match(uuidPattern) then return s:lower() end
    s = s:gsub("^%.+", ""):gsub("%.+$", "")
    if #s ~= 89 then return nil end
    local chars = {}
    for i = 0, 35 do
        local pos = math.floor(i / 2) * 5 + (i % 2) * 2 + 1
        local a = REVERSE[s:sub(pos,pos)]
        local b = REVERSE[s:sub(pos + 1,pos + 1)]
        if a == nil or b == nil then return nil end
        local offset = BASE8[(i % 8) + 1]
        local shift = math.floor(i / 8) * 8
        local lo = (a - (offset[1] + shift)) % 32
        local hi = (b - (offset[2] + shift)) % 32
        local code = hi * 32 + lo
        if code < 32 or code > 126 then return nil end
        chars[i + 1] = string.char(code)
    end
    local uuid = table.concat(chars):lower()
    if not uuid:match(uuidPattern) then return nil end
    return uuid
end

local function requestBody(url)
    local requestFn = http_request or request or (syn and syn.request) or (fluxus and fluxus.request)
    if type(requestFn) == "function" then
        local ok, response = pcall(requestFn, {
            Url = url,
            Method = "GET",
            Headers = {["User-Agent"] = "Roblox/WinInet", Accept = "application/json"}
        })
        if ok and type(response) == "table" and type(response.Body) == "string" and response.Body ~= "" then
            local status = tonumber(response.StatusCode or response.Status) or 200
            if status >= 200 and status < 300 then return response.Body end
        end
    end
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if ok and type(body) == "string" and body ~= "" then return body end
    return nil
end

local function timestampAge(timestamp)
    if type(timestamp) ~= "string" then return nil end
    local ok, result = pcall(function()
        return DateTime.fromIsoDate(timestamp).UnixTimestamp - DateTime.now().UnixTimestamp
    end)
    if ok and type(result) == "number" then return -result end
    return nil
end

local tried = {}
local TRIED_TTL = 900
local function loadTried()
    local now = os.time()
    for job, stamp in pairs(tried) do
        if type(stamp) ~= "number" or now - stamp >= TRIED_TTL then
            tried[job] = nil
        end
    end
    pcall(function()
        if isfile("noguchi/quantum_tried.json") then
            local saved = HttpService:JSONDecode(readfile("noguchi/quantum_tried.json"))
            if type(saved) == "table" then
                for job, stamp in pairs(saved) do
                    if type(job) == "string" and type(stamp) == "number" and now - stamp < TRIED_TTL then
                        tried[job:lower()] = stamp
                    end
                end
            end
        end
    end)
    return tried
end

local function markTried(jobId)
    tried[jobId:lower()] = os.time()
    pcall(function()
        if not isfolder("noguchi") then makefolder("noguchi") end
        writefile("noguchi/quantum_tried.json", HttpService:JSONEncode(tried))
    end)
end
loadTried()

local lastRequest = {}
local hopping = false
local autoLoopRunning = false
local function fetchCandidates(displayName)
    local config = ENDPOINTS[displayName]
    if not config then return nil, "Trex  Onyx không có endpoint cho sự kiện này." end
    if getSea() ~= config.sea then
        return nil, config.sea == 2 and "Endpoint này chỉ dùng ở Sea 2." or "Endpoint này chỉ dùng ở Sea 3."
    end

    local endpoint = config.key
    local nowClock = os.clock()
    local cooldown = endpoint == "darkbeard" and 5 or 15
    if lastRequest[endpoint] and nowClock - lastRequest[endpoint] < cooldown then
        return nil, "Đang cooldown API, vui lòng đợi."
    end
    lastRequest[endpoint] = nowClock

    local body = requestBody(QUANTUM_BASE .. endpoint)
    if not body then return nil, "Không tải được dữ liệu Trex  API." end
    local ok, decoded = pcall(function() return HttpService:JSONDecode(body) end)
    if not ok or type(decoded) ~= "table" then return nil, "Dữ liệu API không phải JSON hợp lệ." end
    local list = decoded[endpoint]
    if type(list) ~= "table" then list = decoded end
    if type(list) ~= "table" then return nil, "API không trả về danh sách server." end

    local validPlaces = config.sea == 2 and SEA2_PLACES or SEA3_PLACES
    local currentPlace = tonumber(game.PlaceId)
    local currentJob = tostring(game.JobId or ""):lower()
    local maxAge = MAX_AGE[endpoint] or MAX_AGE.default
    local unique, candidates = {}, {}
    local triedMap = loadTried()

    for i = 1, math.min(#list, 200) do
        local entry = list[i]
        if type(entry) == "table" then
            local placeId = tonumber(entry.placeId)
            local jobId = decodeJobId(entry.jobId)
            local currentPlayers, maxPlayers = tostring(entry.players or ""):match("^%s*(%d+)%s*/%s*(%d+)%s*$")
            currentPlayers, maxPlayers = tonumber(currentPlayers), tonumber(maxPlayers)
            local age = timestampAge(entry.timestamp)
            if jobId and placeId and (validPlaces[placeId] or placeId == currentPlace)
                and currentPlayers and maxPlayers and maxPlayers > 0 and currentPlayers < maxPlayers
                and jobId:lower() ~= currentJob and not triedMap[jobId:lower()]
                and age and age >= -120 and age <= maxAge and not unique[jobId:lower()] then
                unique[jobId:lower()] = true
                table.insert(candidates, {
                    jobId = jobId,
                    placeId = placeId,
                    players = currentPlayers,
                    maxPlayers = maxPlayers,
                    timestamp = tostring(entry.timestamp or ""),
                    age = age
                })
            end
        end
    end

    table.sort(candidates, function(a, b)
        local aRoom = a.players <= a.maxPlayers - 2
        local bRoom = b.players <= b.maxPlayers - 2
        if aRoom ~= bRoom then return aRoom end
        if a.timestamp ~= b.timestamp then return a.timestamp > b.timestamp end
        return a.players < b.players
    end)
    return candidates
end

local function hopTo(displayName)
    if hopping then return false, "Một tiến trình hop khác đang chạy." end
    local config = ENDPOINTS[displayName]
    if not config then return false, "Sự kiện này không được Trex  API hỗ trợ." end
    hopping = true
    local success, message = false, "Không tìm thấy server phù hợp."
    local ok, err = pcall(function()
        local candidates, fetchError = fetchCandidates(displayName)
        if not candidates then message = fetchError or message return end
        if #candidates == 0 then message = "API không có server hợp lệ hoặc server đã được thử." return end

        local browser = ReplicatedStorage:FindFirstChild("__ServerBrowser") or ReplicatedStorage:WaitForChild("__ServerBrowser", 8)
        if not browser then message = "Không tìm thấy __ServerBrowser remote." return end

        local attempts = math.min(#candidates, 8)
        for i = 1, attempts do
            local candidate = candidates[i]
            if candidate.age > (MAX_AGE[config.key] or MAX_AGE.default) then
                continue
            end
            markTried(candidate.jobId)
            message = string.format("Đang hop %s | server %d/%d | %d/%d người", displayName, i, attempts, candidate.players, candidate.maxPlayers)
            print("[Trex  Hop] " .. message)
            local beforeJob = tostring(game.JobId or "")
            local invokeOk, invokeErr = pcall(function()
                browser:InvokeServer("teleport", candidate.jobId)
            end)
            if invokeOk then
                local start = os.clock()
                while os.clock() - start < 8 do
                    if tostring(game.JobId or "") ~= beforeJob then
                        success = true
                        message = "Đã chuyển server."
                        return
                    end
                    task.wait(0.2)
                end
            else
                warn("[Trex  Hop] Teleport request error: " .. tostring(invokeErr))
            end
            task.wait(0.5)
        end
        message = "Đã thử tối đa 8 server nhưng chưa chuyển được."
    end)
    hopping = false
    if not ok then
        message = "Lỗi hop: " .. tostring(err)
    end
    return success, message
end

local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
WindUI:SetTheme("Dark")

local Window = WindUI:CreateWindow({
    Folder = "tnhuw",
    Title = "Script Hop Server - Blox Fruit",
    Transparent = true,
    SideBarWidth = 200,
    Author = "T-REX HUB",
    Theme = "Dark",
    Size = UDim2.fromOffset(580, 400)
})

local InfoTab = Window:Tab({Title = "Tab Farm"})
InfoTab:Paragraph({
    Color = "Grey",
    Title = "This Script Made by  hoàng",
    Desc = "Trex  Onyx API | 7 supported hop endpoints"
})
InfoTab:Button({
    Locked = false,
    Callback = function()
        if setclipboard then setclipboard("https://discord.gg/fzHkYauwbG") end
    end,
    Title = "My server discord",
    Desc = "click to copy link"
})

local FarmTab = Window:Tab({Title = "Tab Farm"})
local supportedNames = {"Dough King", "Darkbeard", "Soul Reaper", "Rip Indra", "Full Moon", "Cake Prince", "Pirate Raid"}

FarmTab:Dropdown({
    Value = Config.HopSelected,
    Callback = function(value)
        if type(value) == "table" then value = value.Value or value[1] end
        if ENDPOINTS[value] then
            Config.HopSelected = value
            saveConfig()
        end
    end,
    Title = "Choose Hop",
    Values = supportedNames
})

local function startAutoHopLoop()
    if autoLoopRunning then return end
    autoLoopRunning = true
    task.spawn(function()
        while Config.AutoHop do
            local selected = Config.HopSelected
            if ENDPOINTS[selected] and not hopping then
                local ok, msg = hopTo(selected)
                print("[Trex  AutoHop] " .. tostring(msg))
            end
            task.wait(16)
        end
        autoLoopRunning = false
    end)
end

FarmTab:Toggle({
    Callback = function(value)
        Config.AutoHop = value == true
        saveConfig()
        if Config.AutoHop then
            startAutoHopLoop()
        end
    end,
    Default = Config.AutoHop,
    Title = "Auto Hop Server",
    Desc = "Tự động tìm server theo sự kiện đã chọn"
})

FarmTab:Toggle({
    Callback = function(value)
        Config.AutoDoughKing = value == true
        saveConfig()
    end,
    Default = Config.AutoDoughKing,
    Title = "Auto Kill Dough King",
    Desc = "Giữ tùy chọn gốc; không phải chức năng hop API"
})
FarmTab:Toggle({
    Callback = function(value)
        Config.AutoRipIndra = value == true
        saveConfig()
    end,
    Default = Config.AutoRipIndra,
    Title = "Auto Kill Rip Indra",
    Desc = "Giữ tùy chọn gốc; không phải chức năng hop API"
})
FarmTab:Toggle({
    Callback = function(value)
        Config.AutoDarkbeard = value == true
        saveConfig()
    end,
    Default = Config.AutoDarkbeard,
    Title = "Auto Kill Darkbeard",
    Desc = "Giữ tùy chọn gốc; không phải chức năng hop API"
})
FarmTab:Toggle({
    Callback = function(value)
        Config.AutoSoulReaper = value == true
        saveConfig()
    end,
    Default = Config.AutoSoulReaper,
    Title = "Auto Kill Soul Reaper",
    Desc = "Giữ tùy chọn gốc; không phải chức năng hop API"
})

local function addHopTab(displayName)
    local tab = Window:Tab({Title = displayName})
    tab:Paragraph({
        Color = "Grey",
        Title = "Trex  Onyx",
        Desc = "Endpoint: " .. ENDPOINTS[displayName].key
    })
    tab:Button({
        Locked = false,
        Title = "Find & Hop Server",
        Desc = "Tìm server hợp lệ bằng Trex  API",
        Callback = function()
            task.spawn(function()
                local ok, msg = hopTo(displayName)
                print("[Trex  Hop] " .. tostring(msg))
                pcall(function()
                    WindUI:Notify({
                        Title = displayName,
                        Content = tostring(msg),
                        Duration = 5
                    })
                end)
            end)
        end
    })
end

addHopTab("Full Moon")
addHopTab("Soul Reaper")
addHopTab("Darkbeard")
addHopTab("Dough King")
addHopTab("Rip Indra")
addHopTab("Cake Prince")
addHopTab("Pirate Raid")

if Config.AutoHop then
    startAutoHopLoop()
end

print("[ Trex  Hop] Loaded - 7 Trex  Onyx endpoints")

-- T-rex  Hub | T-rex 7-endpoint edition
-- Only the seven endpoints present in the original T-rex source are included.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local LocalPlayer = Players.LocalPlayer

-- UI library
local uiOk, UI = pcall(function()
    local source = game:HttpGet("https://raw.githubusercontent.com/tlredz/Library/refs/heads/main/redz-V5-remake/main.luau")
    return loadstring(source)()
end)
if not uiOk or type(UI) ~= "table" or type(UI.MakeWindow) ~= "function" then
    warn("T-rex  Hub: không tải được thư viện giao diện.")
    return
end

pcall(function() if not isfolder("T-rex _hop_data") then makefolder("T-rex _hop_data") end end)
local Window = UI:MakeWindow({
    Title = "T-rex  Hub",
    ScriptFolder = "T-rex _hop_data",
    SubTitle = "T-rex | 7 API Endpoints"
})

-- Exact endpoint set from T-rex original source.
local API_BASE = "https://api.quantumonyx.cc/api/logs/"
local ENDPOINTS = {
    ripindra = API_BASE .. "ripindra",
    doughking = API_BASE .. "doughking",
    fullmoon = API_BASE .. "fullmoon",
    darkbeard = API_BASE .. "darkbeard",
    soulreaper = API_BASE .. "soulreaper",
    cakeprince = API_BASE .. "cakeprince",
    pirate = API_BASE .. "pirate"
}
local SEA2 = {[4442272183]=true, [79091703265657]=true}
local SEA3 = {[7449423635]=true, [100117331123089]=true, [6516141723]=true}
local ALPHABET = "4vB1jY6tF3hD8pL5cG0sAkQ9mZ2xW7nR"
local BASE8 = {{7,9},{5,9},{12,21},{6,21},{9,15},{9,13},{21,20},{21,14}}
local INDEX = {}
for i=1,#ALPHABET do INDEX[ALPHABET:sub(i,i)] = i-1 end

local TRIED_FILE = "T-rex _hop_data/quantum_tried.json"
local TRIED_TTL, MAX_ITEMS, MAX_TRIES = 900, 200, 8
local FETCH_COOLDOWN, DARKBEARD_COOLDOWN = 15, 5
local POST_JOIN_GRACE, FULLMOON_GRACE, DARKBEARD_GRACE = 18, 15, 0.5
local MAX_BOSS_AGE, MAX_MOON_AGE = 85, 480
local MAX_AGE_OVERRIDE = {darkbeard=90, pirate=150}
local initClock = os.clock()
local lastFetch, triedCache = {}, nil
local hopping, autoEnabled, autoToken = false, false, 0
local selectedEvent = "Rip Indra"

local EVENT_MAP = {
    ["Rip Indra"]="ripindra",
    ["Dough King"]="doughking",
    ["Full Moon"]="fullmoon",
    ["Darkbeard"]="darkbeard",
    ["Soul Reaper"]="soulreaper",
    ["Cake Prince"]="cakeprince",
    ["Pirate Raid"]="pirate"
}
local EVENT_LABELS = {
    ripindra="Rip Indra", doughking="Dough King", fullmoon="Full Moon",
    darkbeard="Darkbeard", soulreaper="Soul Reaper", cakeprince="Cake Prince",
    pirate="Pirate Raid"
}

local function notify(title, message, duration)
    pcall(function()
        Window:Notify({Title=title, Content=message, Duration=duration or 4})
    end)
end

local function allowedPlaces(endpoint)
    return endpoint == "darkbeard" and SEA2 or SEA3
end

local function endpointReady(endpoint)
    if not ENDPOINTS[endpoint] or hopping then return false end
    local places = allowedPlaces(endpoint)
    if not places[tonumber(game.PlaceId)] then return false end
    local grace = endpoint == "darkbeard" and DARKBEARD_GRACE or (endpoint == "fullmoon" and FULLMOON_GRACE or POST_JOIN_GRACE)
    if os.clock()-initClock < grace then return false end
    local cooldown = endpoint == "darkbeard" and DARKBEARD_COOLDOWN or FETCH_COOLDOWN
    if lastFetch[endpoint] and os.clock()-lastFetch[endpoint] < cooldown then return false end
    return true
end

local function decodeJobId(raw)
    if type(raw) ~= "string" then return nil end
    raw = raw:match("^%s*(.-)%s*$")
    local uuidPattern = "^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$"
    if raw:match(uuidPattern) then return raw:lower() end
    local inner = raw:gsub("^%.+", ""):gsub("%.+$", "")
    if #inner ~= 89 then return nil end
    local chars = {}
    for i=0,35 do
        local pos = math.floor(i/2)*5 + (i%2)*2 + 1
        local c1, c2 = INDEX[inner:sub(pos,pos)], INDEX[inner:sub(pos+1,pos+1)]
        if c1 == nil or c2 == nil then return nil end
        local base = BASE8[(i%8)+1]
        local shift = math.floor(i/8)*8
        local lo = (c1-(base[1]+shift))%32
        local hi = (c2-(base[2]+shift))%32
        local byte = hi*32+lo
        if byte < 32 or byte > 126 then return nil end
        chars[i+1] = string.char(byte)
    end
    local decoded = table.concat(chars):lower()
    if decoded:match(uuidPattern) then return decoded end
    return nil
end

-- Timestamp parser kept consistent with T-rex original implementation.
local function parseAgeSeconds(timestamp)
    if type(timestamp) ~= "string" or #timestamp < 19 then return nil end
    local y,m,d,hh,mm,ss = timestamp:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)[T ](%d%d):(%d%d):(%d%d)")
    if not y then return nil end
    local ok, age = pcall(function()
        local utcNow = os.date("!*t", os.time())
        local nowEpoch = os.time(utcNow)
        local entryEpoch = os.time({year=tonumber(y),month=tonumber(m),day=tonumber(d),hour=tonumber(hh),min=tonumber(mm),sec=tonumber(ss)})
        return nowEpoch-entryEpoch
    end)
    return ok and type(age)=="number" and age or nil
end

local function loadTried()
    local now = os.time()
    if type(triedCache) ~= "table" then
        triedCache = {}
        pcall(function()
            if isfile and isfile(TRIED_FILE) then
                local raw = readfile(TRIED_FILE)
                local parsed = HttpService:JSONDecode(raw)
                if type(parsed)=="table" then
                    for id, stamp in pairs(parsed) do
                        if type(id)=="string" and type(stamp)=="number" and now-stamp<TRIED_TTL then
                            triedCache[id]=stamp
                        end
                    end
                end
            end
        end)
    else
        for id, stamp in pairs(triedCache) do
            if type(stamp)~="number" or now-stamp>=TRIED_TTL then triedCache[id]=nil end
        end
    end
    return triedCache
end

local function saveTried()
    pcall(function()
        if makefolder and isfolder and not isfolder("T-rex _hop_data") then makefolder("T-rex _hop_data") end
        writefile(TRIED_FILE, HttpService:JSONEncode(triedCache or {}))
    end)
end

local function markTried(jobId)
    if type(jobId)=="string" and #jobId>=8 then
        loadTried()[jobId:lower()] = os.time()
        saveTried()
    end
end

local function httpGetBody(url)
    local reqFn = (syn and syn.request) or (http and http.request) or http_request or request or (fluxus and fluxus.request)
    if type(reqFn)=="function" then
        local ok, response = pcall(reqFn, {Url=url, Method="GET", Headers={Accept="application/json", ["User-Agent"]="Roblox/WinInet"}})
        if ok and type(response)=="table" and type(response.Body)=="string" and #response.Body>0 then
            local status = tonumber(response.StatusCode or response.Status) or 200
            if status>=200 and status<300 then return response.Body end
            return nil, "HTTP "..tostring(status)
        end
    end
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if ok and type(body)=="string" and #body>0 then return body end
    return nil, "Executor không hỗ trợ HTTP request/game:HttpGet"
end

local function fetchCandidates(endpoint)
    local url = ENDPOINTS[endpoint]
    if not url then return {}, "Endpoint không nằm trong 7 endpoint T-rex " end
    local placeId = tonumber(game.PlaceId) or 0
    local supportedPlaces = allowedPlaces(endpoint)
    if not supportedPlaces[placeId] then
        return {}, endpoint=="darkbeard" and "Darkbeard chỉ dùng ở Sea 2" or "Endpoint này chỉ dùng ở Sea 3"
    end
    local body, httpError = httpGetBody(url)
    if not body then return {}, "Không tải được API: "..tostring(httpError) end
    local ok, decoded = pcall(function() return HttpService:JSONDecode(body) end)
    if not ok or type(decoded)~="table" then return {}, "API trả về JSON không hợp lệ" end
    local list = decoded[endpoint]
    if type(list)~="table" then list=decoded end
    if type(list)~="table" then return {}, "API không trả về danh sách server" end

    local maxAge = endpoint=="fullmoon" and MAX_MOON_AGE or (MAX_AGE_OVERRIDE[endpoint] or MAX_BOSS_AGE)
    local tried = loadTried()
    local currentJob = tostring(game.JobId or ""):lower()
    local byJob = {}
    for i=1, math.min(#list, MAX_ITEMS) do
        local entry = list[i]
        if type(entry)=="table" then
            local candidatePlace = tonumber(entry.placeId)
            local jobId = decodeJobId(entry.jobId)
            local playersNow, playersMax = tostring(entry.players or ""):match("^%s*(%d+)%s*/%s*(%d+)%s*$")
            playersNow, playersMax = tonumber(playersNow), tonumber(playersMax)
            if jobId and candidatePlace and supportedPlaces[candidatePlace] then
                local timestamp = tostring(entry.timestamp or "")
                local age = parseAgeSeconds(timestamp)
                local previous = byJob[jobId]
                if not previous or timestamp>=previous.timestamp then
                    byJob[jobId] = {jobId=jobId, placeId=candidatePlace, players=playersNow, maxPlayers=playersMax, timestamp=timestamp, age=age}
                end
            end
        end
    end

    local candidates = {}
    for jobId, item in pairs(byJob) do
        if jobId~=currentJob and not tried[jobId] and item.players and item.maxPlayers
            and item.maxPlayers>0 and item.players<item.maxPlayers
            and item.age and item.age>=-120 and item.age<=maxAge then
            table.insert(candidates,item)
        end
    end
    table.sort(candidates,function(a,b)
        local aRoom = a.players <= a.maxPlayers-2
        local bRoom = b.players <= b.maxPlayers-2
        if aRoom~=bRoom then return aRoom end
        if a.timestamp~=b.timestamp then return a.timestamp>b.timestamp end
        return a.players<b.players
    end)
    return candidates
end

local function countdown(label, seconds)
    for n=seconds,1,-1 do
        notify("T-rex Hop", label.." | chuyển server sau "..n.." giây", 1.2)
        task.wait(1)
    end
end

local function hop(endpoint, label)
    if not endpointReady(endpoint) then
        if not ENDPOINTS[endpoint] then notify("Quantum", "Endpoint không hợp lệ.")
        elseif hopping then notify("Quantum", "Đang xử lý một lượt hop khác.")
        elseif not allowedPlaces(endpoint)[tonumber(game.PlaceId)] then
            notify("Quantum", endpoint=="darkbeard" and "Darkbeard chỉ hỗ trợ Sea 2." or "Sự kiện này chỉ hỗ trợ Sea 3.")
        else notify("Quantum", "Vừa vào server hoặc endpoint đang cooldown.") end
        return false
    end
    lastFetch[endpoint] = os.clock()
    hopping = true
    task.spawn(function()
        local started = false
        local failConnection, stateConnection
        local okRun, err = pcall(function()
            local firstList, firstError = fetchCandidates(endpoint)
            if #firstList==0 then notify("T-rex API", firstError or "Không có server phù hợp."); return end
            countdown(label or EVENT_LABELS[endpoint] or endpoint, 3)

            if endpoint=="darkbeard" then
                local enemies = workspace:FindFirstChild("Enemies")
                if (enemies and enemies:FindFirstChild("Darkbeard")) or ReplicatedStorage:FindFirstChild("Darkbeard") then
                    notify("Quantum", "Darkbeard đang xuất hiện trong server hiện tại.")
                    return
                end
            end

            -- Fetch lại sau countdown để tránh server đã đầy hoặc dữ liệu đã cũ.
            local candidates, refreshError = fetchCandidates(endpoint)
            if #candidates==0 then notify("T-rex API", refreshError or "Danh sách đã hết server phù hợp."); return end
            markTried(tostring(game.JobId or ""))

            local browser = ReplicatedStorage:WaitForChild("__ServerBrowser", 8)
            if not browser then notify("Quantum", "Không tìm thấy Remote __ServerBrowser."); return end

            local targetPlace, targetJob = nil, nil
            local failed, inProgress = false, false
            local failureText = nil
            failConnection = TeleportService.TeleportInitFailed:Connect(function(player, result, message, placeId, options)
                if player~=LocalPlayer or tonumber(placeId)~=tonumber(targetPlace) then return end
                local optionJob
                pcall(function() optionJob=options and options.ServerInstanceId end)
                if optionJob and optionJob~="" and optionJob~=targetJob then return end
                failed=true
                failureText=tostring(result or "Teleport failed").." "..tostring(message or "")
            end)
            stateConnection = LocalPlayer.OnTeleport:Connect(function(state, placeId)
                if placeId and targetPlace and tonumber(placeId)~=tonumber(targetPlace) then return end
                if state==Enum.TeleportState.InProgress then inProgress=true
                elseif state==Enum.TeleportState.Failed then failed=true; failureText="Teleport state failed" end
            end)

            local refreshedAt = os.clock()
            local maxTry = math.min(#candidates, MAX_TRIES)
            for i=1,maxTry do
                local candidate = candidates[i]
                local maxAge = endpoint=="fullmoon" and MAX_MOON_AGE or (MAX_AGE_OVERRIDE[endpoint] or MAX_BOSS_AGE)
                if not candidate.age or candidate.age+(os.clock()-refreshedAt)>maxAge then
                    continue
                end
                targetPlace, targetJob = candidate.placeId, candidate.jobId
                failed, inProgress, failureText = false, false, nil
                markTried(candidate.jobId)
                notify("T-rex Hop", string.format("%s | %d/%d | %s", label or endpoint, candidate.players, candidate.maxPlayers, candidate.jobId:sub(1,8)), 3)
                local invokeOk, invokeError = pcall(function()
                    browser:InvokeServer("teleport", candidate.jobId)
                end)
                if not invokeOk then
                    failed=true
                    failureText=tostring(invokeError)
                else
                    local waitStart=os.clock()
                    while not failed and not inProgress and os.clock()-waitStart<10 do task.wait(0.1) end
                end
                if inProgress and not failed then
                    started=true
                    task.wait(1)
                    break
                end
                notify("T-rex Hop", "Server không nhận teleport, thử server kế tiếp. "..tostring(failureText or "Không có tín hiệu teleport"):sub(1,90), 3)
                task.wait(1)
            end
            if not started then notify("T-rex Hop", "Đã thử tối đa "..tostring(maxTry).." server nhưng chưa teleport được.", 4) end
        end)
        if failConnection then pcall(function() failConnection:Disconnect() end) end
        if stateConnection then pcall(function() stateConnection:Disconnect() end) end
        hopping=false
        if not okRun then notify("T-rex lỗi", tostring(err):sub(1,180), 5) end
    end)
    return true
end

local function addEventTab(title, endpoint)
    local tab = Window:MakeTab({Title=title})
    tab:AddSection(title)
    tab:AddButton({
        Name="Làm mới danh sách / Hop",
        Debounce=5,
        Callback=function()
            hop(endpoint, title)
        end
    })
end

-- Auto Hop only selects one of the same seven real endpoints.
local autoTab = Window:MakeTab({Title="Auto Hop"})
autoTab:AddSection("Tự động hop theo endpoint T-rex ")
autoTab:AddDropdown({
    Name="Chọn sự kiện",
    Flag="QuantumSelectedEvent",
    Options={"Rip Indra","Dough King","Full Moon","Darkbeard","Soul Reaper","Cake Prince","Pirate Raid"},
    Callback=function(value)
        if type(value)=="string" and EVENT_MAP[value] then selectedEvent=value end
    end
})
autoTab:AddToggle({
    Name="Auto Hop sự kiện đã chọn",
    Default=false,
    Flag="QuantumAutoHop",
    Callback=function(state)
        autoEnabled = state==true
        autoToken=autoToken+1
        local myToken=autoToken
        if not autoEnabled then return end
        task.spawn(function()
            while autoEnabled and myToken==autoToken do
                local endpoint=EVENT_MAP[selectedEvent]
                if endpoint and endpointReady(endpoint) then hop(endpoint, selectedEvent) end
                task.wait(2)
            end
        end)
    end
})

-- Exactly seven endpoint tabs; unsupported legacy tabs are intentionally removed.
addEventTab("Rip Indra", "ripindra")
addEventTab("Dough King", "doughking")
addEventTab("Full Moon", "fullmoon")
addEventTab("Darkbeard", "darkbeard")
addEventTab("Soul Reaper", "soulreaper")
addEventTab("Cake Prince", "cakeprince")
addEventTab("Pirate Raid", "pirate")

notify("T-rex  Hub", "Đã nạp 7 endpoint T-rex .", 4)

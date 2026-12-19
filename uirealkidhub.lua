-- RealKid Hub UI Library (standalone)
-- API compatibility layer for the existing SV.lua script.
-- Logo: rbxassetid://96220014754961

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local Library = {}

-- Compatibility with the existing SV.lua wrapper, which inspects the last
-- created control through getgenv().AllControls.
local sharedEnv = (type(getgenv) == "function" and getgenv()) or _G
sharedEnv.AllControls = sharedEnv.AllControls or {}

local function registerControl(element)
    local entry = {Element = element}
    table.insert(sharedEnv.AllControls, entry)
    return entry
end


local THEME = {
    -- Maru Hub Premium-inspired glass theme
    Background = Color3.fromRGB(25, 29, 38),
    Panel = Color3.fromRGB(37, 42, 53),
    Panel2 = Color3.fromRGB(55, 61, 73),
    Stroke = Color3.fromRGB(165, 177, 197),
    Text = Color3.fromRGB(239, 243, 250),
    Muted = Color3.fromRGB(190, 198, 211),
    Accent = Color3.fromRGB(91, 190, 225),
    AccentDark = Color3.fromRGB(48, 145, 190),
    Off = Color3.fromRGB(91, 99, 113),
}



local function create(className, props, parent)
    local object = Instance.new(className)
    for key, value in pairs(props or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local function corner(parent, radius)
    return create("UICorner", {CornerRadius = UDim.new(0, radius or 8)}, parent)
end

local function stroke(parent, color, transparency)
    return create("UIStroke", {Color = color or THEME.Stroke, Transparency = transparency or 0, Thickness = 1}, parent)
end

local function padding(parent, left, right, top, bottom)
    return create("UIPadding", {
        PaddingLeft = UDim.new(0, left or 0),
        PaddingRight = UDim.new(0, right or 0),
        PaddingTop = UDim.new(0, top or 0),
        PaddingBottom = UDim.new(0, bottom or 0),
    }, parent)
end

local function label(parent, text, size, color, font)
    return create("TextLabel", {
        BackgroundTransparency = 1,
        Text = tostring(text or ""),
        TextColor3 = color or THEME.Text,
        TextSize = size or 13,
        Font = font or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextWrapped = true,
        Size = UDim2.new(1, 0, 0, 22),
    }, parent)
end

local function addDescription(holder, description)
    if type(description) == "string" and description ~= "" then
        local desc = label(holder, description, 10, THEME.Muted)
        desc.Name = "ToggleDesc"
        desc.TextYAlignment = Enum.TextYAlignment.Top
        desc.Size = UDim2.new(1, 0, 0, 30)
        desc.AutomaticSize = Enum.AutomaticSize.Y
        return desc
    end
end


local function button(parent, text, height)
    local b = create("TextButton", {
        AutoButtonColor = false,
        BackgroundColor3 = THEME.Panel2,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, height or 36),
        Text = tostring(text or "Button"),
        TextColor3 = THEME.Text,
        TextSize = 12,
        Font = Enum.Font.GothamSemibold,
    }, parent)
    corner(b, 7)
    stroke(b, THEME.Stroke, 0.25)
    b.MouseEnter:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.12), {BackgroundColor3 = Color3.fromRGB(36, 43, 55)}):Play()
    end)
    b.MouseLeave:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.12), {BackgroundColor3 = THEME.Panel2}):Play()
    end)
    return b
end

local function makeControlFrame(group)
    local frame = create("Frame", {
        BackgroundColor3 = THEME.Panel2,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 48),
        AutomaticSize = Enum.AutomaticSize.Y,
    }, group.Content)
    corner(frame, 7)
    stroke(frame, THEME.Stroke, 0.45)
    padding(frame, 10, 10, 7, 7)
    create("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, frame)
    return frame
end

local function getArgs(a, b, c)
    -- Supports both normal colon calls:
    --   group:AddToggle("Name", options)
    -- and the detached calls used by SV.lua:
    --   local fn = group.AddToggle; fn(group, "Name", options)
    local source, title
    if type(c) == "table" then
        source = c
        title = b
    elseif type(b) == "table" then
        source = b
        title = a
    elseif type(a) == "table" and b == nil then
        source = a
    else
        return {Title = tostring(a or "Control")}
    end

    local result = {}
    for k, v in pairs(source) do result[k] = v end
    if result.Title == nil and result.Name == nil and title ~= nil then
        result.Title = tostring(title)
    end
    return result
end

local function makeGroupbox(tab, title)
    local group = {Tab = tab, Title = tostring(title or "General")}
    local box = create("Frame", {
        BackgroundColor3 = THEME.Panel2,
        BackgroundTransparency = 0.20,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 40),
        AutomaticSize = Enum.AutomaticSize.Y,
    }, tab.Content)
    corner(box, 12)
    stroke(box, THEME.Stroke, 0.68)
    padding(box, 12, 12, 10, 12)
    create("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, box)
    local heading = label(box, group.Title, 12, THEME.Accent, Enum.Font.GothamBold)
    heading.TextSize = 16
    heading.Size = UDim2.new(1, 0, 0, 28)
    local content = create("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y}, box)
    create("UIListLayout", {Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder}, content)
    group.Frame, group.Content = box, content
    function group:Destroy() if self.Frame and self.Frame.Parent then self.Frame:Destroy() end end

    function group:AddLabel(text)
        local holder = makeControlFrame(self)
        holder.Size = UDim2.new(1, 0, 0, 32)
        local txt = label(holder, text, 12, THEME.Muted)
        txt.Size = UDim2.new(1, 0, 0, 30)
        registerControl(holder)
        local api = {Instance = holder}
        function api:SetText(value) txt.Text = tostring(value or "") end
        function api:SetDesc(value) self:SetText(value) end
        function api:Set(value) self:SetText(value) end
        function api:Destroy() if holder.Parent then holder:Destroy() end end
        return api
    end

    function group:AddButton(a, b)
        local data = getArgs(a, b)
        local name = data.Title or data.Name or "Button"
        local holder = makeControlFrame(self)
        local bttn = button(holder, name, 34)
        addDescription(holder, data.Desc or data.Description)
        registerControl(holder)
        bttn.Activated:Connect(function()
            if type(data.Callback) == "function" then task.spawn(function() pcall(data.Callback) end) end
        end)
        return {Instance = holder, Button = bttn, Destroy = function() if holder.Parent then holder:Destroy() end end}
    end

    function group:AddToggle(a, b, c)
        local data = getArgs(a, b, c)
        local title = data.Title or data.Name or "Toggle"
        local value = data.Default == true
        local holder = makeControlFrame(self)
        local row = create("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30)}, holder)
        local txt = label(row, title, 12, THEME.Text, Enum.Font.GothamSemibold)
        txt.Size = UDim2.new(1, -58, 1, 0)
        local track = create("TextButton", {AutoButtonColor = false, Text = "", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(42, 22), BackgroundColor3 = value and THEME.Accent or THEME.Off, BorderSizePixel = 0}, row)
        corner(track, 20)
        local knob = create("Frame", {BackgroundColor3 = Color3.new(1,1,1), Size = UDim2.fromOffset(16,16), Position = value and UDim2.new(1,-19,0.5,-8) or UDim2.new(0,3,0.5,-8), BorderSizePixel = 0}, track)
        corner(knob, 20)
        local function render() track.BackgroundColor3 = value and THEME.Accent or THEME.Off; knob.Position = value and UDim2.new(1,-19,0.5,-8) or UDim2.new(0,3,0.5,-8) end
        local function set(v, silent)
            value = v == true; render()
            if not silent and type(data.Callback) == "function" then task.spawn(function() pcall(data.Callback, value) end) end
        end
        track.Activated:Connect(function() set(not value) end)
        addDescription(holder, data.Desc or data.Description)
        registerControl(holder)
        local api = {Instance = holder}
        function api:Destroy() if holder.Parent then holder:Destroy() end end
        -- The legacy wrapper calls SetStage as a plain function (dot syntax).
        -- Accept both api.SetStage(value) and api:SetStage(value).
        local function readValue(a, b)
            if b ~= nil then return b end
            return a
        end
        api.SetStage = function(a, b) set(readValue(a, b)) end
        api.Set = function(a, b) set(readValue(a, b)) end
        api.SetValue = function(a, b) set(readValue(a, b)) end
        return api
    end

    function group:AddSlider(a, b)
        local data = getArgs(a, b)
        local title = data.Title or data.Name or "Slider"
        local min = tonumber(data.Min) or 0
        local max = tonumber(data.Max) or 100
        local value = math.clamp(tonumber(data.Default) or min, min, max)
        local holder = makeControlFrame(self)
        local top = create("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1,0,0,20)}, holder)
        local txt = label(top, title, 12, THEME.Text, Enum.Font.GothamSemibold); txt.Size = UDim2.new(1,-55,1,0)
        local number = create("TextLabel", {BackgroundTransparency=1, Text=tostring(value), TextColor3=THEME.Accent, TextSize=11, Font=Enum.Font.GothamBold, TextXAlignment=Enum.TextXAlignment.Right, Size=UDim2.new(0,55,1,0), Position=UDim2.new(1,-55,0,0)}, top)
        local bar = create("TextButton", {AutoButtonColor=false, Text="", BackgroundColor3=THEME.Off, BorderSizePixel=0, Size=UDim2.new(1,0,0,6)}, holder); corner(bar,6)
        local fill = create("Frame", {BackgroundColor3=THEME.Accent, BorderSizePixel=0, Size=UDim2.new((value-min)/math.max(max-min,1),0,1,0)}, bar); corner(fill,6)
        local dragging = false
        local function set(v, silent)
            value = math.clamp(tonumber(v) or min, min, max)
            local ratio = (value-min)/math.max(max-min,1)
            fill.Size = UDim2.new(ratio,0,1,0); number.Text = tostring(math.floor(value*100+0.5)/100)
            if not silent and type(data.Callback)=="function" then task.spawn(function() pcall(data.Callback,value) end) end
        end
        local function update(input)
            local ratio = math.clamp((input.Position.X-bar.AbsolutePosition.X)/math.max(bar.AbsoluteSize.X,1),0,1)
            set(min+(max-min)*ratio)
        end
        bar.InputBegan:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=true; update(input) end end)
        UserInputService.InputChanged:Connect(function(input) if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then update(input) end end)
        UserInputService.InputEnded:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=false end end)
        addDescription(holder, data.Desc or data.Description)
        registerControl(holder)
        local api = {Instance=holder}
        function api:Destroy() if holder.Parent then holder:Destroy() end end
        -- Legacy slider wrapper uses v37.SetValue(value), not colon syntax.
        local function readValue(a, b)
            if b ~= nil then return b end
            return a
        end
        api.SetValue = function(a, b) set(readValue(a, b)) end
        api.Set = function(a, b) set(readValue(a, b)) end
        return api
    end

    function group:AddDropdown(a, b, c)
        local data = getArgs(a, b, c)
        local title = data.Title or data.Name or "Dropdown"
        local values = data.Values or data.Options or {}
        local selected = data.Default
        local multi = data.Multi == true or data.MultiSelect == true
        local holder = makeControlFrame(self)
        local head = button(holder, title .. "   ▾", 32)
        local optionsFrame = create("Frame", {Visible=false, BackgroundTransparency=1, Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y}, holder)
        create("UIListLayout", {Padding=UDim.new(0,4)}, optionsFrame)
        addDescription(holder, data.Desc or data.Description)
        registerControl(holder)
        local api = {Instance=holder}
        function api:Destroy() if holder.Parent then holder:Destroy() end end
        local function selectedText()
            if multi then
                if type(selected)=="table" then return table.concat(selected, ", ") end
                return "Select options"
            end
            return tostring(selected or "Select option")
        end
        local function callback() if type(data.Callback)=="function" then task.spawn(function() pcall(data.Callback, selected) end) end end
        local function rebuild()
            for _, child in ipairs(optionsFrame:GetChildren()) do if child:IsA("TextButton") then child:Destroy() end end
            for _, option in ipairs(values) do
                local opt = tostring(option)
                local item = button(optionsFrame, opt, 29)
                item.Activated:Connect(function()
                    if multi then
                        local list = type(selected)=="table" and table.clone(selected) or {}
                        local found
                        for i,v in ipairs(list) do if v==option then table.remove(list,i); found=true; break end end
                        if not found then table.insert(list,option) end
                        selected=list
                    else selected=option; optionsFrame.Visible=false end
                    head.Text = title .. "   " .. selectedText() .. "   ▾"
                    callback()
                end)
            end
        end
        head.Text = title .. "   " .. selectedText() .. "   ▾"
        head.Activated:Connect(function() optionsFrame.Visible=not optionsFrame.Visible end)
        rebuild()
        function api:SetValue(v) selected=v; head.Text=title.."   "..selectedText().."   ▾"; callback() end
        function api:GetNewList(list) values=list or {}; rebuild() end
        function api:Set(v) self:SetValue(v) end
        return api
    end

    function group:AddInput(a, b, c)
        local data = getArgs(a, b, c)
        local title = data.Title or data.Name or "Input"
        local holder = makeControlFrame(self)
        local txt = label(holder, title, 12, THEME.Text, Enum.Font.GothamSemibold)
        txt.Size = UDim2.new(1,0,0,18)
        local input = create("TextBox", {BackgroundColor3=THEME.Background, BorderSizePixel=0, ClearTextOnFocus=false, PlaceholderText=data.Placeholder or "Enter text...", Text="", TextColor3=THEME.Text, PlaceholderColor3=THEME.Muted, TextSize=12, Font=Enum.Font.Gotham, Size=UDim2.new(1,0,0,32)}, holder)
        corner(input,6); padding(input,8,8,0,0)
        input.FocusLost:Connect(function() if type(data.Callback)=="function" then task.spawn(function() pcall(data.Callback,input.Text) end) end end)
        addDescription(holder, data.Desc or data.Description)
        registerControl(holder)
        local api={Instance=holder, Input=input}
        function api:Destroy() if holder.Parent then holder:Destroy() end end
        -- Legacy text-box wrapper calls SetValue using dot syntax.
        local function readValue(a, b)
            if b ~= nil then return b end
            return a
        end
        api.SetValue = function(a, b) input.Text = tostring(readValue(a, b) or "") end
        api.Set = function(a, b) input.Text = tostring(readValue(a, b) or "") end
        return api
    end

    return group
end

function Library:CreateWindow(config)
    config = config or {}
    local gui = create("ScreenGui", {Name="RealKidHubUI", ResetOnSpawn=false, IgnoreGuiInset=true, ZIndexBehavior=Enum.ZIndexBehavior.Sibling}, (gethui and gethui()) or CoreGui)
    local main = create("Frame", {Name="Main", AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.fromScale(0.5,0.5), Size=UDim2.fromOffset(880,620), BackgroundColor3=THEME.Background, BackgroundTransparency=0.28, BorderSizePixel=0, ClipsDescendants=true}, gui)
    corner(main,12); stroke(main,THEME.Stroke,0)
    local scale = create("UIScale", {Scale=1}, main)
    local minimized = false
    local sidebar, logo, brand, sideTitle, nav, content
    local function resize()
        local camera = workspace.CurrentCamera
        if not camera then return end
        local viewport = camera.ViewportSize
        if minimized then
            main.Size = UDim2.fromOffset(math.min(260, math.max(180, viewport.X-24)), 62)
            scale.Scale = 1
            return
        end
        local width = math.max(300, viewport.X-24)
        local height = math.max(280, viewport.Y-36)
        main.Size = UDim2.fromOffset(math.min(880, width), math.min(620, height))
        -- The window is already sized to the viewport; scaling it again made
        -- the interface extremely small on narrow phones.
        scale.Scale = 1
        local sideWidth = math.clamp(math.floor(viewport.X * 0.34), 112, 300)
        sidebar.Size = UDim2.new(0, sideWidth, 1, 0)
        content.Position = UDim2.new(0, sideWidth, 0, 0)
        content.Size = UDim2.new(1, -sideWidth, 1, 0)
        local logoSize = math.clamp(math.floor(sideWidth * 0.50), 64, 152)
        logo.Size = UDim2.fromOffset(logoSize, logoSize)
        logo.Position = UDim2.new(0.5, -logoSize/2, 0, 16)
        brand.Position = UDim2.fromOffset(6, 22 + logoSize)
        brand.Size = UDim2.new(1, -12, 0, 26)
        sideTitle.Position = UDim2.fromOffset(12, 54 + logoSize)
        sideTitle.Size = UDim2.new(1, -20, 0, 18)
        nav.Position = UDim2.fromOffset(7, 78 + logoSize)
        nav.Size = UDim2.new(1, -14, 1, -(88 + logoSize))
    end
    local top = create("Frame", {BackgroundColor3=THEME.Panel, BackgroundTransparency=0.28, BorderSizePixel=0, Size=UDim2.new(1,0,0,54)}, main)
    local title = label(top, (config.Title or "Realkid Hub ") .. "  [ Blox Fruits ]", 17, THEME.Text, Enum.Font.Gotham)
    title.Position=UDim2.fromOffset(22,8); title.Size=UDim2.new(1,-150,0,36)
    local close = button(top,"×",30); close.Size=UDim2.fromOffset(34,30); close.Position=UDim2.new(1,-43,0,12); close.BackgroundColor3=THEME.Panel2
    close.Activated:Connect(function() gui:Destroy() end)
    local maximize = button(top,"□",30); maximize.Size=UDim2.fromOffset(34,30); maximize.Position=UDim2.new(1,-82,0,12)
    local normalSize = UDim2.fromOffset(880,620)
    maximize.Activated:Connect(function()
        local camera=workspace.CurrentCamera
        if camera and main.Size==normalSize then main.Size=UDim2.new(1,-20,1,-30) else resize() end
    end)
    local minimize = button(top,"—",30); minimize.Size=UDim2.fromOffset(34,30); minimize.Position=UDim2.new(1,-121,0,12)
    local body = create("Frame", {BackgroundTransparency=1, Position=UDim2.fromOffset(0,54), Size=UDim2.new(1,0,1,-54)}, main)
    sidebar = create("Frame", {BackgroundColor3=THEME.Panel, BackgroundTransparency=0.24, BorderSizePixel=0, Size=UDim2.new(0,300,1,0)}, body)
    logo = create("ImageLabel", {BackgroundTransparency=1, Image=config.Image or "rbxassetid://96220014754961", ScaleType=Enum.ScaleType.Fit, Position=UDim2.new(0.5,-76,0,18), Size=UDim2.fromOffset(152,152)}, sidebar)
    brand = label(sidebar, config.Title or "Realkid Hub ", 16, THEME.Text, Enum.Font.GothamSemibold)
    brand.TextXAlignment=Enum.TextXAlignment.Center; brand.Position=UDim2.fromOffset(10,172); brand.Size=UDim2.new(1,-20,0,26)
    sideTitle = label(sidebar,"NAVIGATION",9,THEME.Muted,Enum.Font.GothamBold); sideTitle.Position=UDim2.fromOffset(18,210); sideTitle.Size=UDim2.new(1,-30,0,18)
    nav = create("ScrollingFrame", {BackgroundTransparency=1, BorderSizePixel=0, Position=UDim2.fromOffset(10,234), Size=UDim2.new(1,-20,1,-244), ScrollBarThickness=2, ScrollBarImageColor3=THEME.Accent, CanvasSize=UDim2.new()}, sidebar)
    local navLayout=create("UIListLayout",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder},nav)
    navLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() nav.CanvasSize=UDim2.fromOffset(0,navLayout.AbsoluteContentSize.Y+8) end)
    content = create("ScrollingFrame", {Name="PageContent", BackgroundTransparency=1, BorderSizePixel=0, Position=UDim2.new(0,300,0,0), Size=UDim2.new(1,-300,1,0), ScrollBarThickness=3, ScrollBarImageColor3=THEME.Accent, CanvasSize=UDim2.new()}, body)
    padding(content,14,14,14,16)
    local pagesLayout=create("UIListLayout",{Padding=UDim.new(0,12),SortOrder=Enum.SortOrder.LayoutOrder},content)
    pagesLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() content.CanvasSize=UDim2.fromOffset(0,pagesLayout.AbsoluteContentSize.Y+30) end)
    resize()
    if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resize) end

    local window={Gui=gui,Main=main,Tabs={},CurrentTab=nil}
    local dragging, dragStart, startPos
    top.InputBegan:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=true; dragStart=input.Position; startPos=main.Position end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
            local delta=input.Position-dragStart
            main.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+delta.X,startPos.Y.Scale,startPos.Y.Offset+delta.Y)
        end
    end)
    UserInputService.InputEnded:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=false end end)
    minimize.Activated:Connect(function()
        minimized=not minimized
        body.Visible=not minimized
        resize()
    end)

    function window:AddTab(tabName)
        local tabConfig=type(tabName)=="table" and tabName or {Title=tabName}
        local name=tabConfig.Title or tabConfig.Name
        name=tostring(name or ("Tab "..(#self.Tabs+1)))
        local page=create("Frame",{Name=name,BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,Visible=false},content)
        local pageTitle=label(page,name,25,THEME.Text,Enum.Font.GothamBold)
        pageTitle.LayoutOrder=-1
        pageTitle.TextSize=25; pageTitle.Size=UDim2.new(1,0,0,38)
        create("UIListLayout",{Padding=UDim.new(0,12),SortOrder=Enum.SortOrder.LayoutOrder},page)
        local iconMap = {info="ⓘ",server="◉",home="⌂",swords="⚔",scroll="▤",pencil="✎",skull="☠",anchor="⚓",bookopen="▣",cherry="◆",locate="⌖",signal="▥",cloudmoon="☾",puzzle="✧",bone="◇",settings="⚙",bell="♢"}
        local rawIcon = tostring(tabConfig.Icon or "")
        local iconText = iconMap[string.lower(rawIcon)] or (string.find(rawIcon,"rbxassetid://",1,true) and "◆") or "◆"
        local navButton=create("TextButton",{Name="Nav_"..name,AutoButtonColor=false,BackgroundColor3=THEME.Panel,BackgroundTransparency=0.18,BorderSizePixel=0,Size=UDim2.new(1,0,0,42),Text="",TextColor3=THEME.Muted,TextSize=13,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left},nav)
        corner(navButton,7)
        local assetId = string.match(rawIcon, "^rbxassetid://%d+$")
        if assetId then
            create("ImageLabel",{BackgroundTransparency=1,Image=rawIcon,ScaleType=Enum.ScaleType.Fit,Position=UDim2.fromOffset(13,10),Size=UDim2.fromOffset(22,22)},navButton)
        else
            local iconLabel=label(navButton,iconText,17,THEME.Muted,Enum.Font.GothamSemibold)
            iconLabel.Position=UDim2.fromOffset(12,4); iconLabel.Size=UDim2.fromOffset(24,34); iconLabel.TextXAlignment=Enum.TextXAlignment.Center
        end
        local navText=label(navButton,name,13,THEME.Muted,Enum.Font.Gotham)
        navText.Position=UDim2.fromOffset(46,4); navText.Size=UDim2.new(1,-54,1,-8)
        local marker=create("Frame",{BackgroundColor3=THEME.Accent,BorderSizePixel=0,Size=UDim2.new(0,3,1,-10),Position=UDim2.fromOffset(0,5),Visible=false},navButton); corner(marker,3)
        local tab={Name=name,Frame=page,Content=page,Button=navButton,Marker=marker}
        function tab:AddLeftGroupbox(title) return makeGroupbox(self,title) end
        function tab:AddRightGroupbox(title) return makeGroupbox(self,title) end
        function tab:Destroy()
            if self.Frame and self.Frame.Parent then self.Frame:Destroy() end
            if self.Button and self.Button.Parent then self.Button:Destroy() end
            for i, item in ipairs(window.Tabs) do if item == self then table.remove(window.Tabs, i); break end end
            if window.CurrentTab == self then
                window.CurrentTab = nil
                local nextTab = window.Tabs[1]
                if nextTab then nextTab.Button:Activate() end
            end
        end
        local function selectTab()
            for _,other in ipairs(window.Tabs) do
                other.Frame.Visible=false; other.Marker.Visible=false; other.Button.BackgroundColor3=THEME.Panel
                for _, child in ipairs(other.Button:GetChildren()) do if child:IsA("TextLabel") then child.TextColor3=THEME.Muted end end
            end
            page.Visible=true; marker.Visible=true; navButton.BackgroundColor3=THEME.Panel2
            for _, child in ipairs(navButton:GetChildren()) do if child:IsA("TextLabel") then child.TextColor3=THEME.Text end end
            window.CurrentTab=tab
        end
        navButton.Activated:Connect(selectTab)
        table.insert(self.Tabs,tab)
        if #self.Tabs==1 then selectTab() end
        return tab
    end

    function window:NewMinimizer()
        return {CreateMobileMinimizer=function() end}
    end

    function window:Notify(data)
        data=data or {}
        local toast=create("Frame",{AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-18,1,-18),Size=UDim2.fromOffset(280,76),BackgroundColor3=THEME.Panel,BorderSizePixel=0,ZIndex=20},gui)
        corner(toast,9); stroke(toast,THEME.Stroke,0)
        local t=label(toast,data.Title or "RealKid Hub",13,THEME.Accent,Enum.Font.GothamBold); t.Position=UDim2.fromOffset(12,8); t.Size=UDim2.new(1,-24,0,20); t.ZIndex=21
        local d=label(toast,data.Desc or data.Content or "",11,THEME.Text); d.Position=UDim2.fromOffset(12,30); d.Size=UDim2.new(1,-24,0,34); d.ZIndex=21
        task.delay(tonumber(data.Duration) or 4,function() if toast.Parent then toast:Destroy() end end)
    end
    return window
end

function Library:Notify(data)
    if self._window then self._window:Notify(data) end
end

-- Keep a reference so the library-level Notify method works after window creation.
local originalCreateWindow=Library.CreateWindow
function Library:CreateWindow(config)
    local window=originalCreateWindow(self,config)
    self._window=window
    return window
end

return Library

-- [[ KRALLDEN SPY v9.9.3 - FIXED UI & ANTICHEAT BYPASS ]] --

local player = game:GetService("Players").LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")

local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- ==================== СИСТЕМА ЗАЩИТЫ (ANTI-CHEAT BYPASS) ====================
-- 1. Анти-кик и защита метаметодов
local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
    local method = getnamecallmethod()
    -- Блокировка кика
    if not checkcaller() and (method == "Kick" or method == "kick") and self == player then
        return nil
    end
    -- Игнорирование подозрительных вызовов от анти-чита
    if not checkcaller() then
        if method == "FindFirstChild" or method == "FindFirstChildWhichIsA" then
            local args = {...}
            if args[1] == "KralldenSpyUI" then return nil end
        end
    end
    return oldNamecall(self, ...)
end))

local oldIndex
oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
    -- Защита от чтения защищённых свойств
    if not checkcaller() and type(key) == "string" then
        if key == "Kick" or key == "kick" then return nil end
    end
    return oldIndex(self, key)
end))

-- Защита от прямого вызова player:Kick()
local oldKick = player.Kick
player.Kick = function() 
    return nil 
end

-- 2. Скрытие GUI от сканеров
local targetParent = (gethui and gethui()) or (CoreGui:FindFirstChild("RobloxGui")) or playerGui

-- ==================== FILE I/O (SAFE) ====================
local SETTINGS_FILE = "krallden_spy_settings.json"
local hasFileIO = (type(writefile) == "function") and (type(readfile) == "function")

local loadedSettings = nil
if hasFileIO then
    local ok, content = pcall(readfile, SETTINGS_FILE)
    if ok and content and content ~= "" then
        local ok2, data = pcall(function() return HttpService:JSONDecode(content) end)
        if ok2 and type(data) == "table" then
            loadedSettings = data
        end
    end
end

local selfMode   = true
local controlMode = true
local antiSpam   = true
local spyFS = true
local spyFC = false
local spyIS = false
local spyBE = false
local sortArgs = false
local saveSettingsEnabled = false

if loadedSettings then
    saveSettingsEnabled = loadedSettings.saveEnabled == true
    if saveSettingsEnabled then
        if loadedSettings.spyFS ~= nil then spyFS = loadedSettings.spyFS == true end
        if loadedSettings.spyFC ~= nil then spyFC = loadedSettings.spyFC == true end
        if loadedSettings.spyIS ~= nil then spyIS = loadedSettings.spyIS == true end
        if loadedSettings.spyBE ~= nil then spyBE = loadedSettings.spyBE == true end
        if loadedSettings.sortArgs ~= nil then sortArgs = loadedSettings.sortArgs == true end
        if loadedSettings.selfMode ~= nil then selfMode = loadedSettings.selfMode == true end
        if loadedSettings.controlMode ~= nil then controlMode = loadedSettings.controlMode == true end
        if loadedSettings.antiSpam ~= nil then antiSpam = loadedSettings.antiSpam == true end
    end
end

local function saveSettings()
    if not saveSettingsEnabled then return end
    if not hasFileIO then return end
    local data = {
        saveEnabled = true,
        spyFS = spyFS, spyFC = spyFC, spyIS = spyIS, spyBE = spyBE,
        sortArgs = sortArgs, selfMode = selfMode,
        controlMode = controlMode, antiSpam = antiSpam,
    }
    pcall(function()
        writefile(SETTINGS_FILE, HttpService:JSONEncode(data))
    end)
end

-- Очистка старых версий
if playerGui:FindFirstChild("KralldenSpyUI") then
    playerGui.KralldenSpyUI:Destroy()
end
for _, gui in ipairs(CoreGui:GetChildren()) do
    pcall(function()
        if gui.Name == "KralldenSpyUI" then
            gui:Destroy()
        elseif gui:FindFirstChild("KralldenSpyUI") then
            gui.KralldenSpyUI:Destroy()
        end
    end)
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "KralldenSpyUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 10
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = targetParent

task.spawn(function()
    while task.wait(1) do
        if ScreenGui and ScreenGui.Parent and not ScreenGui.Enabled then
            ScreenGui.Enabled = true
        end
    end
end)

local Main = Instance.new("Frame")
Main.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
Main.Size = UDim2.new(0, 820, 0, 460)
Main.Position = UDim2.new(0.5, -410, 0.5, -230)
Main.Active = true
Main.Draggable = true
Main.BorderSizePixel = 0
Main.Parent = ScreenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 8)
mainCorner.Parent = Main

local uiScale = Instance.new("UIScale")
uiScale.Name = "AutoScale"
uiScale.Parent = Main

local scaleModes = {1, 0.75, 0.5}
local scaleIdx = isMobile and 2 or 1
uiScale.Scale = scaleModes[scaleIdx]

local activeMainTween = nil

local function setMainSizeKeepRight(newW, newH, animate, onDone)
    local s = uiScale.Scale or 1
    if s <= 0 then s = 1 end
    local parent = Main.Parent
    if not parent then return end
    local parentW = parent.AbsoluteSize.X
    local parentH = parent.AbsoluteSize.Y
    if parentW <= 0 or parentH <= 0 then return end

    local scaleX = Main.Position.X.Scale
    local scaleY = Main.Position.Y.Scale
    local logicalX = scaleX * parentW + Main.Position.X.Offset
    local logicalY = scaleY * parentH + Main.Position.Y.Offset
    local logicalW = Main.Size.X.Offset

    local rightX = logicalX + logicalW * s
    local newLogicalX = rightX - newW * s
    local newOffX = newLogicalX - scaleX * parentW
    local newOffY = logicalY - scaleY * parentH

    if activeMainTween then
        activeMainTween:Cancel()
        activeMainTween = nil
    end

    local targetPos = UDim2.new(scaleX, newOffX, scaleY, newOffY)
    local targetSize = UDim2.new(0, newW, 0, newH)

    if animate then
        local info = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        local t = TweenService:Create(Main, info, { Size = targetSize, Position = targetPos })
        activeMainTween = t
        if onDone then
            t.Completed:Connect(function(state)
                if state == Enum.PlaybackState.Completed and activeMainTween == t then
                    onDone()
                    activeMainTween = nil
                end
            end)
        end
        t:Play()
    else
        Main.Size = targetSize
        Main.Position = targetPos
        if onDone then onDone() end
    end
end

local function updateScale(newS)
    local parent = Main.Parent
    if not parent then return end
    local parentW = parent.AbsoluteSize.X
    local parentH = parent.AbsoluteSize.Y
    if parentW <= 0 or parentH <= 0 then return end

    local scaleX = Main.Position.X.Scale
    local scaleY = Main.Position.Y.Scale
    local logicalX = scaleX * parentW + Main.Position.X.Offset
    local logicalY = scaleY * parentH + Main.Position.Y.Offset
    local logicalW = Main.Size.X.Offset
    local logicalH = Main.Size.Y.Offset

    local sOld = uiScale.Scale or 1
    if sOld <= 0 then sOld = 1 end

    local rightX = logicalX + logicalW * sOld

    uiScale.Scale = newS

    local newLogicalX = rightX - logicalW * newS
    local newOffX = newLogicalX - scaleX * parentW
    local newOffY = logicalY - scaleY * parentH

    Main.Position = UDim2.new(scaleX, newOffX, scaleY, newOffY)
    Main.Size = UDim2.new(0, logicalW, 0, logicalH)
end

-- ==================== STATE ====================
local MainMemory = {}
local ManualBannedPaths = {}
local AntiSpamCooldowns = {}
local AntiSpamCounts = {}
local pathCache = setmetatable({}, {__mode = "k"})

local currentSelectionGUID = nil
local lastCount = 0
local lastRedCount = 0
local isMin = false

local eventLoopMode = false
local activeLoops = {}
local currentLoopGUID = nil

local function generateGUID()
    return tostring(tick()) .. "-" .. tostring(math.random(1, 100000))
end

local RedListScroll
local Scroll
local Details
local ContentFrame
local DetailsScroll
local EventLoopInfoFrame
local loopSelEventLabel
local loopSelTimeLabel
local loopSelArgsLabel
local LoopListScroll
local StartLoopBtn
local SelectLoopTimeBox
local StopLoopBtn

local activeFeedbacks = {}
local function feedback(button, tempText)
    if not button or activeFeedbacks[button] then return end
    activeFeedbacks[button] = true
    local oldText = button.Text
    button.Text = tempText
    task.delay(1, function()
        if button and button.Parent then
            button.Text = oldText
            activeFeedbacks[button] = nil
        end
    end)
end

local function forceUpdateCanvas()
    if not Details or not DetailsScroll then return end
    local width = DetailsScroll.AbsoluteSize.X - 45
    if width <= 0 then width = 413 end
    local cleanText = Details.Text:gsub("%z", "")
    local size = TextService:GetTextSize(cleanText, Details.TextSize, Details.Font, Vector2.new(width, math.huge))
    local textHeight = size.Y + 60
    Details.Size = UDim2.new(1, -10, 0, textHeight)
    DetailsScroll.CanvasSize = UDim2.new(0, 0, 0, textHeight)
end

local function updateDetailsView()
    if not currentSelectionGUID then
        Details.Text = ""
        forceUpdateCanvas()
        return
    end
    local found = false
    for _, d in ipairs(MainMemory) do
        if d.guid == currentSelectionGUID then
            Details.Text = sortArgs and d.fullTextPretty or d.fullText
            found = true
            break
        end
    end
    if not found then
        for _, data in pairs(ManualBannedPaths) do
            if data.guid == currentSelectionGUID then
                Details.Text = sortArgs and (data.fullTextPretty or data.fullText) or data.fullText
                found = true
                break
            end
        end
    end
    forceUpdateCanvas()
end

local function refreshSelectionColors()
    if not Scroll or not RedListScroll then return end
    for _, v in pairs(Scroll:GetChildren()) do
        if v:IsA("TextButton") then
            local isSelected = (v:GetAttribute("GUID") == currentSelectionGUID)
            if isSelected then
                v.BackgroundColor3 = Color3.fromRGB(100, 50, 200)
            else
                if v:GetAttribute("IsSelf") then
                    v.BackgroundColor3 = Color3.fromRGB(45, 90, 45)
                else
                    v.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
                end
            end
        end
    end
    for _, v in pairs(RedListScroll:GetChildren()) do
        if v:IsA("TextButton") then
            local isSelected = (v:GetAttribute("GUID") == currentSelectionGUID)
            if isSelected then
                v.BackgroundColor3 = Color3.fromRGB(100, 50, 200)
            else
                v.BackgroundColor3 = Color3.fromRGB(100, 35, 35)
            end
        end
    end
end

local function formatTableVisual(val, indent)
    indent = indent or 0
    local tab = string.rep("    ", indent)
    local t = typeof(val)
    if t == "table" then
        local res = "{\n"
        local isArray = true
        local count = 0
        for k, v in pairs(val) do
            count = count + 1
            if type(k) ~= "number" or k ~= count then
                isArray = false
                break
            end
        end
        for k, v in pairs(val) do
            local keyStr = ""
            if not isArray then
                if type(k) == "string" then
                    keyStr = k .. " = "
                else
                    keyStr = "[" .. tostring(k) .. "] = "
                end
            end
            res = res .. tab .. "    " .. keyStr .. formatTableVisual(v, indent + 1) .. ",\n"
        end
        return res .. tab .. "}"
    elseif t == "string" then
        return '"' .. val .. '"'
    elseif t == "Vector3" then
        return string.format("Vector3.new(%.3f, %.3f, %.3f)", val.X, val.Y, val.Z)
    elseif t == "CFrame" then
        return "CFrame.new(" .. tostring(val) .. ")"
    else
        return tostring(val)
    end
end

local function updateRedListUI()
    if not RedListScroll then return end
    for _, v in pairs(RedListScroll:GetChildren()) do
        if v:IsA("TextButton") then v:Destroy() end
    end
    for path, data in pairs(ManualBannedPaths) do
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, -6, 0, 25)
        b.BackgroundColor3 = (currentSelectionGUID == data.guid) and Color3.fromRGB(100, 50, 200) or Color3.fromRGB(100, 35, 35)
        b.TextColor3 = Color3.new(1, 1, 1)
        b.Font = Enum.Font.SourceSansBold
        b.TextSize = 10
        b.BorderSizePixel = 0
        b.ClipsDescendants = true
        local displayPath = path:match("[^%.%[%]]+$") or path
        displayPath = displayPath:gsub('^"', ''):gsub('"$', ''):gsub('%]$', '')
        b.Text = " [X] " .. displayPath
        b.Parent = RedListScroll
        b:SetAttribute("GUID", data.guid)
        b:SetAttribute("Path", path)
        b.MouseButton1Click:Connect(function()
            currentSelectionGUID = data.guid
            currentLoopGUID = nil
            updateDetailsView()
            refreshSelectionColors()
            if eventLoopMode then
                updateEventLoopInfoUI()
                StartLoopBtn.Visible = true
                SelectLoopTimeBox.Visible = true
                StopLoopBtn.Visible = false
            end
        end)
    end
end

-- ==================== HEADER ====================
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 35)
Header.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
Header.ZIndex = 10
Header.BorderSizePixel = 0
Header.Parent = Main

local headerCorner = Instance.new("UICorner")
headerCorner.CornerRadius = UDim.new(0, 8)
headerCorner.Parent = Header

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(0, 200, 1, 0)
Title.BackgroundTransparency = 1
Title.Position = UDim2.new(0, 15, 0, 0)
Title.Text = "KRALLDEN SPY v9.9.3"
Title.TextColor3 = Color3.new(1, 1, 1)
Title.Font = Enum.Font.SourceSansBold
Title.TextSize = 16
Title.ZIndex = 11
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 45, 0, 35)
MinBtn.Position = UDim2.new(1, -45, 0, 0)
MinBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 180)
MinBtn.Text = "_"
MinBtn.TextColor3 = Color3.new(1, 1, 1)
MinBtn.TextSize = 22
MinBtn.ZIndex = 12
MinBtn.BorderSizePixel = 0
MinBtn.Parent = Header

local function createHeaderBtn(text, offset, color, sizeX)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, sizeX or 100, 0, 24)
    b.Position = UDim2.new(1, offset, 0.5, -12)
    b.BackgroundColor3 = color
    b.Text = text
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.SourceSansBold
    b.TextSize = 11
    b.ZIndex = 11
    b.BorderSizePixel = 0
    b.Parent = Header
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 4)
    c.Parent = b
    return b
end

local ControlBtn = createHeaderBtn("CONTROL: " .. (controlMode and "ON" or "OFF"), -150,
    controlMode and Color3.fromRGB(0, 170, 190) or Color3.fromRGB(80, 80, 85))
local SelfBtn = createHeaderBtn("SELF: " .. (selfMode and "ON" or "OFF"), -235,
    selfMode and Color3.fromRGB(45, 90, 45) or Color3.fromRGB(150, 50, 50), 80)
local DelBtn = createHeaderBtn("DEL BTN", -310, Color3.fromRGB(200, 100, 0), 70)
local AntiSpamBtn = createHeaderBtn("ANTI-SPAM: " .. (antiSpam and "ON" or "OFF"), -420,
    antiSpam and Color3.fromRGB(180, 150, 40) or Color3.fromRGB(80, 80, 85))
AntiSpamBtn.Visible = not controlMode
local BlockBtn = createHeaderBtn("BLOCK EVENT", -530, Color3.fromRGB(150, 50, 50))
BlockBtn.Visible = not controlMode

local KeybindBtn = nil
local ClearKeybindBtn = nil
if not isMobile then
    KeybindBtn = Instance.new("TextButton")
    KeybindBtn.Size = UDim2.new(0, 65, 0, 22)
    KeybindBtn.Position = UDim2.new(0, 150, 0.5, -11)
    KeybindBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
    KeybindBtn.Text = "BIND: NONE"
    KeybindBtn.TextColor3 = Color3.fromRGB(255, 200, 100)
    KeybindBtn.Font = Enum.Font.SourceSansBold
    KeybindBtn.TextSize = 11
    KeybindBtn.BorderSizePixel = 0
    KeybindBtn.ZIndex = 12
    KeybindBtn.Parent = Header
    local kbC = Instance.new("UICorner")
    kbC.CornerRadius = UDim.new(0, 4)
    kbC.Parent = KeybindBtn

    ClearKeybindBtn = Instance.new("TextButton")
    ClearKeybindBtn.Size = UDim2.new(0, 22, 0, 22)
    ClearKeybindBtn.Position = UDim2.new(0, 220, 0.5, -11)
    ClearKeybindBtn.BackgroundColor3 = Color3.fromRGB(35, 75, 150)
    ClearKeybindBtn.Text = "X"
    ClearKeybindBtn.TextColor3 = Color3.new(1, 1, 1)
    ClearKeybindBtn.Font = Enum.Font.SourceSansBold
    ClearKeybindBtn.TextSize = 11
    ClearKeybindBtn.BorderSizePixel = 0
    ClearKeybindBtn.ZIndex = 12
    ClearKeybindBtn.Parent = Header
    local ckC = Instance.new("UICorner")
    ckC.CornerRadius = UDim.new(0, 4)
    ckC.Parent = ClearKeybindBtn
end

-- ==================== TAB BAR ====================
local TabBar = Instance.new("Frame")
TabBar.Name = "TabBar"
TabBar.Size = UDim2.new(1, 0, 0, 28)
TabBar.Position = UDim2.new(0, 0, 0, 35)
TabBar.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
TabBar.BorderSizePixel = 0
TabBar.ZIndex = 9
TabBar.Parent = Main

local TabLayout = Instance.new("UIListLayout")
TabLayout.FillDirection = Enum.FillDirection.Horizontal
TabLayout.SortOrder = Enum.SortOrder.LayoutOrder
TabLayout.Padding = UDim.new(0, 4)
TabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
TabLayout.Parent = TabBar

local TabPad = Instance.new("UIPadding")
TabPad.PaddingLeft = UDim.new(0, 8)
TabPad.Parent = TabBar

local activeTabName = "LOG"

local function makeTab(name)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 110, 0, 22)
    b.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
    b.Text = name
    b.TextColor3 = Color3.fromRGB(200, 200, 200)
    b.Font = Enum.Font.SourceSansBold
    b.TextSize = 12
    b.BorderSizePixel = 0
    b.Parent = TabBar
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 4)
    c.Parent = b
    return b
end

local LogTabBtn = makeTab("LOG")
local SettingsTabBtn = makeTab("SETTINGS")
local InfoTabBtn = makeTab("INFO")

-- ==================== CONTENT ====================
ContentFrame = Instance.new("Frame")
ContentFrame.Name = "ContentFrame"
ContentFrame.Size = UDim2.new(1, 0, 1, -63)
ContentFrame.Position = UDim2.new(0, 0, 0, 63)
ContentFrame.BackgroundTransparency = 1
ContentFrame.ClipsDescendants = true
ContentFrame.Parent = Main

Scroll = Instance.new("ScrollingFrame")
Scroll.Position = UDim2.new(0, 8, 0, 8)
Scroll.Size = UDim2.new(0, 190, 1, -16)
Scroll.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
Scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
Scroll.BorderSizePixel = 0
Scroll.ScrollBarThickness = 4
Scroll.Parent = ContentFrame

local ScrollCorner = Instance.new("UICorner")
ScrollCorner.CornerRadius = UDim.new(0, 4)
ScrollCorner.Parent = Scroll

local ScrollLayout = Instance.new("UIListLayout")
ScrollLayout.SortOrder = Enum.SortOrder.LayoutOrder
ScrollLayout.Parent = Scroll

DetailsScroll = Instance.new("ScrollingFrame")
DetailsScroll.Name = "DetailsScroll"
DetailsScroll.Position = UDim2.new(0, 205, 0, 8)
DetailsScroll.Size = UDim2.new(0, 448, 0, 240)
DetailsScroll.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
DetailsScroll.BorderSizePixel = 0
DetailsScroll.ScrollBarThickness = 6
DetailsScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
DetailsScroll.AutomaticCanvasSize = Enum.AutomaticSize.None
DetailsScroll.Parent = ContentFrame

local dsCorner = Instance.new("UICorner")
dsCorner.CornerRadius = UDim.new(0, 4)
dsCorner.Parent = DetailsScroll

local detailPad = Instance.new("UIPadding")
detailPad.PaddingLeft = UDim.new(0, 10)
detailPad.PaddingRight = UDim.new(0, 10)
detailPad.PaddingTop = UDim.new(0, 10)
detailPad.PaddingBottom = UDim.new(0, 10)
detailPad.Parent = DetailsScroll

Details = Instance.new("TextBox")
Details.Size = UDim2.new(1, 0, 0, 0)
Details.BackgroundTransparency = 1
Details.TextColor3 = Color3.new(1, 1, 1)
Details.TextWrapped = true
Details.MultiLine = true
Details.ClearTextOnFocus = false
Details.Font = Enum.Font.Code
Details.TextSize = 13
Details.TextXAlignment = Enum.TextXAlignment.Left
Details.TextYAlignment = Enum.TextYAlignment.Top
Details.Text = ""
Details.Parent = DetailsScroll

Details:GetPropertyChangedSignal("Text"):Connect(forceUpdateCanvas)

-- ==================== EVENT LOOP PANEL ====================
EventLoopInfoFrame = Instance.new("ScrollingFrame")
EventLoopInfoFrame.Name = "EventLoopInfoFrame"
EventLoopInfoFrame.Position = UDim2.new(0, 205, 0, 8)
EventLoopInfoFrame.Size = UDim2.new(0, 448, 0, 240)
EventLoopInfoFrame.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
EventLoopInfoFrame.BorderSizePixel = 0
EventLoopInfoFrame.ScrollBarThickness = 6
EventLoopInfoFrame.Visible = false
EventLoopInfoFrame.Parent = ContentFrame

local eliCorner = Instance.new("UICorner")
eliCorner.CornerRadius = UDim.new(0, 4)
eliCorner.Parent = EventLoopInfoFrame

local eliPad = Instance.new("UIPadding")
eliPad.PaddingLeft = UDim.new(0, 10)
eliPad.PaddingRight = UDim.new(0, 10)
eliPad.PaddingTop = UDim.new(0, 10)
eliPad.PaddingBottom = UDim.new(0, 10)
eliPad.Parent = EventLoopInfoFrame

loopSelEventLabel = Instance.new("TextLabel")
loopSelEventLabel.Size = UDim2.new(1, 0, 0, 20)
loopSelEventLabel.BackgroundTransparency = 1
loopSelEventLabel.Text = "Selected event:"
loopSelEventLabel.TextColor3 = Color3.new(1, 1, 1)
loopSelEventLabel.Font = Enum.Font.Code
loopSelEventLabel.TextSize = 14
loopSelEventLabel.TextXAlignment = Enum.TextXAlignment.Left
loopSelEventLabel.Parent = EventLoopInfoFrame

loopSelTimeLabel = Instance.new("TextLabel")
loopSelTimeLabel.Size = UDim2.new(1, 0, 0, 20)
loopSelTimeLabel.Position = UDim2.new(0, 0, 0, 25)
loopSelTimeLabel.BackgroundTransparency = 1
loopSelTimeLabel.Text = "Selected time: 1"
loopSelTimeLabel.TextColor3 = Color3.new(1, 1, 1)
loopSelTimeLabel.Font = Enum.Font.Code
loopSelTimeLabel.TextSize = 14
loopSelTimeLabel.TextXAlignment = Enum.TextXAlignment.Left
loopSelTimeLabel.Parent = EventLoopInfoFrame

loopSelArgsLabel = Instance.new("TextLabel")
loopSelArgsLabel.Size = UDim2.new(1, 0, 1, -50)
loopSelArgsLabel.Position = UDim2.new(0, 0, 0, 50)
loopSelArgsLabel.BackgroundTransparency = 1
loopSelArgsLabel.Text = "Arguments:"
loopSelArgsLabel.TextColor3 = Color3.new(1, 1, 1)
loopSelArgsLabel.Font = Enum.Font.Code
loopSelArgsLabel.TextSize = 13
loopSelArgsLabel.TextXAlignment = Enum.TextXAlignment.Left
loopSelArgsLabel.TextYAlignment = Enum.TextYAlignment.Top
loopSelArgsLabel.TextWrapped = true
loopSelArgsLabel.Parent = EventLoopInfoFrame

-- ==================== RIGHT PANEL (LOOP & BAN LIST) ====================
local EventLoopBtn = Instance.new("TextButton")
EventLoopBtn.Name = "EventLoopBtn"
EventLoopBtn.Size = UDim2.new(0, 150, 0, 25)
EventLoopBtn.Position = UDim2.new(0, 662, 0, 85) -- Перемещено выше
EventLoopBtn.BackgroundColor3 = Color3.fromRGB(150, 130, 30)
EventLoopBtn.Text = "EVENT LOOP"
EventLoopBtn.TextColor3 = Color3.new(1, 1, 1)
EventLoopBtn.Font = Enum.Font.SourceSansBold
EventLoopBtn.TextSize = 12
EventLoopBtn.BorderSizePixel = 0
EventLoopBtn.Parent = ContentFrame

local elbCorner = Instance.new("UICorner")
elbCorner.CornerRadius = UDim.new(0, 4)
elbCorner.Parent = EventLoopBtn

LoopListScroll = Instance.new("ScrollingFrame")
LoopListScroll.Position = UDim2.new(0, 662, 0, 115) -- Перемещено выше
LoopListScroll.Size = UDim2.new(0, 150, 0, 100)
LoopListScroll.BackgroundColor3 = Color3.fromRGB(30, 30, 15)
LoopListScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
LoopListScroll.BorderSizePixel = 0
LoopListScroll.ScrollBarThickness = 4
LoopListScroll.Parent = ContentFrame

local llCorner = Instance.new("UICorner")
llCorner.CornerRadius = UDim.new(0, 4)
llCorner.Parent = LoopListScroll

local LoopListLayout = Instance.new("UIListLayout")
LoopListLayout.SortOrder = Enum.SortOrder.LayoutOrder
LoopListLayout.Parent = LoopListScroll

local BanListTitle = Instance.new("TextLabel")
BanListTitle.Size = UDim2.new(0, 150, 0, 20)
BanListTitle.Position = UDim2.new(0, 662, 0, 225) -- Возвращено ниже
BanListTitle.BackgroundTransparency = 1
BanListTitle.Text = "BAN LIST"
BanListTitle.TextColor3 = Color3.fromRGB(255, 100, 100)
BanListTitle.Font = Enum.Font.SourceSansBold
BanListTitle.TextSize = 14
BanListTitle.Parent = ContentFrame

RedListScroll = Instance.new("ScrollingFrame")
RedListScroll.Position = UDim2.new(0, 662, 0, 245) -- Возвращена большая высота
RedListScroll.Size = UDim2.new(0, 150, 0, 225)
RedListScroll.BackgroundColor3 = Color3.fromRGB(30, 15, 15)
RedListScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
RedListScroll.BorderSizePixel = 0
RedListScroll.ScrollBarThickness = 4
RedListScroll.Parent = ContentFrame

local rlsCorner = Instance.new("UICorner")
rlsCorner.CornerRadius = UDim.new(0, 4)
rlsCorner.Parent = RedListScroll

local RedListLayout = Instance.new("UIListLayout")
RedListLayout.SortOrder = Enum.SortOrder.LayoutOrder
RedListLayout.Parent = RedListScroll

-- ==================== PATH ====================
local function getSafePath(obj)
    if not obj then return "nil" end
    if pathCache[obj] then return pathCache[obj] end
    local p = ""
    pcall(function()
        local t = obj
        while t and t ~= game do
            local n = tostring(t.Name)
            local safeName = ""
            if n:match("^%d") or n:match("[%s%W]") then
                safeName = '["' .. n .. '"]'
            else
                safeName = n
            end
            if p == "" then
                p = safeName
            else
                if safeName:sub(1,1) == "[" then
                    p = safeName .. "." .. p
                else
                    p = safeName .. "." .. p
                end
            end
            t = t.Parent
        end
    end)
    local finalPath = "game." .. p
    finalPath = finalPath:gsub("%.%[", "[")
    pathCache[obj] = finalPath
    return finalPath
end

-- ==================== ADD LOG ====================
local function addLog(rem, args, isSelf, typeLabel)
    if typeLabel == "FS" and not spyFS then return end
    if typeLabel == "FC" and not spyFC then return end
    if typeLabel == "IS" and not spyIS then return end
    if typeLabel == "BE" and not spyBE then return end

    local eventPath = getSafePath(rem)
    if not isSelf and ManualBannedPaths[eventPath] then return end

    local function parseValue(v, d)
        d = d or 0
        if d > 4 then return "..." end
        local t = type(v)
        if t == "string" then return '"' .. v .. '"'
        elseif t == "table" then
            local isArray = true
            local count = 0
            for k, val in pairs(v) do count = count + 1 if type(k) ~= "number" or k ~= count then isArray = false break end end
            local res = "{"
            for k, val in pairs(v) do
                if isArray then res = res .. parseValue(val, d + 1) .. ", "
                else
                    local key = (type(k) == "number") and "["..k.."]" or '["'..tostring(k)..'"]'
                    res = res .. key .. " = " .. parseValue(val, d + 1) .. ", "
                end
            end
            local result = res:gsub(", $", "") .. "}"
            return (result == "}") and "{}" or result
        elseif t == "userdata" then
            local tn = typeof(v)
            if tn == "CFrame" then return "CFrame.new(" .. tostring(v) .. ")"
            elseif tn == "Vector3" then return "Vector3.new(" .. tostring(v) .. ")"
            elseif tn == "Instance" then return getSafePath(v) end
            return tostring(v)
        else return tostring(v) end
    end

    local argList = {}
    for _, v in ipairs(args) do argList[#argList + 1] = parseValue(v) end
    local finalArgsStr = table.concat(argList, ", ")

    local alreadyExists = false
    for _, m in pairs(MainMemory) do
        if m.path == eventPath and m.isSelf == isSelf then
            if isSelf then
                if selfMode or m.argsStr == finalArgsStr then alreadyExists = true break end
            else
                if controlMode or m.argsStr == finalArgsStr then alreadyExists = true break end
            end
        end
    end
    if alreadyExists then return end

    local methodName
    if typeLabel == "IS" then methodName = "InvokeServer"
    elseif typeLabel == "FC" then methodName = "FireClient"
    elseif typeLabel == "BE" then methodName = "Fire"
    else methodName = "FireServer" end

    local displayArgs = (finalArgsStr == "") and "None" or finalArgsStr
    local displayArgsPretty = formatTableVisual(args)

    local logDetails = string.format("Type: %s\n\nPath: %s\n\nArgs: %s\n\nScript:\n%s:%s(%s)", typeLabel, eventPath, displayArgs, eventPath, methodName, finalArgsStr)
    local logDetailsPretty = string.format("Type: %s\n\nPath: %s\n\nArgs: %s\n\nScript:\n%s:%s(%s)", typeLabel, eventPath, displayArgsPretty, eventPath, methodName, finalArgsStr)

    if not isSelf and not controlMode and antiSpam then
        local currentTime = tick()
        if (currentTime - (AntiSpamCooldowns[eventPath] or 0)) < 0.4 then
            AntiSpamCounts[eventPath] = (AntiSpamCounts[eventPath] or 0) + 1
            if AntiSpamCounts[eventPath] >= 4 then
                ManualBannedPaths[eventPath] = {
                    guid = generateGUID(),
                    type = typeLabel, path = eventPath, argsStr = finalArgsStr,
                    fullText = "AUTO-BANNED\n\n" .. logDetails,
                    fullTextPretty = "AUTO-BANNED\n\n" .. logDetailsPretty
                }
                local nM = {}
                for _, m in ipairs(MainMemory) do
                    if not (m.path == eventPath and not m.isSelf) then nM[#nM + 1] = m end
                end
                MainMemory = nM
                lastCount = -1
                return
            end
        else
            AntiSpamCounts[eventPath] = 0
        end
        AntiSpamCooldowns[eventPath] = currentTime
    end

    local newLog = {
        guid = generateGUID(), name = tostring(rem.Name), type = typeLabel, isSelf = isSelf,
        fullText = logDetails, fullTextPretty = logDetailsPretty, path = eventPath, argsStr = finalArgsStr
    }
    table.insert(MainMemory, 1, newLog)
    if #MainMemory > 150 then table.remove(MainMemory, 151) end
end

-- ==================== HOOKS ====================
local oldNamecallHook
local oldIndexHook

local function processEvent(self, method, args, isSelf)
    if not self or typeof(self) ~= "Instance" then return end
    local lowerM = method:lower()
    if lowerM == "fireserver" and self:IsA("RemoteEvent") then
        task.spawn(addLog, self, args, isSelf, "FS")
    elseif lowerM == "fireclient" and self:IsA("RemoteEvent") then
        task.spawn(addLog, self, args, isSelf, "FC")
    elseif lowerM == "invokeserver" and self:IsA("RemoteFunction") then
        task.spawn(addLog, self, args, isSelf, "IS")
    elseif lowerM == "fire" and self:IsA("BindableEvent") then
        if self.Parent == game then return end
        task.spawn(addLog, self, args, isSelf, "BE")
    end
end

oldNamecallHook = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
    local method = getnamecallmethod()
    local isSelf = checkcaller()
    local args = {...}
    -- Не реагируем на вызовы анти-чита
    if not isSelf and (method == "Kick" or method == "kick") and self == player then
        return nil
    end
    task.spawn(function()
        processEvent(self, method, args, isSelf)
    end)
    return oldNamecallHook(self, ...)
end))

oldIndexHook = hookmetamethod(game, "__index", newcclosure(function(self, key)
    local originalResult = oldIndexHook(self, key)
    if typeof(self) == "Instance" and type(key) == "string" then
        local lowerKey = key:lower()
        if lowerKey == "fireserver" or lowerKey == "fireclient" or lowerKey == "invokeserver" then
            return newcclosure(function(instanceSelf, ...)
                local isSelf = checkcaller()
                local args = {...}
                task.spawn(function()
                    processEvent(instanceSelf, key, args, isSelf)
                end)
                return originalResult(instanceSelf, ...)
            end)
        elseif lowerKey == "fire" and self:IsA("BindableEvent") then
            if self.Parent == game then
                return originalResult
            end
            return newcclosure(function(instanceSelf, ...)
                local isSelf = checkcaller()
                local args = {...}
                task.spawn(function()
                    processEvent(instanceSelf, key, args, isSelf)
                end)
                return originalResult(instanceSelf, ...)
            end)
        end
    end
    return originalResult
end))

-- ==================== INTERACTIONS ====================
ControlBtn.MouseButton1Click:Connect(function()
    controlMode = not controlMode
    if controlMode then
        ControlBtn.Text = "CONTROL: ON"
        ControlBtn.BackgroundColor3 = Color3.fromRGB(0, 170, 190)
        AntiSpamBtn.Visible = false
        BlockBtn.Visible = false
    else
        ControlBtn.Text = "CONTROL: OFF"
        ControlBtn.BackgroundColor3 = Color3.fromRGB(80, 80, 85)
        AntiSpamBtn.Visible = true
        BlockBtn.Visible = true
    end
    lastCount = -1
    saveSettings()
end)

DelBtn.MouseButton1Click:Connect(function()
    if currentSelectionGUID then
        local targetData = nil
        local foundInBanList = false
        for path, data in pairs(ManualBannedPaths) do
            if data.guid == currentSelectionGUID then
                targetData = {path = path, guid = data.guid}
                foundInBanList = true
                break
            end
        end
        if not foundInBanList then
            local nM = {}
            for _, m in ipairs(MainMemory) do
                if m.guid == currentSelectionGUID then targetData = m
                else nM[#nM + 1] = m end
            end
            if targetData then MainMemory = nM end
        end
        if targetData then
            if ManualBannedPaths[targetData.path] then
                ManualBannedPaths[targetData.path] = nil
            end
            AntiSpamCooldowns[targetData.path] = 0
            AntiSpamCounts[targetData.path] = 0
            if foundInBanList then feedback(DelBtn, "UNBANNED") else feedback(DelBtn, "DELETED") end
            lastCount = -1
            currentSelectionGUID = nil
            Details.Text = ""
            forceUpdateCanvas()
        end
    end
end)

BlockBtn.MouseButton1Click:Connect(function()
    if currentSelectionGUID then
        for i, d in ipairs(MainMemory) do
            if d.guid == currentSelectionGUID and not d.isSelf then
                ManualBannedPaths[d.path] = {
                    guid = d.guid,
                    type = d.type, path = d.path, argsStr = d.argsStr,
                    fullText = "MANUAL BANNED:\n\n" .. d.fullText,
                    fullTextPretty = "MANUAL BANNED:\n\n" .. d.fullTextPretty
                }
                local nM = {}
                for _, m in ipairs(MainMemory) do
                    if not (m.path == d.path and not m.isSelf) then nM[#nM + 1] = m end
                end
                MainMemory = nM
                lastCount = -1
                currentSelectionGUID = nil
                Details.Text = "Banned."
                forceUpdateCanvas()
                feedback(BlockBtn, "BANNED")
                break
            end
        end
    end
end)

MinBtn.MouseButton1Click:Connect(function()
    isMin = not isMin

    if isMin then
        ContentFrame.Visible = false
        TabBar.Visible = false
        ControlBtn.Visible = false
        SelfBtn.Visible = false
        AntiSpamBtn.Visible = false
        BlockBtn.Visible = false
        DelBtn.Visible = false
        if KeybindBtn then KeybindBtn.Visible = false end
        if ClearKeybindBtn then ClearKeybindBtn.Visible = false end

        setMainSizeKeepRight(250, 35, true)
        MinBtn.Text = "+"
    else
        setMainSizeKeepRight(820, 460, true, function()
            ContentFrame.Visible = true
            TabBar.Visible = true
            ControlBtn.Visible = true
            SelfBtn.Visible = true
            DelBtn.Visible = true
            if KeybindBtn then KeybindBtn.Visible = true end
            if ClearKeybindBtn then ClearKeybindBtn.Visible = true end
            if not controlMode then
                AntiSpamBtn.Visible = true
                BlockBtn.Visible = true
            end
        end)
        MinBtn.Text = "_"
        lastCount = -1
    end
end)

if not isMobile and KeybindBtn and ClearKeybindBtn then
    local currentKeybind = nil
    local isBinding = false
    KeybindBtn.MouseButton1Click:Connect(function()
        isBinding = true
        KeybindBtn.Text = "..."
    end)
    ClearKeybindBtn.MouseButton1Click:Connect(function()
        currentKeybind = nil
        KeybindBtn.Text = "BIND: NONE"
    end)
    UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        if isBinding then
            if input.UserInputType == Enum.UserInputType.Keyboard then
                currentKeybind = input.KeyCode
                isBinding = false
                KeybindBtn.Text = "BIND: " .. input.KeyCode.Name:upper()
            end
            return
        end
        if currentKeybind and input.KeyCode == currentKeybind then
            local events = getconnections(MinBtn.MouseButton1Click)
            for _, connection in ipairs(events) do
                connection:Fire()
            end
        end
    end)
end

-- ==================== BOTTOM BUTTONS ====================
local function createBotBtn(text, pos, size, color, parentOverride)
    local b = Instance.new("TextButton")
    b.Size = size or UDim2.new(0, 220, 0, 58)
    b.Position = pos
    b.BackgroundColor3 = color
    b.Text = text
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.SourceSansBold
    b.TextSize = 14
    b.BorderSizePixel = 0
    b.Parent = parentOverride or ContentFrame
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 4)
    c.Parent = b
    return b
end

local CopyArgsBtn = createBotBtn("COPY ARGS", UDim2.new(0, 205, 0, 256), UDim2.new(0, 95, 0, 55), Color3.fromRGB(45, 90, 45))
CopyArgsBtn.MouseButton1Click:Connect(function()
    local a = Details.Text:match("Args: (.-)\n\nScript")
    if a then
        setclipboard(a)
        feedback(CopyArgsBtn, "COPIED!")
    end
end)

local SortBtn = createBotBtn("SORT: " .. (sortArgs and "ON" or "OFF"),
    UDim2.new(0, 305, 0, 256), UDim2.new(0, 120, 0, 55),
    sortArgs and Color3.fromRGB(0, 140, 140) or Color3.fromRGB(80, 80, 85))
SortBtn.MouseButton1Click:Connect(function()
    sortArgs = not sortArgs
    SortBtn.Text = "SORT: " .. (sortArgs and "ON" or "OFF")
    SortBtn.BackgroundColor3 = sortArgs and Color3.fromRGB(0, 140, 140) or Color3.fromRGB(80, 80, 85)
    updateDetailsView()
    saveSettings()
end)

local CopyScriptBtn = createBotBtn("COPY SCRIPT", UDim2.new(0, 205, 0, 318), nil, Color3.fromRGB(60, 60, 120))
CopyScriptBtn.MouseButton1Click:Connect(function()
    local s = Details.Text:match("Script:\n(.*)")
    if s then
        setclipboard(s)
        feedback(CopyScriptBtn, "COPIED!")
    end
end)

local ClearLogBtn = createBotBtn("CLEAR LOG", UDim2.new(0, 432, 0, 256), UDim2.new(0, 108, 0, 55), Color3.fromRGB(80, 80, 85))
ClearLogBtn.MouseButton1Click:Connect(function()
    local nM = {}
    for _, m in ipairs(MainMemory) do if m.isSelf then nM[#nM + 1] = m end end
    MainMemory = nM
    lastCount = -1
    feedback(ClearLogBtn, "CLEARED")
end)

local ClearSelfBtn = createBotBtn("CLEAR SELF", UDim2.new(0, 544, 0, 256), UDim2.new(0, 108, 0, 55), Color3.fromRGB(100, 80, 60))
ClearSelfBtn.MouseButton1Click:Connect(function()
    local nM = {}
    for _, m in ipairs(MainMemory) do if not m.isSelf then nM[#nM + 1] = m end end
    MainMemory = nM
    lastCount = -1
    feedback(ClearSelfBtn, "CLEARED")
end)

local ExecuteBtn = createBotBtn("EXECUTE", UDim2.new(0, 432, 0, 318), nil, Color3.fromRGB(120, 60, 60))
ExecuteBtn.MouseButton1Click:Connect(function()
    local s = Details.Text:match("Script:\n(.*)") or Details.Text
    if s and s ~= "" then
        local f = loadstring(s)
        if f then
            task.spawn(f)
            feedback(ExecuteBtn, "EXECUTED!")
        end
    end
end)

-- Новые кнопки для Event Loop
StartLoopBtn = createBotBtn("START LOOP", UDim2.new(0, 432, 0, 256), UDim2.new(0, 108, 0, 55), Color3.fromRGB(50, 150, 50))
StartLoopBtn.Visible = false

SelectLoopTimeBox = Instance.new("TextBox")
SelectLoopTimeBox.Size = UDim2.new(0, 108, 0, 55)
SelectLoopTimeBox.Position = UDim2.new(0, 544, 0, 256)
SelectLoopTimeBox.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
SelectLoopTimeBox.Text = "1"
SelectLoopTimeBox.PlaceholderText = "Select loop time"
SelectLoopTimeBox.TextColor3 = Color3.new(1, 1, 1)
SelectLoopTimeBox.Font = Enum.Font.SourceSansBold
SelectLoopTimeBox.TextSize = 14
SelectLoopTimeBox.BorderSizePixel = 0
SelectLoopTimeBox.Visible = false
SelectLoopTimeBox.Parent = ContentFrame
local sltCorner = Instance.new("UICorner")
sltCorner.CornerRadius = UDim.new(0, 4)
sltCorner.Parent = SelectLoopTimeBox

StopLoopBtn = createBotBtn("STOP LOOP", UDim2.new(0, 432, 0, 256), UDim2.new(0, 220, 0, 55), Color3.fromRGB(180, 50, 50))
StopLoopBtn.Visible = false

SelfBtn.MouseButton1Click:Connect(function()
    selfMode = not selfMode
    SelfBtn.Text = "SELF: " .. (selfMode and "ON" or "OFF")
    SelfBtn.BackgroundColor3 = selfMode and Color3.fromRGB(45, 90, 45) or Color3.fromRGB(150, 50, 50)
    lastCount = -1
    saveSettings()
end)

AntiSpamBtn.MouseButton1Click:Connect(function()
    antiSpam = not antiSpam
    AntiSpamBtn.Text = "ANTI-SPAM: " .. (antiSpam and "ON" or "OFF")
    AntiSpamBtn.BackgroundColor3 = antiSpam and Color3.fromRGB(180, 150, 40) or Color3.fromRGB(80, 80, 85)
    saveSettings()
end)

-- ==================== EVENT LOOP LOGIC ====================
local function updateLoopListUI()
    for _, v in pairs(LoopListScroll:GetChildren()) do
        if v:IsA("TextButton") then v:Destroy() end
    end
    for guid, data in pairs(activeLoops) do
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, -6, 0, 25)
        b.BackgroundColor3 = (currentLoopGUID == guid) and Color3.fromRGB(200, 180, 50) or Color3.fromRGB(80, 70, 20)
        b.TextColor3 = Color3.new(1, 1, 1)
        b.Font = Enum.Font.SourceSansBold
        b.TextSize = 10
        b.BorderSizePixel = 0
        b.ClipsDescendants = true
        b.Text = " [L] " .. data.name
        b.Parent = LoopListScroll
        
        b.MouseButton1Click:Connect(function()
            currentLoopGUID = guid
            updateLoopListUI()
            updateEventLoopInfoUI()
            StartLoopBtn.Visible = false
            SelectLoopTimeBox.Visible = false
            StopLoopBtn.Visible = true
        end)
    end
end

local function updateEventLoopInfoUI()
    if not eventLoopMode then return end
    if currentLoopGUID and activeLoops[currentLoopGUID] then
        local loop = activeLoops[currentLoopGUID]
        loopSelEventLabel.Text = "Selected event: " .. loop.name
        loopSelTimeLabel.Text = "Selected time: " .. tostring(loop.interval) .. "s | Runs: " .. tostring(loop.count)
        loopSelArgsLabel.Text = "Path: " .. loop.path .. "\n\nArguments:\n" .. loop.argsStr
    elseif currentSelectionGUID then
        local found = false
        for _, d in ipairs(MainMemory) do
            if d.guid == currentSelectionGUID then
                loopSelEventLabel.Text = "Selected event: " .. d.name
                loopSelTimeLabel.Text = "Selected time: 1"
                loopSelArgsLabel.Text = "Path: " .. d.path .. "\n\nArguments:\n" .. d.argsStr
                found = true
                break
            end
        end
        if not found then
            loopSelEventLabel.Text = "Selected event: None"
            loopSelTimeLabel.Text = "Selected time: 1"
            loopSelArgsLabel.Text = "Arguments:"
        end
    else
        loopSelEventLabel.Text = "Selected event: None"
        loopSelTimeLabel.Text = "Selected time: 1"
        loopSelArgsLabel.Text = "Arguments:"
    end
end

EventLoopBtn.MouseButton1Click:Connect(function()
    eventLoopMode = not eventLoopMode
    if eventLoopMode then
        EventLoopBtn.BackgroundColor3 = Color3.fromRGB(255, 200, 50)
        DetailsScroll.Visible = false
        EventLoopInfoFrame.Visible = true
        ClearLogBtn.Visible = false
        ClearSelfBtn.Visible = false
        StartLoopBtn.Visible = true
        SelectLoopTimeBox.Visible = true
        StopLoopBtn.Visible = false
        currentLoopGUID = nil
        updateEventLoopInfoUI()
        updateLoopListUI()
    else
        EventLoopBtn.BackgroundColor3 = Color3.fromRGB(150, 130, 30)
        DetailsScroll.Visible = true
        EventLoopInfoFrame.Visible = false
        ClearLogBtn.Visible = true
        ClearSelfBtn.Visible = true
        StartLoopBtn.Visible = false
        SelectLoopTimeBox.Visible = false
        StopLoopBtn.Visible = false
    end
end)

StartLoopBtn.MouseButton1Click:Connect(function()
    if not currentSelectionGUID then return end
    local targetData = nil
    for _, d in ipairs(MainMemory) do
        if d.guid == currentSelectionGUID then
            targetData = d
            break
        end
    end
    if not targetData then return end
    
    local timeVal = tonumber(SelectLoopTimeBox.Text)
    if not timeVal or timeVal <= 0 then
        feedback(StartLoopBtn, "INVALID TIME!")
        return
    end

    local scriptStr = targetData.fullText:match("Script:\n(.*)") or ""
    if scriptStr == "" then return end

    local guid = generateGUID()
    local loopData = {
        guid = guid,
        name = targetData.name,
        path = targetData.path,
        argsStr = targetData.argsStr,
        interval = timeVal,
        count = 0,
        running = true
    }
    activeLoops[guid] = loopData

    task.spawn(function()
        while loopData.running do
            task.wait(loopData.interval)
            if not loopData.running then break end
            local func = loadstring(scriptStr)
            if func then
                pcall(func)
                loopData.count = loopData.count + 1
                if currentLoopGUID == guid and eventLoopMode then
                    updateEventLoopInfoUI()
                end
            end
        end
    end)

    updateLoopListUI()
    feedback(StartLoopBtn, "STARTED!")
end)

StopLoopBtn.MouseButton1Click:Connect(function()
    if currentLoopGUID and activeLoops[currentLoopGUID] then
        activeLoops[currentLoopGUID].running = false
        activeLoops[currentLoopGUID] = nil
        currentLoopGUID = nil
        updateLoopListUI()
        updateEventLoopInfoUI()
        StartLoopBtn.Visible = true
        SelectLoopTimeBox.Visible = true
        StopLoopBtn.Visible = false
        feedback(StopLoopBtn, "STOPPED!")
    end
end)

-- ==================== SETTINGS PANEL ====================
local SettingsPanel = Instance.new("Frame")
SettingsPanel.Name = "SettingsPanel"
SettingsPanel.Size = UDim2.new(1, 0, 1, 0)
SettingsPanel.Position = UDim2.new(0, 0, 0, 0)
SettingsPanel.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
SettingsPanel.BorderSizePixel = 0
SettingsPanel.Visible = false
SettingsPanel.ZIndex = 15
SettingsPanel.Parent = ContentFrame

local settingsScroll = Instance.new("ScrollingFrame")
settingsScroll.Size = UDim2.new(1, 0, 1, 0)
settingsScroll.Position = UDim2.new(0, 0, 0, 0)
settingsScroll.BackgroundTransparency = 1
settingsScroll.BorderSizePixel = 0
settingsScroll.ScrollBarThickness = 4
settingsScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
settingsScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
settingsScroll.Parent = SettingsPanel

local settingsList = Instance.new("UIListLayout")
settingsList.SortOrder = Enum.SortOrder.LayoutOrder
settingsList.Padding = UDim.new(0, 8)
settingsList.Parent = settingsScroll

local settingsPad = Instance.new("UIPadding")
settingsPad.PaddingTop = UDim.new(0, 12)
settingsPad.PaddingLeft = UDim.new(0, 14)
settingsPad.PaddingRight = UDim.new(0, 14)
settingsPad.PaddingBottom = UDim.new(0, 12)
settingsPad.Parent = settingsScroll

local SettingsTitle = Instance.new("TextLabel")
SettingsTitle.Size = UDim2.new(1, 0, 0, 26)
SettingsTitle.BackgroundTransparency = 1
SettingsTitle.Text = "SETTINGS"
SettingsTitle.TextColor3 = Color3.fromRGB(180, 180, 210)
SettingsTitle.Font = Enum.Font.SourceSansBold
SettingsTitle.TextSize = 13
SettingsTitle.TextXAlignment = Enum.TextXAlignment.Left
SettingsTitle.LayoutOrder = 0
SettingsTitle.Parent = settingsScroll

local function createToggleRow(label, initialState, activeColor, onToggle, order)
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, 0, 0, 38)
    row.BackgroundColor3 = initialState and activeColor or Color3.fromRGB(40, 40, 45)
    row.Text = ""
    row.BorderSizePixel = 0
    row.LayoutOrder = order
    row.Parent = settingsScroll
    local rc = Instance.new("UICorner")
    rc.CornerRadius = UDim.new(0, 6)
    rc.Parent = row
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -24, 1, 0)
    lbl.Position = UDim2.new(0, 14, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label .. ": " .. (initialState and "ON" or "OFF")
    lbl.TextColor3 = Color3.new(1, 1, 1)
    lbl.Font = Enum.Font.SourceSansBold
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row
    row.MouseButton1Click:Connect(function()
        local state = onToggle()
        row.BackgroundColor3 = state and activeColor or Color3.fromRGB(40, 40, 45)
        lbl.Text = label .. ": " .. (state and "ON" or "OFF")
        saveSettings()
    end)
    return row
end

createToggleRow("FS SPY (FireServer)", spyFS, Color3.fromRGB(130, 70, 220), function()
    spyFS = not spyFS
    return spyFS
end, 1)

createToggleRow("FC SPY (FireClient)", spyFC, Color3.fromRGB(50, 150, 255), function()
    spyFC = not spyFC
    return spyFC
end, 2)

createToggleRow("IS SPY (InvokeServer)", spyIS, Color3.fromRGB(255, 150, 50), function()
    spyIS = not spyIS
    return spyIS
end, 3)

createToggleRow("BE SPY (BindableEvent)", spyBE, Color3.fromRGB(50, 200, 150), function()
    spyBE = not spyBE
    return spyBE
end, 4)

local scaleRow = Instance.new("TextButton")
scaleRow.Size = UDim2.new(1, 0, 0, 38)
scaleRow.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
scaleRow.Text = ""
scaleRow.BorderSizePixel = 0
scaleRow.LayoutOrder = 5
scaleRow.Parent = settingsScroll

local src = Instance.new("UICorner")
src.CornerRadius = UDim.new(0, 6)
src.Parent = scaleRow

local sLbl = Instance.new("TextLabel")
sLbl.Size = UDim2.new(1, -24, 1, 0)
sLbl.Position = UDim2.new(0, 14, 0, 0)
sLbl.BackgroundTransparency = 1
sLbl.Text = "UI SCALE: " .. tostring(math.floor(scaleModes[scaleIdx] * 100 + 0.5)) .. "%"
sLbl.TextColor3 = Color3.new(1, 1, 1)
sLbl.Font = Enum.Font.SourceSansBold
sLbl.TextSize = 13
sLbl.TextXAlignment = Enum.TextXAlignment.Left
sLbl.Parent = scaleRow

scaleRow.MouseButton1Click:Connect(function()
    scaleIdx = (scaleIdx % #scaleModes) + 1
    local newS = scaleModes[scaleIdx]
    updateScale(newS)
    sLbl.Text = "UI SCALE: " .. tostring(math.floor(newS * 100 + 0.5)) .. "%"
end)

createToggleRow("SAVE SETTINGS", saveSettingsEnabled, Color3.fromRGB(200, 100, 220), function()
    saveSettingsEnabled = not saveSettingsEnabled
    if saveSettingsEnabled then
        saveSettings()
    else
        if hasFileIO then
            local data = {
                saveEnabled = false,
                spyFS = spyFS, spyFC = spyFC, spyIS = spyIS, spyBE = spyBE,
                sortArgs = sortArgs, selfMode = selfMode,
                controlMode = controlMode, antiSpam = antiSpam,
            }
            pcall(function() writefile(SETTINGS_FILE, HttpService:JSONEncode(data)) end)
        end
    end
    return saveSettingsEnabled
end, 6)

-- ==================== INFO PANEL ====================
local InfoPanel = Instance.new("Frame")
InfoPanel.Name = "InfoPanel"
InfoPanel.Size = UDim2.new(1, 0, 1, 0)
InfoPanel.Position = UDim2.new(0, 0, 0, 0)
InfoPanel.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
InfoPanel.BorderSizePixel = 0
InfoPanel.Visible = false
InfoPanel.ZIndex = 15
InfoPanel.Parent = ContentFrame

local infoScroll = Instance.new("ScrollingFrame")
infoScroll.Size = UDim2.new(1, 0, 1, 0)
infoScroll.Position = UDim2.new(0, 0, 0, 0)
infoScroll.BackgroundTransparency = 1
infoScroll.BorderSizePixel = 0
infoScroll.ScrollBarThickness = 4
infoScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
infoScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
infoScroll.Parent = InfoPanel

local infoPad = Instance.new("UIPadding")
infoPad.PaddingTop = UDim.new(0, 12)
infoPad.PaddingLeft = UDim.new(0, 14)
infoPad.PaddingRight = UDim.new(0, 14)
infoPad.PaddingBottom = UDim.new(0, 12)
infoPad.Parent = infoScroll

local infoText = Instance.new("TextLabel")
infoText.Size = UDim2.new(1, 0, 0, 1000)
infoText.BackgroundTransparency = 1
infoText.TextColor3 = Color3.fromRGB(220, 220, 220)
infoText.Font = Enum.Font.Code
infoText.TextSize = 13
infoText.TextXAlignment = Enum.TextXAlignment.Left
infoText.TextYAlignment = Enum.TextYAlignment.Top
infoText.TextWrapped = true
infoText.Parent = infoScroll

infoText.Text = [[============================
KRALLDEN SPY - FEATURE GUIDE
============================

[SETTINGS MENU]
- FS SPY: Intercepts RemoteEvents (FireServer)
- FC SPY: Intercepts RemoteEvents (FireClient)
- IS SPY: Intercepts RemoteFunctions (InvokeServer)
- BE SPY: Intercepts BindableEvents (Fire)
- SAVE SETTINGS: Saves your current configuration to a file so it persists across sessions.
- UI SCALE: Adjust the size of the menu (100%, 75%, 50%).

Intercepted events will appear in the list on the left.

[TOP BUTTONS]
- CONTROL (ON/OFF): Primary mode. When ON, events from the same path will only appear once in the list (e.g., game.ReplicatedStorage.Event appears only once).
  When OFF, events from the same path will appear only if they have different arguments. Anti-Spam and Block Event buttons become available.
- ANTI-SPAM: When Control is OFF, this will automatically ban spamming events by moving them to the BAN LIST.
- BLOCK EVENT: When Control is OFF, manually move selected events to the BAN LIST (useful for frequent events with garbage arguments).
- DEL BTN: If an event is selected from the normal list, it deletes it (unblocks the path). If selected from the BAN LIST, it unbans it.
- SELF (ON/OFF): Filters events triggered by you. When ON, it groups them by path. When OFF, it groups them by arguments (similar to Control but for your own events).
- BIND: (PC only) Bind a key to open/close the menu.

[BOTTOM BUTTONS]
- COPY ARGS: Copies the event arguments to the clipboard.
- SORT: Sorts the event arguments with new lines (useful for events with a large number of arguments).
- COPY SCRIPT: Copies the ready-to-execute script to the clipboard.
- EXECUTE: Automatically injects the ready script (no need to copy-paste).
- CLEAR LOG: Clears the entire normal event list.
- CLEAR SELF: Clears all events triggered by you from the log.

[EVENT LOOP]
- Click the yellow "EVENT LOOP" button above the ban list to open the loop menu.
- Select an event from the main list, enter the desired interval (in seconds) in the "Select loop time" box, and click "START LOOP".
- The loop will automatically fire the event at the specified interval. It will appear in the Event Loop list.
- Click a loop in the list to view its stats (Path, Cooldown, Args, Runs).
- While a loop is selected, a large "STOP LOOP" button will replace the start controls, allowing you to terminate it.

[TEXT BOX - CENTER]
You can edit this text box! You can change the event arguments directly, click EXECUTE, and see the result.

P.S. When you execute an event, it appears in the list as a GREEN button with the letter "S" (Self).]]

local function updateInfoHeight()
    local width = infoScroll.AbsoluteSize.X - 35
    if width <= 0 then width = 413 end
    local size = TextService:GetTextSize(infoText.Text, infoText.TextSize, infoText.Font, Vector2.new(width, math.huge))
    infoText.Size = UDim2.new(1, 0, 0, size.Y + 40)
end
infoScroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateInfoHeight)
infoText:GetPropertyChangedSignal("Text"):Connect(updateInfoHeight)
updateInfoHeight()

-- ==================== TAB SWITCHING ====================
local function updateTabVisuals()
    SettingsPanel.Visible = false
    InfoPanel.Visible = false
    LogTabBtn.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
    LogTabBtn.TextColor3 = Color3.fromRGB(200, 200, 200)
    SettingsTabBtn.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
    SettingsTabBtn.TextColor3 = Color3.fromRGB(200, 200, 200)
    InfoTabBtn.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
    InfoTabBtn.TextColor3 = Color3.fromRGB(200, 200, 200)

    if activeTabName == "LOG" then
        LogTabBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 100)
        LogTabBtn.TextColor3 = Color3.new(1, 1, 1)
    elseif activeTabName == "SETTINGS" then
        SettingsPanel.Visible = true
        SettingsTabBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 100)
        SettingsTabBtn.TextColor3 = Color3.new(1, 1, 1)
    elseif activeTabName == "INFO" then
        InfoPanel.Visible = true
        InfoTabBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 100)
        InfoTabBtn.TextColor3 = Color3.new(1, 1, 1)
    end
end

LogTabBtn.MouseButton1Click:Connect(function()
    activeTabName = "LOG"
    updateTabVisuals()
    -- Возвращаем кнопки при переключении на LOG
    if eventLoopMode then
        DetailsScroll.Visible = false
        EventLoopInfoFrame.Visible = true
        ClearLogBtn.Visible = false
        ClearSelfBtn.Visible = false
        StartLoopBtn.Visible = true
        SelectLoopTimeBox.Visible = true
        StopLoopBtn.Visible = false
    else
        DetailsScroll.Visible = true
        EventLoopInfoFrame.Visible = false
        ClearLogBtn.Visible = true
        ClearSelfBtn.Visible = true
        StartLoopBtn.Visible = false
        SelectLoopTimeBox.Visible = false
        StopLoopBtn.Visible = false
    end
end)

SettingsTabBtn.MouseButton1Click:Connect(function()
    activeTabName = "SETTINGS"
    updateTabVisuals()
end)

InfoTabBtn.MouseButton1Click:Connect(function()
    activeTabName = "INFO"
    updateTabVisuals()
end)
updateTabVisuals()

-- ==================== RENDER LOOP ====================
task.spawn(function()
    while task.wait(0.5) do
        if not ContentFrame or not ContentFrame.Visible then continue end

        local currentRedCount = 0
        for _ in pairs(ManualBannedPaths) do currentRedCount = currentRedCount + 1 end
        if currentRedCount ~= lastRedCount then
            lastRedCount = currentRedCount
            updateRedListUI()
        end

        if #MainMemory == lastCount then continue end
        lastCount = #MainMemory

        local sortedMemory = {}
        for _, d in ipairs(MainMemory) do if d.isSelf then sortedMemory[#sortedMemory + 1] = d end end
        for _, d in ipairs(MainMemory) do if not d.isSelf then sortedMemory[#sortedMemory + 1] = d end end

        local currentButtons = {}
        for _, v in pairs(Scroll:GetChildren()) do
            if v:IsA("TextButton") then
                table.insert(currentButtons, v)
            end
        end

        if #currentButtons > #sortedMemory then
            for i = #sortedMemory + 1, #currentButtons do
                currentButtons[i]:Destroy()
                currentButtons[i] = nil
            end
        end

        for i, d in ipairs(sortedMemory) do
            local b = currentButtons[i]
            if not b then
                b = Instance.new("TextButton")
                b.TextColor3 = Color3.new(1, 1, 1)
                b.BorderSizePixel = 0
                b.ClipsDescendants = true
                b.Parent = Scroll
                local bcorner = Instance.new("UICorner")
                bcorner.CornerRadius = UDim.new(0, 4)
                bcorner.Parent = b
                b.MouseButton1Click:Connect(function()
                    local buttonGUID = b:GetAttribute("GUID")
                    if buttonGUID then
                        currentSelectionGUID = buttonGUID
                        currentLoopGUID = nil
                        updateDetailsView()
                        refreshSelectionColors()
                        if eventLoopMode then
                            updateEventLoopInfoUI()
                            StartLoopBtn.Visible = true
                            SelectLoopTimeBox.Visible = true
                            StopLoopBtn.Visible = false
                        end
                    end
                end)
            end
            b.Size = UDim2.new(1, -6, 0, 30)
            b.LayoutOrder = i

            local cleanName = d.name:match("[^%.%[%]]+$") or d.name
            cleanName = cleanName:gsub('^"', ''):gsub('"$', ''):gsub('%]$', '')
            
            b.Text = string.format("[%s]%s %s", d.type, (d.isSelf and " [S]" or ""), cleanName)

            if currentSelectionGUID == d.guid then
                b.BackgroundColor3 = Color3.fromRGB(100, 50, 200)
            else
                b.BackgroundColor3 = d.isSelf and Color3.fromRGB(45, 90, 45) or Color3.fromRGB(40, 40, 45)
            end
            b:SetAttribute("GUID", d.guid)
            b:SetAttribute("IsSelf", d.isSelf)
        end
    end
end)

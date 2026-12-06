-- Its actually first try to make own script
-- for people xdd i dont obfuscate code cuz 
-- i dont need it its works when you stepped 
-- on wrap here on wrap workshop on xmas event 
-- location and press start
local CONFIG = {
    Title        = "Beako Auto Wrap",
    Width        = 300,
    ToggleKey    = Enum.KeyCode.RightControl,

    PreloadDelay = 2, 
    LoadTime     = 4, 

    Bg       = Color3.fromRGB(12, 12, 14),
    BgTr     = 0.12,
    Panel    = Color3.fromRGB(26, 26, 30),
    PanelTr  = 0.25,
    Stroke   = Color3.fromRGB(95, 95, 102),
    StrokeTr = 0.45,

    Text    = Color3.fromRGB(228, 225, 218),
    TextDim = Color3.fromRGB(150, 146, 140),

    Green = Color3.fromRGB(120, 200, 125),
    Red   = Color3.fromRGB(235, 120, 110),
    Amber = Color3.fromRGB(220, 175, 95),

    ClickDelay = 0.00,
    ScanDelay  = 0.000,

    LogMax    = 6,
    LogEntryH = 15,

    FontTitle = Enum.Font.GothamBold,
    FontBtn   = Enum.Font.GothamBold,
    FontBody  = Enum.Font.GothamMedium,
    FontLog   = Enum.Font.Code,
}

local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService       = game:GetService("RunService")
local player           = game:GetService("Players").LocalPlayer
local playerGui        = player:WaitForChild("PlayerGui")
local env              = (getgenv and getgenv()) or _G

if env.__XmasAutoClicker then
    pcall(env.__XmasAutoClicker.destroy)
    env.__XmasAutoClicker = nil
end

local alive = true
local currentRun, runCounter = nil, 0
local loopThread, gui
local conns, pulses = {}, {}
local api = {}

local function track(c)
    conns[#conns + 1] = c
    return c
end

local function destroy()
    if not alive then return end
    alive = false
    currentRun = nil
    if loopThread then pcall(task.cancel, loopThread); loopThread = nil end
    for _, p in ipairs(pulses) do pcall(function() p:Cancel() end) end
    table.clear(pulses)
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    table.clear(conns)
    if gui then pcall(function() gui:Destroy() end) end
    if env.__XmasAutoClicker == api then env.__XmasAutoClicker = nil end
end
api.destroy = destroy
env.__XmasAutoClicker = api

local function tween(o, t, props, style, dir)
    local tw = TweenService:Create(
        o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props
    )
    tw:Play()
    return tw
end

local function loopTween(o, t, props)
    local tw = TweenService:Create(
        o, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), props
    )
    tw:Play()
    return tw
end

local function new(class, props, parent)
    local inst = Instance.new(class)
    for k, v in pairs(props) do inst[k] = v end
    inst.Parent = parent
    return inst
end

local function corner(parent, r)
    return new("UICorner", { CornerRadius = UDim.new(0, r) }, parent)
end

local function stroke(parent, color, tr)
    return new("UIStroke", {
        Color = color, Transparency = tr, Thickness = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, parent)
end

local function label(parent, props)
    local p = {
        BackgroundTransparency = 1,
        TextStrokeTransparency = 1,
        Font = CONFIG.FontBody,
        TextSize = 12,
        TextColor3 = CONFIG.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
    }
    for k, v in pairs(props) do p[k] = v end
    return new("TextLabel", p, parent)
end

local function collect(root)
    local list = {}
    local function add(d)
        local g = {}
        if d:IsA("GuiObject") and d.BackgroundTransparency < 1 then
            g.BackgroundTransparency = d.BackgroundTransparency
        end
        if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.TextTransparency < 1 then
            g.TextTransparency = d.TextTransparency
        end
        if d:IsA("UIStroke") and d.Transparency < 1 then
            g.Transparency = d.Transparency
        end
        if next(g) then list[#list + 1] = { d, g } end
    end
    add(root)
    for _, d in ipairs(root:GetDescendants()) do add(d) end
    return list
end

local function appear(obj, delay, fromScale)
    local sc = obj:FindFirstChildOfClass("UIScale") or new("UIScale", {}, obj)
    local list = collect(obj)
    sc.Scale = fromScale or 0.88
    for _, it in ipairs(list) do
        for k in pairs(it[2]) do it[1][k] = 1 end
    end
    task.delay(delay or 0, function()
        if not alive then return end
        tween(sc, 0.45, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        for _, it in ipairs(list) do tween(it[1], 0.3, it[2]) end
    end)
end

local function fadeOut(root, t)
    for _, it in ipairs(collect(root)) do
        local goal = {}
        for k in pairs(it[2]) do goal[k] = 1 end
        tween(it[1], t, goal)
    end
end

local swapTokens = setmetatable({}, { __mode = "k" })
local function swapText(obj, text)
    swapTokens[obj] = (swapTokens[obj] or 0) + 1
    local tok = swapTokens[obj]
    tween(obj, 0.1, { TextTransparency = 1 })
    task.delay(0.1, function()
        if not alive or swapTokens[obj] ~= tok then return end
        obj.Text = text
        tween(obj, 0.18, { TextTransparency = 0 })
    end)
end

local function makeDraggable(handle, target, onStart, onEnd)
    local dragging, dragInput, isMouse = false, nil, false
    local startPointer, startPos, stepConn

    local function pointer()
        if isMouse then return UserInputService:GetMouseLocation() end
        return Vector2.new(dragInput.Position.X, dragInput.Position.Y)
    end

    local function finish()
        if not dragging then return end
        dragging = false
        if stepConn then stepConn:Disconnect(); stepConn = nil end
        if onEnd then onEnd() end
    end

    track(handle.InputBegan:Connect(function(input)
        if dragging then return end
        local t = input.UserInputType
        if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end

        dragging = true
        dragInput = input
        isMouse = (t == Enum.UserInputType.MouseButton1)
        startPointer = pointer()
        startPos = target.Position
        if onStart then onStart() end

        stepConn = track(RunService.RenderStepped:Connect(function()
            if not dragging then return end
            if isMouse and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
                finish()
                return
            end
            local d = pointer() - startPointer
            target.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y
            )
        end))
    end))

    track(UserInputService.InputEnded:Connect(function(input)
        if not dragging then return end
        if input == dragInput
        or (isMouse and input.UserInputType == Enum.UserInputType.MouseButton1) then
            finish()
        end
    end))
end

local logFrame
local logSeq, logEntries = 0, {}

local LOG_COLORS = {
    info    = Color3.fromRGB(165, 160, 154),
    success = Color3.fromRGB(120, 200, 125),
    warn    = Color3.fromRGB(220, 175, 95),
    error   = Color3.fromRGB(235, 120, 110),
}
local LOG_ICONS = { info = "•", success = "✓", warn = "!", error = "×" }

local function esc(s)
    return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function log(msg, kind)
    kind = kind or "info"
    local stamp = os.date("%H:%M:%S")
    if not alive or not (logFrame and logFrame.Parent) then return end

    local col = LOG_COLORS[kind]
    logSeq += 1

    local slot = new("Frame", {
        LayoutOrder = logSeq,
        Size = UDim2.new(1, 0, 0, CONFIG.LogEntryH),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
    }, logFrame)

    local txt = label(slot, {
        Size = UDim2.new(1, 0, 1, 0),
        Position = UDim2.fromOffset(-12, 0),
        Font = CONFIG.FontLog,
        TextSize = 11,
        RichText = true,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextColor3 = col,
        TextTransparency = 1,
        Text = ('<font color="#%s">%s</font> <font color="#%s">%s</font>  %s'):format(
            col:ToHex(), LOG_ICONS[kind], CONFIG.TextDim:ToHex(), stamp, esc(msg)
        ),
    })
    tween(txt, 0.28, { Position = UDim2.fromOffset(0, 0), TextTransparency = 0 },
        Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

    logEntries[#logEntries + 1] = { slot = slot, txt = txt }
    while #logEntries > CONFIG.LogMax do
        local old = table.remove(logEntries, 1)
        tween(old.txt, 0.15, { TextTransparency = 1, Position = UDim2.fromOffset(12, 0) })
        tween(old.slot, 0.2, { Size = UDim2.new(1, 0, 0, 0) })
        task.delay(0.22, function() old.slot:Destroy() end)
    end
end


if CONFIG.PreloadDelay > 0 then task.wait(CONFIG.PreloadDelay) end
if not alive then return end

local function guiParent()
    local ok, h = pcall(function() return gethui and gethui() end)
    if ok and typeof(h) == "Instance" then return h end
    return playerGui
end

local parent = guiParent()
for _, p in ipairs({ parent, playerGui }) do
    local old = p:FindFirstChild("XmasAutoClickerGui")
    if old then old:Destroy() end
end

gui = new("ScreenGui", {
    Name = "XmasAutoClickerGui",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 2147483647,
}, parent)

track(gui.AncestryChanged:Connect(function(_, p)
    if not p then destroy() end
end))
track(gui:GetPropertyChangedSignal("Enabled"):Connect(function()
    if alive and not gui.Enabled then gui.Enabled = true end
end))

local W = CONFIG.Width

local loading = new("Frame", {
    Name = "Loading",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(W, 92),
    BackgroundColor3 = CONFIG.Bg,
    BackgroundTransparency = CONFIG.BgTr,
    BorderSizePixel = 0,
    ClipsDescendants = true,
}, gui)
corner(loading, 12)
stroke(loading, CONFIG.Stroke, CONFIG.StrokeTr)

local function snowflake()
    local size = math.random(2, 4)
    local f = new("Frame", {
        Size = UDim2.fromOffset(size, size),
        Position = UDim2.new(math.random(), 0, 0, -6),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.55 + math.random() * 0.3,
        BorderSizePixel = 0,
    }, loading)
    corner(f, 99)
    local function fall()
        if not alive or not f.Parent then return end
        local x = math.random()
        f.Position = UDim2.new(x, 0, 0, -6)
        local tw = tween(f, 2.2 + math.random() * 2, {
            Position = UDim2.new(math.clamp(x + (math.random() - 0.5) * 0.2, 0, 1), 0, 1, 6),
        }, Enum.EasingStyle.Linear)
        tw.Completed:Connect(fall)
    end
    task.delay(math.random() * 2, fall)
end
for _ = 1, 12 do snowflake() end

local titleLbl = label(loading, {
    Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 20),
    Text = CONFIG.Title, Font = CONFIG.FontTitle, TextSize = 15, TextColor3 = Color3.new(1, 1, 1),
})
new("UIGradient", {
    Color = ColorSequence.new(Color3.fromRGB(160, 225, 160), Color3.fromRGB(245, 150, 140)),
}, titleLbl)

local loadMsg = label(loading, {
    Position = UDim2.fromOffset(14, 36), Size = UDim2.new(1, -70, 0, 16),
    Text = "Starting...", TextColor3 = CONFIG.TextDim,
})
local pctLbl = label(loading, {
    AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 36),
    Size = UDim2.fromOffset(50, 16), Text = "0%", TextColor3 = CONFIG.TextDim,
    TextXAlignment = Enum.TextXAlignment.Right,
})

local barBg = new("Frame", {
    Position = UDim2.new(0, 14, 1, -24), Size = UDim2.new(1, -28, 0, 5),
    BackgroundColor3 = Color3.fromRGB(50, 50, 56), BackgroundTransparency = 0.2,
    BorderSizePixel = 0,
}, loading)
corner(barBg, 99)

local barFill = new("Frame", {
    Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(110, 200, 118), BorderSizePixel = 0,
}, barBg)
corner(barFill, 99)

local shimmer = new("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(190, 190, 190)),
        ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 190, 190)),
    }),
    Offset = Vector2.new(-1, 0),
}, barFill)
do
    local tw = TweenService:Create(
        shimmer, TweenInfo.new(1.1, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, false),
        { Offset = Vector2.new(1, 0) }
    )
    pulses[#pulses + 1] = tw
    tw:Play()
end

track(barFill:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
    local w = barBg.AbsoluteSize.X
    if w > 0 then
        pctLbl.Text = ("%d%%"):format(math.floor(barFill.AbsoluteSize.X / w * 100 + 0.5))
    end
end))

appear(loading, 0, 0.85)
local loadScale = loading:FindFirstChildOfClass("UIScale")
task.wait(0.6)
if not alive then return end

local TARGET_COLOR = Color3.fromRGB(63, 36, 44)
local CHECK_CHILD_FRAMES = 2
local BUTTONS_TEXTBTNS   = 4

local function isColorEqual(c, t, eps)
    eps = eps or 0.01
    return math.abs(c.R - t.R) < eps and math.abs(c.G - t.G) < eps and math.abs(c.B - t.B) < eps
end

local function countChildrenOfClass(p, className)
    local n = 0
    for _, ch in ipairs(p:GetChildren()) do
        if ch:IsA(className) then n += 1 end
    end
    return n
end

local function findWrap(xmas)
    for _, ch in ipairs(xmas:GetChildren()) do
        if ch:IsA("GuiObject") and isColorEqual(ch.BackgroundColor3, TARGET_COLOR) then
            return ch
        end
    end
    for _, ch in ipairs(xmas:GetChildren()) do
        if ch:IsA("GuiObject") then
            local hasCheck, hasButtons = false, false
            for _, sub in ipairs(ch:GetChildren()) do
                if countChildrenOfClass(sub, "Frame") == CHECK_CHILD_FRAMES
                and countChildrenOfClass(sub, "TextButton") == 0 then hasCheck = true end
                if countChildrenOfClass(sub, "TextButton") == BUTTONS_TEXTBTNS then hasButtons = true end
            end
            if hasCheck and hasButtons then return ch end
        end
    end
    return nil
end

local function findCheck(w)
    for _, ch in ipairs(w:GetChildren()) do
        if ch:IsA("Frame")
        and countChildrenOfClass(ch, "Frame") == CHECK_CHILD_FRAMES
        and countChildrenOfClass(ch, "TextButton") == 0 then return ch end
    end
    return nil
end

local function findButtons(w)
    for _, ch in ipairs(w:GetChildren()) do
        if countChildrenOfClass(ch, "TextButton") == BUTTONS_TEXTBTNS then return ch end
    end
    return nil
end

local function poll(fn, timeout)
    local t0 = os.clock()
    while alive do
        local r = fn()
        if r then return r end
        if os.clock() - t0 >= timeout then return nil end
        task.wait(0.05)
    end
    return nil
end

local function runStage(msg, to, dur, finder, timeout)
    swapText(loadMsg, msg)
    tween(barFill, dur, { Size = UDim2.fromScale(to, 1) }, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
    local t0 = os.clock()
    local res = poll(finder, timeout)
    if not res then return nil end
    local remain = dur - (os.clock() - t0)
    if remain > 0 then task.wait(remain) end
    return res
end

local function failLoading(msg)
    if alive then
        swapText(loadMsg, msg)
        tween(loadMsg, 0.2, { TextColor3 = CONFIG.Red })
        tween(barFill, 0.3, { BackgroundColor3 = CONFIG.Red })
        task.wait(2)
        if alive then
            fadeOut(loading, 0.3)
            task.wait(0.35)
        end
    end
    destroy()
end

local T = CONFIG.LoadTime

local xmas = runStage("Searching Xmas...", 0.12, T * 0.10,
    function() return playerGui:FindFirstChild("Xmas") end, 10)
if not alive then return end
if not xmas then return failLoading("Xmas not found!") end

local wrap = runStage("Searching Wrap...", 0.40, T * 0.27, function() return findWrap(xmas) end, 8)
if not alive then return end
if not wrap then return failLoading("Wrap not found!") end

local check = runStage("Searching Check...", 0.70, T * 0.27, function() return findCheck(wrap) end, 5)
if not alive then return end
if not check then return failLoading("Check not found!") end

local buttons = runStage("Searching Buttons...", 1.00, T * 0.27, function() return findButtons(wrap) end, 5)
if not alive then return end
if not buttons then return failLoading("Buttons not found!") end

swapText(loadMsg, "Ready!")
tween(loadMsg, 0.3, { TextColor3 = CONFIG.Green })
tween(barFill, 0.3, { BackgroundColor3 = Color3.fromRGB(150, 230, 155) })
task.wait(T * 0.09)
if not alive then return end

fadeOut(loading, 0.3)
if loadScale then tween(loadScale, 0.3, { Scale = 0.92 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
task.delay(0.4, function() if loading.Parent then loading:Destroy() end end)
task.wait(0.2)
if not alive then return end

local LOGH = CONFIG.LogMax * CONFIG.LogEntryH + 12
local ROW_H, BTN_H, HINT_H, GAP = 18, 42, 14, 8
local BODY_H = ROW_H + BTN_H + LOGH + HINT_H + GAP * 3

local function slot(p, order, h)
    return new("Frame", {
        LayoutOrder = order, Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1,
    }, p)
end
local function centered(extra)
    local p = {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromScale(1, 1),
    }
    for k, v in pairs(extra) do p[k] = v end
    return p
end

local main = new("Frame", {
    Name = "Main",
    AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0.5, -140),
    Size = UDim2.fromOffset(W, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundColor3 = CONFIG.Bg,
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Active = true,
}, gui)
corner(main, 12)
local mainStroke = stroke(main, CONFIG.Stroke, 1)
local mainScale = new("UIScale", { Scale = 0.9 }, main)
new("UIPadding", {
    PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12),
    PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12),
}, main)
new("UIListLayout", {
    FillDirection = Enum.FillDirection.Vertical,
    SortOrder = Enum.SortOrder.LayoutOrder,
    Padding = UDim.new(0, 8),
}, main)

-- header
local header = new("Frame", {
    Name = "Header", LayoutOrder = 1,
    Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1,
}, main)

local dragZone = new("Frame", {
    Size = UDim2.new(1, -58, 1, 0), BackgroundTransparency = 1, Active = true,
}, header)

local dot = new("Frame", {
    AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
    Size = UDim2.fromOffset(10, 10), BackgroundColor3 = CONFIG.TextDim, BorderSizePixel = 0,
}, header)
corner(dot, 99)

local title = label(header, {
    Position = UDim2.new(0, 20, 0, 0), Size = UDim2.new(1, -80, 1, 0),
    Text = CONFIG.Title, Font = CONFIG.FontTitle, TextSize = 15,
    TextColor3 = Color3.new(1, 1, 1), TextTruncate = Enum.TextTruncate.AtEnd,
})
new("UIGradient", {
    Color = ColorSequence.new(Color3.fromRGB(160, 225, 160), Color3.fromRGB(245, 150, 140)),
}, title)

local function iconButton(text, xOff)
    local b = new("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, xOff, 0.5, 0),
        Size = UDim2.fromOffset(24, 24),
        BackgroundColor3 = CONFIG.Panel, BackgroundTransparency = 1,
        Text = text, Font = CONFIG.FontBtn, TextSize = 16, TextColor3 = CONFIG.TextDim,
        TextStrokeTransparency = 1, AutoButtonColor = false, BorderSizePixel = 0,
    }, header)
    corner(b, 6)
    track(b.MouseEnter:Connect(function()
        tween(b, 0.15, { BackgroundTransparency = 0.4, TextColor3 = CONFIG.Text })
    end))
    track(b.MouseLeave:Connect(function()
        tween(b, 0.15, { BackgroundTransparency = 1, TextColor3 = CONFIG.TextDim })
    end))
    return b
end
local closeBtn    = iconButton("×", 0)
local collapseBtn = iconButton("–", -28)
local collapseScale = new("UIScale", {}, collapseBtn)

local sepSlot = slot(main, 2, 1)
local sepLine = new("Frame", centered({
    BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.55, BorderSizePixel = 0,
}), sepSlot)
new("UIGradient", { Color = ColorSequence.new(CONFIG.Green, CONFIG.Red) }, sepLine)

local bodyHolder = new("Frame", {
    Name = "BodyHolder", LayoutOrder = 3,
    Size = UDim2.new(1, 0, 0, BODY_H), BackgroundTransparency = 1, ClipsDescendants = true,
}, main)
local body = new("Frame", {
    Name = "Body", Size = UDim2.new(1, 0, 0, BODY_H), BackgroundTransparency = 1,
}, bodyHolder)
new("UIListLayout", {
    FillDirection = Enum.FillDirection.Vertical,
    SortOrder = Enum.SortOrder.LayoutOrder,
    Padding = UDim.new(0, GAP),
}, body)

local rowSlot = slot(body, 1, ROW_H)
local row = new("Frame", centered({ BackgroundTransparency = 1 }), rowSlot)
local statusLbl = label(row, {
    Size = UDim2.new(0.62, 0, 1, 0), Text = "Idle", TextColor3 = CONFIG.TextDim,
})
local clicksLbl = label(row, {
    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0),
    Size = UDim2.new(0.38, 0, 1, 0), Text = "Clicks: 0",
    TextColor3 = CONFIG.TextDim, TextXAlignment = Enum.TextXAlignment.Right,
})

local btnSlot = slot(body, 2, BTN_H)
local glow = new("Frame", centered({
    BackgroundColor3 = CONFIG.Green, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1,
}), btnSlot)
corner(glow, 8)

local btn = new("TextButton", centered({
    Name = "Toggle", ZIndex = 2,
    BackgroundColor3 = CONFIG.Panel, BackgroundTransparency = CONFIG.PanelTr,
    BorderSizePixel = 0,
    Text = "START", Font = CONFIG.FontBtn, TextSize = 15, TextColor3 = CONFIG.Green,
    TextStrokeTransparency = 1, AutoButtonColor = false,
}), btnSlot)
corner(btn, 8)
local btnStroke = stroke(btn, CONFIG.Green, 0.55)
local btnScale = new("UIScale", {}, btn)

track(btn.MouseEnter:Connect(function()
    tween(btn, 0.15, { BackgroundTransparency = math.max(CONFIG.PanelTr - 0.15, 0) })
    tween(btnStroke, 0.15, { Transparency = 0.25 })
end))
track(btn.MouseLeave:Connect(function()
    tween(btn, 0.15, { BackgroundTransparency = CONFIG.PanelTr })
    tween(btnStroke, 0.15, { Transparency = 0.55 })
    tween(btnScale, 0.12, { Scale = 1 })
end))
track(btn.MouseButton1Down:Connect(function()
    tween(btnScale, 0.08, { Scale = 0.96 })
end))
track(btn.MouseButton1Up:Connect(function()
    tween(btnScale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end))

local logSlot = slot(body, 3, LOGH)
logFrame = new("Frame", centered({
    BackgroundColor3 = CONFIG.Panel, BackgroundTransparency = CONFIG.PanelTr,
    BorderSizePixel = 0, ClipsDescendants = true,
}), logSlot)
corner(logFrame, 8)
stroke(logFrame, CONFIG.Stroke, 0.65)
new("UIPadding", {
    PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6),
    PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
}, logFrame)
new("UIListLayout", {
    SortOrder = Enum.SortOrder.LayoutOrder,
    VerticalAlignment = Enum.VerticalAlignment.Bottom,
}, logFrame)

local hintSlot = slot(body, 4, HINT_H)
local hint = label(hintSlot, centered({
    TextSize = 11, TextColor3 = CONFIG.TextDim, TextXAlignment = Enum.TextXAlignment.Center,
    Text = CONFIG.ToggleKey
        and ("[%s] toggle  •  drag the title to move"):format(CONFIG.ToggleKey.Name)
        or "Drag the title to move",
}))

tween(main, 0.4, { BackgroundTransparency = CONFIG.BgTr })
tween(mainStroke, 0.4, { Transparency = CONFIG.StrokeTr })
tween(mainScale, 0.55, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

appear(dot,         0.10, 1)
appear(title,       0.15, 1)
appear(collapseBtn, 0.20, 1)
appear(closeBtn,    0.24, 1)
appear(sepLine,     0.22, 0.5)
appear(row,         0.30)
appear(btn,         0.38)
appear(logFrame,    0.46)
appear(hint,        0.54)

makeDraggable(dragZone, main,
    function()
        tween(mainScale, 0.15, { Scale = 1.015 })
        tween(mainStroke, 0.15, { Transparency = 0.15 })
    end,
    function()
        tween(mainScale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        tween(mainStroke, 0.25, { Transparency = CONFIG.StrokeTr })
    end
)

local phase = "idle"
local stats = { clicks = 0 }
local glowPulse, dotPulse

local PHASE = {
    idle    = { "Idle",                 CONFIG.TextDim },
    waiting = { "Waiting for round...", CONFIG.Amber },
    active  = { "Clicking",             CONFIG.Green },
}

local function setPhase(p)
    if not alive or phase == p then return end
    phase = p
    local info = PHASE[p]
    swapText(statusLbl, info[1])
    tween(statusLbl, 0.25, { TextColor3 = info[2] })
    tween(dot, 0.25, { BackgroundColor3 = info[2] })
end

local function render()
    if not alive then return end
    local on = currentRun ~= nil
    local col = on and CONFIG.Red or CONFIG.Green

    swapText(btn, on and "STOP" or "START")
    tween(btn, 0.25, { TextColor3 = col })
    tween(btnStroke, 0.25, { Color = col })
    tween(glow, 0.25, { BackgroundColor3 = col })

    if glowPulse then glowPulse:Cancel(); glowPulse = nil end
    if dotPulse then dotPulse:Cancel(); dotPulse = nil end
    if on then
        glow.BackgroundTransparency = 0.9
        glowPulse = loopTween(glow, 1.0, { BackgroundTransparency = 0.68 })
        dotPulse = loopTween(dot, 0.9, { BackgroundTransparency = 0.6 })
    else
        tween(glow, 0.3, { BackgroundTransparency = 1 })
        tween(dot, 0.2, { BackgroundTransparency = 0 })
    end
end

local obj  = check
local butf = buttons

local function clickViaConnections(target, on)
    if not on() then return false end
    if not getconnections then return false end
    local fired = 0
    for _, sig in ipairs({ target.MouseButton1Click, target.MouseButton1Down, target.MouseButton1Up }) do
        if not on() then return fired > 0 end
        if sig then
            for _, conn in ipairs(getconnections(sig)) do
                if not on() then return fired > 0 end
                if pcall(function() conn:Fire() end) then fired += 1 end
            end
        end
    end
    return fired > 0
end

local function mainLoop(id)
    local function on() return currentRun == id end

    while on() do
        setPhase("waiting")
        while on() and not wrap.Visible do
            task.wait(0.05)
        end
        if not on() then break end

        setPhase("active")
        while on() and wrap.Visible do
            local color = math.floor(obj.BackgroundColor3.r * 255)
            if color == 0 then
                local t0c = os.clock()
                while on() and wrap.Visible
                      and math.floor(obj.BackgroundColor3.r * 255) == 0
                      and os.clock() - t0c < 1 do
                    task.wait(0.03)
                end
                continue
            end

            local clicked = false
            for _, b in ipairs(butf:GetChildren()) do
                if not on() or not wrap.Visible then break end
                if b:IsA("TextButton")
                and math.floor(b.BackgroundColor3.r * 255) == color then
                    if clickViaConnections(b, on) then
                        obj.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
                        clicked = true
                        stats.clicks += 1
                        clicksLbl.Text = "Clicks: " .. stats.clicks 
                        break
                    end
                end
            end

            task.wait(clicked and CONFIG.ClickDelay or CONFIG.ScanDelay)
        end
    end
end

local function start()
    if not alive or currentRun then return end
    if not getconnections then
        log("getconnections is not supported by your executor", "error")
        return
    end

    runCounter += 1
    local id = runCounter
    currentRun = id
    stats.clicks = 0
    clicksLbl.Text = "Clicks: 0"
    render()
    log("Loop started", "success")

    loopThread = task.spawn(function()
        local ok, err = pcall(mainLoop, id)
        if alive and currentRun == id then
            currentRun = nil
            setPhase("idle")
            render()
            log(ok and "Loop ended" or ("Loop crashed: " .. tostring(err)), ok and "warn" or "error")
        end
    end)
end

local function stop()
    if not currentRun then return end
    currentRun = nil
    if loopThread then pcall(task.cancel, loopThread); loopThread = nil end
    setPhase("idle")
    render()
    log("Loop stopped", "warn")
end

local function toggle()
    if currentRun then stop() else start() end
end

local closing = false
local function closeAnimated()
    if closing then return end
    closing = true
    currentRun = nil
    if loopThread then pcall(task.cancel, loopThread); loopThread = nil end
    fadeOut(main, 0.22)
    tween(main, 0.22, { BackgroundTransparency = 1 })
    tween(mainScale, 0.25, { Scale = 0.9 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
    task.delay(0.28, destroy)
end

local collapsed, collapseToken = false, 0
local function setCollapsed(v)
    collapsed = v
    collapseToken += 1
    local tok = collapseToken

    collapseScale.Scale = 0.7
    tween(collapseScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    collapseBtn.Text = v and "+" or "–"

    if v then
        local tw = tween(bodyHolder, 0.3, { Size = UDim2.new(1, 0, 0, 0) },
            Enum.EasingStyle.Quart, Enum.EasingDirection.InOut)
        tween(sepLine, 0.3, { BackgroundTransparency = 1 })
        tw.Completed:Connect(function(state)
            if state == Enum.PlaybackState.Completed and tok == collapseToken and collapsed then
                bodyHolder.Visible = false
                sepSlot.Visible = false
            end
        end)
    else
        sepSlot.Visible = true
        bodyHolder.Visible = true
        tween(bodyHolder, 0.35, { Size = UDim2.new(1, 0, 0, BODY_H) },
            Enum.EasingStyle.Quart, Enum.EasingDirection.InOut)
        tween(sepLine, 0.3, { BackgroundTransparency = 0.55 })
    end
end

local pressHandled = false
track(btn.InputBegan:Connect(function(input)
    local t = input.UserInputType
    if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
        pressHandled = true
        toggle()
    end
end))
track(btn.Activated:Connect(function()
    if pressHandled then pressHandled = false; return end
    toggle()
end))

track(closeBtn.Activated:Connect(closeAnimated))
track(collapseBtn.Activated:Connect(function() setCollapsed(not collapsed) end))

if CONFIG.ToggleKey then
    track(UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        if input.KeyCode == CONFIG.ToggleKey then toggle() end
    end))
end

task.delay(0.7, function()
    if alive then log("Ready — press START", "info") end
end)
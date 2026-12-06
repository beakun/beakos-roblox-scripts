-- USING ONLY WHEN YOU ON AREA E.G 
-- FOR AUTO WRAP GOT ON WRAP PRESENT WORKSPACE AND STAND 
-- ON WRAP HERE FOR GUI AND ITS WILL WORK
-- ELSE NOOO
-- GUI WAS MADED WITH VVind-UI library
local env = (getgenv and getgenv()) or _G
if env.__XmasAutoWrap then pcall(env.__XmasAutoWrap.destroy) end

local VindUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/Skinny-yz/VVind-UI/refs/heads/main/src.lua"))()
VindUI:PreloadIcons({ "Lucide", "Material", "Phosphor", "SF" })
VindUI:SetScaleRange(0.75, 1.35)

local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player       = Players.LocalPlayer
local playerGui    = player:WaitForChild("PlayerGui")

local CONFIG = {
	ClickDelay = 0.00,
	ScanDelay  = 0.000,

	Tolerance    = 1,
	TargetOffset = 15,

	StopDistance     = 4,
	MineStopDistance = 7,

	TARGET_COLOR       = Color3.fromRGB(63, 36, 44),
	CHECK_CHILD_FRAMES = 2,
	BUTTONS_TEXTBTNS   = 4,

	LoadTime = 2.5,
}

local running = true
local wrapActive, bakeryActive, throwActive, rinkActive, mineActive = false, false, false, false, false
local wrapJob, bakeryJob, throwJob, rinkJob, mineJob
local counters = { wrapClicks = 0, bakeryClicks = 0, throwClicks = 0, baublesCollected = 0, mineVeins = 0 }

local wrapUI   = { frame = nil, check = nil, buttons = nil }
local bakeryUI = { frame = nil, button = nil, target = nil, slider = nil }
local throwUI  = { frame = nil, button = nil }
local rinkUI   = { lane = nil, folder = nil, target = nil }
local mineUI   = { lane = nil, folder = nil, target = nil }

local hub = {}

env.__XmasBootToken = (env.__XmasBootToken or 0) + 1
local bootToken = env.__XmasBootToken

local console = nil
local pendingLogs = {}

local function log(msg, kind)
	if console then
		pcall(function()
			console:Log(msg, kind or "info")
		end)
	else
		pendingLogs[#pendingLogs + 1] = { msg = msg, kind = kind or "info" }
	end
end

local function create(class, props, parent)
	local inst = Instance.new(class)
	for k, v in pairs(props) do
		inst[k] = v
	end
	inst.Parent = parent
	return inst
end

local function corners(parent, r)
	return create("UICorner", { CornerRadius = UDim.new(0, r) }, parent)
end

local function stroke(parent, color, tr)
	return create("UIStroke", {
		Color = color, Transparency = tr, Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

local function makeLabel(parent, props)
	local p = {
		BackgroundTransparency = 1,
		TextStrokeTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = Color3.fromRGB(228, 225, 218),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
	}
	for k, v in pairs(props) do
		p[k] = v
	end
	return create("TextLabel", p, parent)
end

local function tween(obj, dur, props, style, dir)
	local tw = TweenService:Create(
		obj, TweenInfo.new(dur, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props
	)
	tw:Play()
	return tw
end

local swapTicks = setmetatable({}, { __mode = "k" })
local function setText(obj, text)
	swapTicks[obj] = (swapTicks[obj] or 0) + 1
	local token = swapTicks[obj]
	tween(obj, 0.1, { TextTransparency = 1 })
	task.delay(0.1, function()
		if swapTicks[obj] ~= token then
			return
		end
		obj.Text = text
		tween(obj, 0.18, { TextTransparency = 0 })
	end)
end

local loaderGui = create("ScreenGui", {
	Name = "BeakoHUB_Loading",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 2147483647,
}, playerGui)

local loader = create("Frame", {
	Name = "Loading",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(300, 92),
	BackgroundColor3 = Color3.fromRGB(12, 12, 14),
	BackgroundTransparency = 0.12,
	BorderSizePixel = 0,
	ClipsDescendants = true,
}, loaderGui)
corners(loader, 12)
stroke(loader, Color3.fromRGB(95, 95, 102), 0.45)

local function dropFlake()
	local size = math.random(2, 4)
	local flake = create("Frame", {
		Size = UDim2.fromOffset(size, size),
		Position = UDim2.new(math.random(), 0, 0, -6),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.55 + math.random() * 0.3,
		BorderSizePixel = 0,
	}, loader)
	corners(flake, 99)
	local function fall()
		if not flake.Parent then
			return
		end
		local x = math.random()
		flake.Position = UDim2.new(x, 0, 0, -6)
		local tw = tween(flake, 2.2 + math.random() * 2, {
			Position = UDim2.new(math.clamp(x + (math.random() - 0.5) * 0.2, 0, 1), 0, 1, 6),
		}, Enum.EasingStyle.Linear)
		tw.Completed:Connect(fall)
	end
	task.delay(math.random() * 2, fall)
end
for _ = 1, 12 do
	dropFlake()
end

local titleLabel = makeLabel(loader, {
	Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 20),
	Text = "Beako HUB", Font = Enum.Font.GothamBold, TextSize = 15,
	TextColor3 = Color3.new(1, 1, 1),
})
create("UIGradient", {
	Color = ColorSequence.new(Color3.fromRGB(160, 225, 160), Color3.fromRGB(245, 150, 140)),
}, titleLabel)

local messageLabel = makeLabel(loader, {
	Position = UDim2.fromOffset(14, 36), Size = UDim2.new(1, -70, 0, 16),
	Text = "Starting...", TextColor3 = Color3.fromRGB(150, 146, 140),
})
local percentLabel = makeLabel(loader, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 36),
	Size = UDim2.fromOffset(50, 16), Text = "0%", TextColor3 = Color3.fromRGB(150, 146, 140),
	TextXAlignment = Enum.TextXAlignment.Right,
})

local barBack = create("Frame", {
	Position = UDim2.new(0, 14, 1, -24), Size = UDim2.new(1, -28, 0, 5),
	BackgroundColor3 = Color3.fromRGB(50, 50, 56), BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
}, loader)
corners(barBack, 99)

local barFill = create("Frame", {
	Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(110, 200, 118), BorderSizePixel = 0,
}, barBack)
corners(barFill, 99)

local shimmer = create("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(190, 190, 190)),
		ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 190, 190)),
	}),
	Offset = Vector2.new(-1, 0),
}, barFill)
do
	local shimmerTween = TweenService:Create(
		shimmer, TweenInfo.new(1.1, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, false),
		{ Offset = Vector2.new(1, 0) }
	)
	shimmerTween:Play()
end

barFill:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	local width = barBack.AbsoluteSize.X
	if width > 0 then
		percentLabel.Text = ("%d%%"):format(math.floor(barFill.AbsoluteSize.X / width * 100 + 0.5))
	end
end)

do
	local items = {}
	local function grab(desc)
		local props = {}
		if desc:IsA("GuiObject") and desc.BackgroundTransparency < 1 then
			props.BackgroundTransparency = desc.BackgroundTransparency
		end
		if (desc:IsA("TextLabel") or desc:IsA("TextButton")) and desc.TextTransparency < 1 then
			props.TextTransparency = desc.TextTransparency
		end
		if desc:IsA("UIStroke") and desc.Transparency < 1 then
			props.Transparency = desc.Transparency
		end
		if next(props) then
			items[#items + 1] = { desc, props }
		end
	end
	grab(loader)
	for _, desc in ipairs(loader:GetDescendants()) do
		grab(desc)
	end

	local scaler = create("UIScale", { Scale = 0.85 }, loader)
	for _, item in ipairs(items) do
		for k in pairs(item[2]) do
			item[1][k] = 1
		end
	end
	task.delay(0, function()
		if not loaderGui.Parent then
			return
		end
		tween(scaler, 0.45, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		for _, item in ipairs(items) do
			tween(item[1], 0.3, item[2])
		end
	end)
end

local function fadeLoader(dur)
	pcall(function()
		for _, desc in ipairs(loaderGui:GetDescendants()) do
			if desc:IsA("GuiObject") and desc.BackgroundTransparency < 1 then
				tween(desc, dur, { BackgroundTransparency = 1 })
			end
			if desc:IsA("TextLabel") or desc:IsA("TextButton") then
				tween(desc, dur, { TextTransparency = 1 })
			end
			if desc:IsA("UIStroke") then
				tween(desc, dur, { Transparency = 1 })
			end
		end
		tween(loader, dur, { BackgroundTransparency = 1 })
	end)
end

local function finishLoading(failed)
	setText(messageLabel, failed and "Failed — opening anyway" or "Ready!")
	if not failed then
		tween(messageLabel, 0.3, { TextColor3 = Color3.fromRGB(120, 200, 125) })
		tween(barFill, 0.3, { BackgroundColor3 = Color3.fromRGB(150, 230, 155) })
		tween(barFill, 0.3, { Size = UDim2.fromScale(1, 1) })
	end
	task.wait(0.8)
	fadeLoader(0.3)
	task.delay(0.4, function()
		if loaderGui.Parent then
			loaderGui:Destroy()
		end
	end)
end

local function doStage(message, to, fn, minDur)
	setText(messageLabel, message)
	tween(barFill, minDur or 0.4, { Size = UDim2.fromScale(to, 1) }, Enum.EasingStyle.Cubic)
	local started = os.clock()
	local result = fn()
	local left = (minDur or 0.4) - (os.clock() - started)
	if left > 0 then
		task.wait(left)
	end
	return result
end

local function waitFor(fn, timeout)
	local started = os.clock()
	while running do
		local result = fn()
		if result then
			return result
		end
		if os.clock() - started >= timeout then
			return nil
		end
		task.wait(0.05)
	end
	return nil
end

local function sameColor(c, t, eps)
	eps = eps or 0.01
	return math.abs(c.R - t.R) < eps and math.abs(c.G - t.G) < eps and math.abs(c.B - t.B) < eps
end

local function countType(parent, className)
	local n = 0
	for _, child in ipairs(parent:GetChildren()) do
		if child:IsA(className) then
			n += 1
		end
	end
	return n
end

local function findWrapFrame(xmas)
	for _, child in ipairs(xmas:GetChildren()) do
		if child:IsA("GuiObject") and sameColor(child.BackgroundColor3, CONFIG.TARGET_COLOR) then
			return child
		end
	end
	for _, child in ipairs(xmas:GetChildren()) do
		if child:IsA("GuiObject") then
			local hasMarker, hasRow = false, false
			for _, sub in ipairs(child:GetChildren()) do
				if countType(sub, "Frame") == CONFIG.CHECK_CHILD_FRAMES
					and countType(sub, "TextButton") == 0 then
					hasMarker = true
				end
				if countType(sub, "TextButton") == CONFIG.BUTTONS_TEXTBTNS then
					hasRow = true
				end
			end
			if hasMarker and hasRow then
				return child
			end
		end
	end
	return nil
end

local function findMarkerRow(wrap)
	for _, child in ipairs(wrap:GetChildren()) do
		if child:IsA("Frame")
			and countType(child, "Frame") == CONFIG.CHECK_CHILD_FRAMES
			and countType(child, "TextButton") == 0 then
			return child
		end
	end
	return nil
end

local function findButtonRow(wrap)
	for _, child in ipairs(wrap:GetChildren()) do
		if countType(child, "TextButton") == CONFIG.BUTTONS_TEXTBTNS then
			return child
		end
	end
	return nil
end

local function scanWrap(xmas)
	log("Auto Wrap: searching Wrap...")
	local wrap = waitFor(function()
		return findWrapFrame(xmas)
	end, 8)
	if not wrap then
		log("Auto Wrap: Wrap not found", "warn")
		return false
	end
	log("Auto Wrap: Wrap found", "success")

	local marker = waitFor(function()
		return findMarkerRow(wrap)
	end, 5)
	if not marker then
		log("Auto Wrap: Check not found", "warn")
		return false
	end

	local buttons = waitFor(function()
		return findButtonRow(wrap)
	end, 5)
	if not buttons then
		log("Auto Wrap: Buttons not found", "warn")
		return false
	end

	wrapUI.frame, wrapUI.check, wrapUI.buttons = wrap, marker, buttons
	log("Auto Wrap: ready", "success")
	return true
end

local function scanBakery(xmas)
	log("Auto Bakery: searching minigame frame...")
	local children = xmas:GetChildren()
	local frame = children[4]
	if not frame or not frame:IsA("GuiObject") then
		log("Auto Bakery: minigame frame not found (child #4)", "warn")
		return false
	end

	local button = frame:FindFirstChild("TextButton")
	local inner = frame:FindFirstChild("Frame")

	local target
	if inner and inner:IsA("GuiObject") then
		local holder = inner:FindFirstChild("Frame")
		if holder and holder:IsA("GuiObject") then
			target = holder:FindFirstChild("Frame")
		end
	end

	local slider
	if inner then
		slider = inner:GetChildren()[5]
	end

	if not (button and target and slider) then
		log("Auto Bakery: button / target / slider not found", "warn")
		return false
	end

	bakeryUI.frame, bakeryUI.button, bakeryUI.target, bakeryUI.slider = frame, button, target, slider
	log("Auto Bakery: ready", "success")
	return true
end

local function scanThrow(xmas)
	log("Auto Throw: searching Throw panel...")
	local frame = xmas:GetChildren()[6]
	if not frame or not frame:IsA("GuiObject") then
		log("Auto Throw: Throw panel not found (child #6)", "warn")
		return false
	end

	local button = frame:FindFirstChild("TextButton")
	if not button then
		log("Auto Throw: TextButton not found", "warn")
		return false
	end

	throwUI.frame, throwUI.button = frame, button
	log("Auto Throw: ready", "success")
	return true
end

local function getLaneFolder(folderName)
	local ok, lane = pcall(function()
		return workspace:WaitForChild("DungeonLanes", 5):GetChildren()[1]
	end)
	if not (ok and lane) then
		return nil
	end

	local ok2, folder = pcall(function()
		return lane:WaitForChild("ChristmasWorld", 5)
			:WaitForChild(folderName, 5)
	end)
	if not (ok2 and folder) then
		return nil
	end
	return lane, folder
end

local function scanBaubles()
	log("Auto Baubles: searching Rink...")
	local lane, folder = getLaneFolder("Room_Rink")
	if not folder then
		log("Auto Baubles: Rink / Baubles not found — are you on the Rink?", "warn")
		return false
	end

	local ok, baubles = pcall(function()
		return folder:WaitForChild("Baubles", 5)
	end)
	if not (ok and baubles) then
		log("Auto Baubles: Baubles folder not found", "warn")
		return false
	end

	rinkUI.lane, rinkUI.folder = lane, baubles
	log("Auto Baubles: ready", "success")
	return true
end

local function scanMine()
	log("Auto Mine: searching Mine...")
	local lane, folder = getLaneFolder("Room_Mine")
	if not folder then
		log("Auto Mine: Mine / Veins not found — are you at the Mine?", "warn")
		return false
	end

	local ok, veins = pcall(function()
		return folder:WaitForChild("Veins", 5)
	end)
	if not (ok and veins) then
		log("Auto Mine: Veins folder not found", "warn")
		return false
	end

	mineUI.lane, mineUI.folder = lane, veins
	log("Auto Mine: ready", "success")
	return true
end

local function rescanAll()
	log("Searching Xmas...")
	local xmas = waitFor(function()
		return playerGui:FindFirstChild("Xmas")
	end, 10)
	if not xmas then
		log("Xmas not found — are you on the event map?", "error")
		return false
	end
	log("Xmas found", "success")

	local wrapOk   = scanWrap(xmas)
	local bakeryOk = scanBakery(xmas)
	local throwOk  = scanThrow(xmas)
	local rinkOk   = scanBaubles()
	local mineOk   = scanMine()

	if wrapOk or bakeryOk or throwOk or rinkOk or mineOk then
		log("Scan done — ready", "success")
		return true
	end
	log("Nothing found — try again later", "error")
	return false
end

local ready = false
do
	local xmas = doStage("Searching Xmas...", 0.10, function()
		return waitFor(function()
			return playerGui:FindFirstChild("Xmas")
		end, 10)
	end, CONFIG.LoadTime * 0.10)

	if xmas then
		log("Xmas found", "success")
		local ok1 = doStage("Searching Wrap...",    0.30, function()
			return scanWrap(xmas)
		end, CONFIG.LoadTime * 0.20)
		local ok2 = doStage("Searching Bakery...",  0.50, function()
			return scanBakery(xmas)
		end, CONFIG.LoadTime * 0.20)
		local ok3 = doStage("Searching Throw...",   0.68, function()
			return scanThrow(xmas)
		end, CONFIG.LoadTime * 0.18)
		local ok4 = doStage("Searching Baubles...", 0.84, function()
			return scanBaubles()
		end, CONFIG.LoadTime * 0.16)
		local ok5 = doStage("Searching Mine...",    1.00, function()
			return scanMine()
		end, CONFIG.LoadTime * 0.16)
		ready = ok1 or ok2 or ok3 or ok4 or ok5
		if not ready then
			log("Nothing found — try Rescan later", "error")
		end
	else
		log("Xmas not found — are you on the event map?", "error")
	end

	finishLoading(not ready)
end

local confirmed = false

local noticeGui = Instance.new("ScreenGui")
noticeGui.Name = "BeakoHUB_Notice"
noticeGui.ResetOnSpawn = false
noticeGui.IgnoreGuiInset = true
noticeGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
noticeGui.DisplayOrder = 2147483647
noticeGui.Parent = playerGui

local backdrop = Instance.new("Frame")
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.Position = UDim2.fromScale(0, 0)
backdrop.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
backdrop.BackgroundTransparency = 0.45
backdrop.BorderSizePixel = 0
backdrop.Parent = noticeGui

local noticePanel = Instance.new("Frame")
noticePanel.AnchorPoint = Vector2.new(0.5, 0.5)
noticePanel.Position = UDim2.fromScale(0.5, 0.5)
noticePanel.Size = UDim2.fromOffset(420, 250)
noticePanel.BackgroundColor3 = Color3.fromRGB(12, 12, 14)
noticePanel.BorderSizePixel = 0
noticePanel.Parent = noticeGui

local panelCorners = Instance.new("UICorner")
panelCorners.CornerRadius = UDim.new(0, 12)
panelCorners.Parent = noticePanel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = Color3.fromRGB(210, 160, 90)
panelStroke.Transparency = 0.25
panelStroke.Thickness = 1
panelStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
panelStroke.Parent = noticePanel

local noticeTitle = Instance.new("TextLabel")
noticeTitle.BackgroundTransparency = 1
noticeTitle.Position = UDim2.fromOffset(20, 14)
noticeTitle.Size = UDim2.new(1, -40, 0, 24)
noticeTitle.Font = Enum.Font.GothamBold
noticeTitle.TextSize = 16
noticeTitle.TextColor3 = Color3.fromRGB(240, 200, 140)
noticeTitle.TextXAlignment = Enum.TextXAlignment.Left
noticeTitle.Text = "Beako HUB — Read before use"
noticeTitle.Parent = noticePanel

local noticeBody = Instance.new("TextLabel")
noticeBody.BackgroundTransparency = 1
noticeBody.Position = UDim2.fromOffset(20, 44)
noticeBody.Size = UDim2.new(1, -40, 1, -110)
noticeBody.Font = Enum.Font.GothamMedium
noticeBody.TextSize = 13
noticeBody.TextColor3 = Color3.fromRGB(210, 206, 200)
noticeBody.TextXAlignment = Enum.TextXAlignment.Left
noticeBody.TextYAlignment = Enum.TextYAlignment.Top
noticeBody.TextWrapped = true
noticeBody.Text = "This script runs in legit mode.\n\n"
	.. "Its functions only automate in-game processes — they do not run them in the background.\n\n"
	.. "Staying within the action zone is mandatory.\n\n"
	.. "Thank you."
noticeBody.Parent = noticePanel

local acceptButton = Instance.new("TextButton")
acceptButton.AnchorPoint = Vector2.new(0.5, 1)
acceptButton.Position = UDim2.new(0.5, 0, 1, -16)
acceptButton.Size = UDim2.fromOffset(200, 36)
acceptButton.BackgroundColor3 = Color3.fromRGB(46, 104, 58)
acceptButton.Font = Enum.Font.GothamBold
acceptButton.TextSize = 14
acceptButton.TextColor3 = Color3.new(1, 1, 1)
acceptButton.AutoButtonColor = true
acceptButton.BorderSizePixel = 0
acceptButton.Text = "I Understand"
acceptButton.Parent = noticePanel

local buttonCorners = Instance.new("UICorner")
buttonCorners.CornerRadius = UDim.new(0, 8)
buttonCorners.Parent = acceptButton

local buttonStroke = Instance.new("UIStroke")
buttonStroke.Color = Color3.fromRGB(90, 170, 100)
buttonStroke.Transparency = 0.35
buttonStroke.Thickness = 1
buttonStroke.Parent = acceptButton

local function onAccept()
	if confirmed then
		return
	end
	confirmed = true
end

acceptButton.MouseButton1Click:Connect(onAccept)
acceptButton.Activated:Connect(onAccept)

while not confirmed and running and env.__XmasBootToken == bootToken do
	task.wait(0.05)
end

if noticeGui.Parent then
	noticeGui:Destroy()
end

if not confirmed or env.__XmasBootToken ~= bootToken then
	if loaderGui and loaderGui.Parent then
		loaderGui:Destroy()
	end
	return
end

local Window = VindUI:CreateWindow({
	Title      = "Beako HUB",
	Subtitle   = "Xmas event",
	Icon       = "Lucide:gift",
	Size       = UDim2.fromOffset(600, 500),
	MinSize    = Vector2.new(380, 260),
	UseBlur    = true,
	DefaultTab = "Main",
})

local mainTab = Window:AddTab({ Name = "Main", Icon = "Lucide:zap" })
local infoTab = Window:AddTab({ Name = "Info", Icon = "Lucide:info" })

local controlTab = mainTab:AddSubTab({ Name = "Gingerbread village", Icon = "Lucide:play" })
local logsTab    = mainTab:AddSubTab({ Name = "Logs", Icon = "Lucide:terminal" })
local aboutTab   = infoTab:AddSubTab({ Name = "About", Icon = "Lucide:info" })

console = logsTab:AddConsole({
	Title   = "Log",
	Height  = 160,
	MaxLogs = 12,
})

for _, entry in ipairs(pendingLogs) do
	pcall(function()
		console:Log(entry.msg, entry.kind)
	end)
end
table.clear(pendingLogs)

local function notify(title, text, ntype, duration)
	pcall(function()
		VindUI:Notify({ Title = title, Text = text, Type = ntype or "info", Duration = duration or 4 })
	end)
end

logsTab:AddDivider()

logsTab:AddButton({
	Text        = "Rescan",
	Description = "Re-find Xmas elements for all modes",
	Icon        = "Lucide:refresh-cw",
	Callback    = function()
		if wrapActive or bakeryActive or throwActive or rinkActive or mineActive then
			log("Stop the toggles first", "warn")
			return
		end
		task.spawn(function()
			rescanAll()
		end)
	end,
})

local function fireButton(button)
	if not button or not button.Parent then
		return false
	end
	if not getconnections then
		return false
	end

	local fired = 0
	for _, signal in ipairs({
		button.MouseButton1Click,
		button.MouseButton1Down,
		button.MouseButton1Up,
	}) do
		if signal then
			for _, connection in ipairs(getconnections(signal)) do
				if pcall(function()
					connection:Fire()
				end) then
					fired += 1
				end
			end
		end
	end
	return fired > 0
end

local function runWrap()
	local frame, marker, row = wrapUI.frame, wrapUI.check, wrapUI.buttons

	while wrapActive do
		while wrapActive and not frame.Visible do
			task.wait(0.05)
		end
		if not wrapActive then
			break
		end

		while wrapActive and frame.Visible do
			local color = math.floor(marker.BackgroundColor3.r * 255)
			if color == 0 then
				local frozenAt = os.clock()
				while wrapActive and frame.Visible
					and math.floor(marker.BackgroundColor3.r * 255) == 0
					and os.clock() - frozenAt < 1 do
					task.wait(0.03)
				end
				continue
			end

			local clicked = false
			for _, btn in ipairs(row:GetChildren()) do
				if not wrapActive or not frame.Visible then
					break
				end
				if btn:IsA("TextButton")
					and math.floor(btn.BackgroundColor3.r * 255) == color then
					if fireButton(btn) then
						marker.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
						clicked = true
						counters.wrapClicks += 1
						break
					end
				end
			end

			task.wait(clicked and CONFIG.ClickDelay or CONFIG.ScanDelay)
		end
	end
end

local function runBakery()
	while bakeryActive do
		while bakeryActive and not (bakeryUI.frame.Parent and bakeryUI.frame.Visible) do
			task.wait(0.1)
		end
		if not bakeryActive then
			break
		end

		log("Bakery round started — watching slider", "info")
		local clicksAtStart = counters.bakeryClicks

		local connection
		connection = RunService.Heartbeat:Connect(function()
			if not bakeryActive or not bakeryUI.frame.Parent then
				if connection then
					connection:Disconnect()
				end
				return
			end
			if not bakeryUI.frame.Visible then
				return
			end

			local targetX = bakeryUI.target.AbsolutePosition.X + CONFIG.TargetOffset
			local x = bakeryUI.slider.AbsolutePosition.X

			if math.abs(x - targetX) <= CONFIG.Tolerance then
				if fireButton(bakeryUI.button) then
					counters.bakeryClicks += 1
				end
			end
		end)

		while bakeryActive and bakeryUI.frame.Parent and bakeryUI.frame.Visible do
			task.wait(0.1)
		end
		if connection then
			connection:Disconnect()
		end

		if bakeryActive then
			log(("Bakery round done — %d clicks"):format(counters.bakeryClicks - clicksAtStart), "success")
		end
	end
end

local function runThrow()
	while throwActive do
		if throwUI.frame and throwUI.frame.Parent and throwUI.frame.Visible then
			if fireButton(throwUI.button) then
				counters.throwClicks += 1
			end
		end
		task.wait(0.05)
	end
end

local function runBaubles()
	local connection
	connection = RunService.Heartbeat:Connect(function()
		if not rinkActive then
			if connection then
				connection:Disconnect()
			end
			return
		end

		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not humanoid or not root or humanoid.Health <= 0 then
			return
		end

		local target = rinkUI.target
		if not target or not target.Parent then
			target = rinkUI.folder and rinkUI.folder:FindFirstChild("Bauble")
			rinkUI.target = target
			if not target then
				humanoid:MoveTo(root.Position)
				return
			end
		end

		local targetPos
		if target:IsA("BasePart") then
			targetPos = target.Position
		else
			local part = target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart")
			targetPos = part and part.Position
		end
		if not targetPos then
			rinkUI.target = nil
			return
		end

		local dist = (targetPos - root.Position).Magnitude
		if dist <= CONFIG.StopDistance then
			humanoid:MoveTo(root.Position)
		else
			humanoid:MoveTo(targetPos)
		end
	end)

	while rinkActive and running do
		task.wait(0.2)
	end
	if connection then
		connection:Disconnect()
	end
end

local function runMine()
	local function positionOf(model)
		if not model then
			return nil
		end
		if model:IsA("BasePart") then
			return model.Position
		end
		local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
		return part and part.Position
	end

	local connection
	connection = RunService.Heartbeat:Connect(function()
		if not mineActive then
			if connection then
				connection:Disconnect()
			end
			return
		end

		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not humanoid or not root or humanoid.Health <= 0 then
			return
		end

		local target = mineUI.target
		if not target or not target.Parent then
			target = mineUI.folder and mineUI.folder:FindFirstChildWhichIsA("Model")
			mineUI.target = target
			if not target then
				humanoid:MoveTo(root.Position)
				return
			end
		end

		local targetPos = positionOf(target)
		if not targetPos then
			mineUI.target = nil
			return
		end

		local dist = (targetPos - root.Position).Magnitude
		if dist <= CONFIG.MineStopDistance then
			humanoid:MoveTo(root.Position)
		else
			humanoid:MoveTo(targetPos)
		end
	end)

	while mineActive and running do
		task.wait(0.2)
	end
	if connection then
		connection:Disconnect()
	end
end

local wrapToggle, bakeryToggle, throwToggle, rinkToggle, mineToggle

local function setToggleOff(toggle)
	pcall(function()
		toggle:Set(false)
	end)
end

local function startWrap()
	if not running or wrapActive then
		return false
	end

	if not getconnections then
		log("getconnections is not supported by your executor", "error")
		notify("Beako HUB", "getconnections unavailable", "error", 5)
		setToggleOff(wrapToggle)
		return false
	end

	if not (wrapUI.frame and wrapUI.check and wrapUI.buttons and wrapUI.frame.Parent) then
		log("Auto Wrap elements missing — press Rescan", "warn")
		notify("Beako HUB", "Auto Wrap not ready — press Rescan", "warning", 4)
		setToggleOff(wrapToggle)
		return false
	end

	wrapActive = true
	counters.wrapClicks = 0
	log("Auto Wrap started", "success")
	notify("Auto Wrap", "Enabled", "success", 3)

	wrapJob = task.spawn(function()
		local ok, err = pcall(runWrap)
		if running then
			wrapActive = false
			if not ok then
				log("Auto Wrap crashed: " .. tostring(err), "error")
				notify("Auto Wrap", "Crashed: " .. tostring(err), "error", 5)
				setToggleOff(wrapToggle)
			else
				log("Auto Wrap stopped", "warn")
			end
		end
	end)
	return true
end

local function stopWrap(silent)
	if not wrapActive then
		return
	end
	wrapActive = false
	if wrapJob then
		pcall(task.cancel, wrapJob)
		wrapJob = nil
	end
	log("Auto Wrap stopped", "warn")
	if not silent then
		notify("Auto Wrap", "Disabled", "warning", 3)
	end
end

local function startBakery()
	if not running or bakeryActive then
		return false
	end

	if not getconnections then
		log("getconnections is not supported by your executor", "error")
		notify("Beako HUB", "getconnections unavailable", "error", 5)
		setToggleOff(bakeryToggle)
		return false
	end

	if not (bakeryUI.frame and bakeryUI.button and bakeryUI.target and bakeryUI.slider and bakeryUI.frame.Parent) then
		log("Auto Bakery elements missing — press Rescan", "warn")
		notify("Beako HUB", "Auto Bakery not ready — press Rescan", "warning", 4)
		setToggleOff(bakeryToggle)
		return false
	end

	bakeryActive = true
	counters.bakeryClicks = 0
	log("Auto Bakery started", "success")
	notify("Auto Bakery", "Enabled", "success", 3)

	bakeryJob = task.spawn(function()
		local ok, err = pcall(runBakery)
		if running then
			bakeryActive = false
			if not ok then
				log("Auto Bakery crashed: " .. tostring(err), "error")
				notify("Auto Bakery", "Crashed: " .. tostring(err), "error", 5)
				setToggleOff(bakeryToggle)
			else
				log("Auto Bakery stopped", "warn")
			end
		end
	end)
	return true
end

local function stopBakery(silent)
	if not bakeryActive then
		return
	end
	bakeryActive = false
	if bakeryJob then
		pcall(task.cancel, bakeryJob)
		bakeryJob = nil
	end
	log("Auto Bakery stopped", "warn")
	if not silent then
		notify("Auto Bakery", "Disabled", "warning", 3)
	end
end

local function startThrow()
	if not running or throwActive then
		return false
	end

	if not getconnections then
		log("getconnections is not supported by your executor", "error")
		notify("Beako HUB", "getconnections unavailable", "error", 5)
		setToggleOff(throwToggle)
		return false
	end

	if not (throwUI.frame and throwUI.button and throwUI.frame.Parent) then
		log("Auto Throw elements missing — press Rescan", "warn")
		notify("Beako HUB", "Auto Throw not ready — press Rescan", "warning", 4)
		setToggleOff(throwToggle)
		return false
	end

	throwActive = true
	counters.throwClicks = 0
	log("Auto Throw started", "success")
	notify("Auto Throw", "Enabled", "success", 3)

	throwJob = task.spawn(function()
		local ok, err = pcall(runThrow)
		if running then
			throwActive = false
			if not ok then
				log("Auto Throw crashed: " .. tostring(err), "error")
				notify("Auto Throw", "Crashed: " .. tostring(err), "error", 5)
				setToggleOff(throwToggle)
			else
				log("Auto Throw stopped", "warn")
			end
		end
	end)
	return true
end

local function stopThrow(silent)
	if not throwActive then
		return
	end
	throwActive = false
	if throwJob then
		pcall(task.cancel, throwJob)
		throwJob = nil
	end
	log("Auto Throw stopped", "warn")
	if not silent then
		notify("Auto Throw", "Disabled", "warning", 3)
	end
end

local function stopCharacter()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and root then
		pcall(function()
			humanoid:MoveTo(root.Position)
		end)
	end
end

local function startBaubles()
	if not running or rinkActive then
		return false
	end

	if not (rinkUI.folder and rinkUI.folder.Parent) then
		log("Auto Baubles elements missing — press Rescan", "warn")
		notify("Beako HUB", "Auto Baubles not ready — press Rescan", "warning", 4)
		setToggleOff(rinkToggle)
		return false
	end

	rinkActive = true
	rinkUI.target = nil
	counters.baublesCollected = 0
	log("Auto Baubles started", "success")
	notify("Auto Baubles", "Enabled", "success", 3)

	rinkJob = task.spawn(function()
		local ok, err = pcall(runBaubles)
		if running then
			rinkActive = false
			if not ok then
				log("Auto Baubles crashed: " .. tostring(err), "error")
				notify("Auto Baubles", "Crashed: " .. tostring(err), "error", 5)
				setToggleOff(rinkToggle)
			else
				log("Auto Baubles stopped", "warn")
			end
		end
	end)
	return true
end

local function stopBaubles(silent)
	if not rinkActive then
		return
	end
	rinkActive = false
	if rinkJob then
		pcall(task.cancel, rinkJob)
		rinkJob = nil
	end
	stopCharacter()
	log("Auto Baubles stopped", "warn")
	if not silent then
		notify("Auto Baubles", "Disabled", "warning", 3)
	end
end

local function startMine()
	if not running or mineActive then
		return false
	end

	if not (mineUI.folder and mineUI.folder.Parent) then
		log("Auto Mine elements missing — press Rescan", "warn")
		notify("Beako HUB", "Auto Mine not ready — press Rescan", "warning", 4)
		setToggleOff(mineToggle)
		return false
	end

	mineActive = true
	mineUI.target = nil
	counters.mineVeins = 0
	log("Auto Mine started", "success")
	notify("Auto Mine", "Enabled", "success", 3)

	mineJob = task.spawn(function()
		local ok, err = pcall(runMine)
		if running then
			mineActive = false
			if not ok then
				log("Auto Mine crashed: " .. tostring(err), "error")
				notify("Auto Mine", "Crashed: " .. tostring(err), "error", 5)
				setToggleOff(mineToggle)
			else
				log("Auto Mine stopped", "warn")
			end
		end
	end)
	return true
end

local function stopMine(silent)
	if not mineActive then
		return
	end
	mineActive = false
	if mineJob then
		pcall(task.cancel, mineJob)
		mineJob = nil
	end
	stopCharacter()
	log("Auto Mine stopped", "warn")
	if not silent then
		notify("Auto Mine", "Disabled", "warning", 3)
	end
end

local function stopAll(silent)
	stopWrap(silent)
	stopBakery(silent)
	stopThrow(silent)
	stopBaubles(silent)
	stopMine(silent)
end

controlTab:AddSection("Automation")

wrapToggle = controlTab:AddToggle({
	Text        = "Auto Wrap",
	Description = "Wraps on Present Wrapping Workspace",
	Icon        = "Lucide:package",
	Flag        = "autoWrap",
	Default     = false,
	Callback    = function(value)
		if value then
			startWrap()
		else
			stopWrap()
		end
	end,
})

bakeryToggle = controlTab:AddToggle({
	Text        = "Auto Bakery",
	Description = "Auto tray on Gingerbread Bakery",
	Icon        = "Lucide:cookie",
	Flag        = "autoBakery",
	Default     = false,
	Callback    = function(value)
		if value then
			startBakery()
		else
			stopBakery()
		end
	end,
})

throwToggle = controlTab:AddToggle({
	Text        = "Auto Throw",
	Description = "Auto clicks Throw on Snowball Fort",
	Icon        = "Lucide:target",
	Flag        = "autoThrow",
	Default     = false,
	Callback    = function(value)
		if value then
			startThrow()
		else
			stopThrow()
		end
	end,
})

rinkToggle = controlTab:AddToggle({
	Text        = "Auto Baubles",
	Description = "Farm Baubles on Rink",
	Icon        = "Lucide:play",
	Flag        = "autoBaubles",
	Default     = false,
	Callback    = function(value)
		if value then
			startBaubles()
		else
			stopBaubles()
		end
	end,
})

mineToggle = controlTab:AddToggle({
	Text        = "Auto Mine",
	Description = "Mine on Peppermint Mine",
	Icon        = "Lucide:pickaxe",
	Flag        = "autoMine",
	Default     = false,
	Callback    = function(value)
		if value then
			startMine()
		else
			stopMine()
		end
	end,
})

aboutTab:AddParagraph({
	Title = "How it works",
	Icon  = "Lucide:gift",
	Text  = "Auto Wrap: clicks buttons matching the check color.\n"
		.. "Auto Bakery: clicks when the slider reaches the target.\n"
		.. "Auto Throw: clicks the Throw button while visible.\n"
		.. "Auto Baubles: walks to Baubles on the Rink.\n"
		.. "Auto Mine: walks to Veins at the Mine.\n"
		.. "All toggles work independently.\n"
		.. "Lost elements after respawn? Press Rescan on Logs.",
})

local realWindowDestroy = Window.Destroy
Window.Destroy = function(self, ...)
	stopAll(true)
	notify("Beako HUB", "Window closed — all functions disabled", "warning", 4)
	return realWindowDestroy(self, ...)
end

local realUnload = VindUI.Unload
VindUI.Unload = function(self, ...)
	stopAll(true)
	return realUnload(self, ...)
end

hub.destroy = function()
	if not running then
		return
	end
	running = false
	confirmed = true
	stopAll(true)
	if loaderGui and loaderGui.Parent then
		loaderGui:Destroy()
	end
	if noticeGui and noticeGui.Parent then
		noticeGui:Destroy()
	end
	pcall(function()
		VindUI:Notify({ Title = "Beako HUB", Text = "Unloaded — all functions disabled", Type = "warning", Duration = 3 })
	end)
	task.wait(0.8)
	pcall(function()
		VindUI:Unload()
	end)
	if env.__XmasAutoWrap == hub then
		env.__XmasAutoWrap = nil
	end
end
env.__XmasAutoWrap = hub

if ready then
	notify("Beako HUB", "Ready — enable a mode", "success", 4)
else
	notify("Beako HUB", "Elements not found — try Rescan", "warning", 5)
end

task.delay(1.5, function()
	if running then
		pcall(function()
			VindUI:Notify({
				Title = "Legit mode",
				Text = "Functions only automate in-game processes — nothing runs in the background. Stay within the action zone. Thank you.",
				Type = "info",
				Duration = 10,
			})
		end)
	end
end)

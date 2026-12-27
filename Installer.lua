-- Executor UI (single file, run with an executor)
local SHOW_BUTTONS = false -- true = see the invisible buttons
local SLOW = 1.5 -- animation speed: higher = slower
local F_LOGO = 109519950550628 -- F on the script cards

-- invisible button positions: x, y, width, height
local BTN = {
	Logo    = {9, 16, 94, 49},
	Home    = {9, 77, 94, 30},
	Exec    = {9, 126, 94, 30},
	Console = {9, 163, 94, 28},
	Cloud   = {9, 204, 94, 28},
	Close   = {9, 271, 94, 30},
	Clear   = {411, 270, 127, 36},
	Run     = {544, 270, 128, 36},
	-- dashboard
	Reset   = {199, 298, 105, 30},
	Copy    = {313, 298, 105, 30},
	Favs    = {451, 72, 190, 65},
	History = {662, 72, 184, 65},
	Changes = {470, 299, 363, 29},
}

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local LogService = game:GetService("LogService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local player = Players.LocalPlayer

local rgb = Color3.fromRGB
local DARK, NAVY, PANEL = rgb(13, 13, 19), rgb(10, 15, 23), rgb(20, 19, 28)
local CARDBG, CARDEDGE, EDGE = rgb(17, 19, 31), rgb(30, 34, 55), rgb(34, 39, 58)
local WHITE, GREY, GREEN = rgb(242, 243, 243), rgb(92, 94, 108), rgb(60, 230, 130)
local RED, YELLOW, BLUE = rgb(255, 90, 90), rgb(255, 200, 70), rgb(0, 48, 255)
local TABTEXT, TABLINE, PURPLE = rgb(145, 135, 200), rgb(45, 45, 66), rgb(150, 110, 255)

local function family(name, weight)
	return Font.new("rbxasset://fonts/families/" .. name .. ".json", weight)
end
local TITLEFONT = family("Nunito", Enum.FontWeight.SemiBold)
local UIFONT = family("Montserrat", Enum.FontWeight.SemiBold)
local LOGOFONT = family("Montserrat", Enum.FontWeight.Bold)
local MONO = family("RobotoMono", Enum.FontWeight.Regular)
local MONOBOLD = family("RobotoMono", Enum.FontWeight.Bold)

local function make(class, props, parent)
	local o = Instance.new(class)
	if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(o, r) make("UICorner", {CornerRadius = r or UDim.new(0, 8)}, o) end
local function border(o, color)
	make("UIStroke", {Color = color or EDGE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o)
end
local function gradient(o, a, b, rotation)
	o.BackgroundColor3 = Color3.new(1, 1, 1)
	make("UIGradient", {Color = ColorSequence.new(a, b), Rotation = rotation or 0}, o)
end
local function px(x, y) return UDim2.fromOffset(x, y) end
local function sc(x, y) return UDim2.fromScale(x, y) end
local function tween(o, t, props, style)
	local tw = TweenService:Create(o, TweenInfo.new(t * SLOW, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- place things using screenshot pixel positions
local rects = {}
local function box(parent, x1, y1, x2, y2, props, class)
	local p = rects[parent]
	local o = make(class or "Frame", {
		Position = sc((x1 - p[1]) / (p[3] - p[1]), (y1 - p[2]) / (p[4] - p[2])),
		Size = sc((x2 - x1) / (p[3] - p[1]), (y2 - y1) / (p[4] - p[2]))}, parent)
	rects[o] = {x1, y1, x2, y2}
	for k, v in pairs(props or {}) do o[k] = v end
	return o
end
local function words(parent, x1, y1, x2, y2, str, font, color)
	return box(parent, x1, y1, x2, y2, {BackgroundTransparency = 1, Text = str, FontFace = font,
		TextColor3 = color or WHITE, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left}, "TextLabel")
end
-- centred shape for drawing icons
local function shape(parent, x, y, w, h, color, rotation, round, z)
	local f = make("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = sc(x, y), Size = sc(w, h),
		BackgroundColor3 = color, Rotation = rotation or 0, ZIndex = z or 1}, parent)
	if round then corner(f, UDim.new(round, 0)) end
	return f
end
local function square(parent, size)
	return make("Frame", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = sc(0.5, 0.5),
		Size = sc(size, size), SizeConstraint = Enum.SizeConstraint.RelativeYY}, parent)
end

local function setImage(obj, id)
	obj.Image = "rbxassetid://" .. id
	task.spawn(function()
		local ok, res = pcall(function() return game:GetObjects("rbxassetid://" .. id) end)
		if ok and res[1] and res[1]:IsA("Decal") then obj.Image = res[1].Texture end
	end)
end
local function img(id, x, y, w, h, parent, z)
	local o = make("ImageLabel", {BackgroundTransparency = 1, Position = px(x, y), Size = px(w, h), ZIndex = z or 1}, parent)
	setImage(o, id)
	return o
end

local function hitbox(name, parent)
	local r = BTN[name]
	local b = make("TextButton", {Position = px(r[1], r[2]), Size = px(r[3], r[4]), ZIndex = 10, AutoButtonColor = false,
		BackgroundColor3 = SHOW_BUTTONS and RED or WHITE, BackgroundTransparency = SHOW_BUTTONS and 0.5 or 1,
		Text = SHOW_BUTTONS and name or "", TextColor3 = WHITE}, parent)
	corner(b)
	b.Activated:Connect(function()
		b.BackgroundTransparency = 0.75
		tween(b, 0.25, {BackgroundTransparency = SHOW_BUTTONS and 0.5 or 1})
	end)
	return b
end

-- gui (covers the whole screen)
local holder
pcall(function() holder = gethui and gethui() or CoreGui end)
holder = holder or player:WaitForChild("PlayerGui")
for _, g in ipairs(holder:GetChildren()) do
	if g.Name == "TemuExecutor" then g:Destroy() end
end
local gui = Instance.new("ScreenGui")
gui.Name = "TemuExecutor"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() gui.ScreenInsets = Enum.ScreenInsets.None end)
if not pcall(function() gui.Parent = holder end) then gui.Parent = player:WaitForChild("PlayerGui") end

local connections = {}
gui.Destroying:Connect(function()
	for _, c in ipairs(connections) do c:Disconnect() end
end)

local window = make("CanvasGroup", {BackgroundTransparency = 1, Size = sc(1, 1)}, gui)
local stage = make("Frame", {BackgroundTransparency = 1, Size = px(752, 325)}, window)

-- your images (dashboard borders sit off screen)
local home = img(140476171868172, -94, -30, 940, 386, stage, 1)
make("Frame", {BackgroundColor3 = rgb(13, 17, 27), Size = px(72, 325), ZIndex = 2}, stage)
local bar = img(71477821084364, -32, 0, 134, 325, stage, 2)

local function page(x, w)
	return make("Frame", {BackgroundColor3 = DARK, Position = px(x, 0), Size = px(w, 325), ZIndex = 3}, stage)
end
local execPage, consolePage, cloudPage = page(71, 681), page(72, 680), page(72, 680)

local function toast(text, color)
	local t = make("TextLabel", {BackgroundColor3 = PANEL, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 10), Size = px(260, 34), Text = text, TextColor3 = color or WHITE,
		TextSize = 15, Font = Enum.Font.GothamMedium, ZIndex = 50}, gui)
	corner(t)
	tween(t, 0.2, {Position = UDim2.new(0.5, 0, 1, -50)}, Enum.EasingStyle.Back)
	task.delay(1.8, function() t:Destroy() end)
end

-- execute tab
local editorBg = make("Frame", {BackgroundColor3 = PANEL, Position = px(0, 4), Size = px(676, 318)}, execPage)
corner(editorBg)
local scroll = make("ScrollingFrame", {BackgroundTransparency = 1, Position = px(8, 40), Size = px(660, 222),
	CanvasSize = px(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.XY, ScrollBarThickness = 6, ZIndex = 4}, editorBg)
local editor = make("TextBox", {BackgroundTransparency = 1, Size = px(650, 200), AutomaticSize = Enum.AutomaticSize.XY,
	MultiLine = true, ClearTextOnFocus = false, Text = 'print("Hello from the executor")',
	PlaceholderText = "-- write your script here", Font = Enum.Font.Code, TextSize = 14, TextColor3 = WHITE,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top}, scroll)
img(109425539304292, 0, -63, 683, 167, execPage, 2)
img(122715629089826, 406, 246, 270, 85, execPage, 3)
local clearBtn = hitbox("Clear", execPage)
local runBtn = hitbox("Run", execPage)

-- tabs
local texts, tabs, active = {editor.Text}, {}, 1
local function area(x, y, w, h)
	return make("TextButton", {BackgroundTransparency = SHOW_BUTTONS and 0.5 or 1, Text = "",
		Position = sc(x / 681, y / 325), Size = sc(w / 681, h / 325), ZIndex = 10, AutoButtonColor = false}, execPage)
end
local function outline(b)
	corner(b)
	make("UIStroke", {Name = "Line", Color = TABLINE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, b)
end
local function selectTab(n)
	texts[active] = editor.Text
	active = n
	editor.Text = texts[n] or ""
	for i, b in pairs(tabs) do b.Line.Color = (i == n) and PURPLE or TABLINE end
end

tabs[1] = area(18, 9, 98, 23)
outline(tabs[1])
tabs[1].Activated:Connect(function() selectTab(1) end)

local function addTab(n)
	local b = area(18 + (n - 1) * 106, 9, 98, 23)
	b.BackgroundTransparency = 0
	b.BackgroundColor3 = rgb(19, 19, 29)
	outline(b)
	local icon = make("Frame", {BackgroundColor3 = WHITE, Position = sc(0.11, 0.3), Size = sc(0.065, 0.4), ZIndex = 11}, b)
	for _, y in ipairs({0.28, 0.58}) do
		make("Frame", {BackgroundColor3 = PANEL, Position = sc(0.2, y), Size = sc(0.6, 0.14), ZIndex = 12}, icon)
	end
	make("TextLabel", {BackgroundTransparency = 1, Position = sc(0.22, 0.26), Size = sc(0.6, 0.48),
		Text = "Untitled Tab " .. n, TextColor3 = TABTEXT, TextScaled = true, Font = Enum.Font.GothamMedium,
		ZIndex = 11}, b)
	local x = make("TextButton", {BackgroundTransparency = 1, Position = sc(0.82, 0), Size = sc(0.18, 1),
		Text = "x", TextColor3 = TABTEXT, TextSize = 12, ZIndex = 13}, b)
	x.Activated:Connect(function()
		if active == n then selectTab(1) end
		b:Destroy()
		tabs[n], texts[n] = nil, nil
	end)
	tabs[n], texts[n] = b, ""
	b.Activated:Connect(function() selectTab(n) end)
	selectTab(n)
end
area(654, 14, 30, 28).Activated:Connect(function()
	for n = 2, 5 do
		if not tabs[n] then return addTab(n) end
	end
	toast("Max 5 tabs", YELLOW)
end)
selectTab(1)

-- console tab
local consoleBg = make("Frame", {BackgroundColor3 = PANEL, Position = px(10, 7), Size = px(660, 308)}, consolePage)
corner(consoleBg)
local logList = make("ScrollingFrame", {BackgroundTransparency = 1, Position = px(8, 36), Size = px(644, 264),
	CanvasSize = px(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6}, consoleBg)
make("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, logList)
local clearLog = make("TextButton", {BackgroundColor3 = DARK, Position = px(574, 6), Size = px(78, 24),
	Text = "Clear", TextColor3 = WHITE, TextSize = 14}, consoleBg)
corner(clearLog)

local logCount, logs = 0, {}
local function log(text, color)
	logCount += 1
	local line = make("TextLabel", {BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, Font = Enum.Font.Code, TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = color or WHITE,
		Text = string.sub(tostring(text), 1, 1000), LayoutOrder = logCount}, logList)
	table.insert(logs, line)
	if #logs > 150 then table.remove(logs, 1):Destroy() end
	logList.CanvasPosition = Vector2.new(0, 1e6)
end
local function gameLog(msg, kind)
	local color = WHITE
	if kind == Enum.MessageType.MessageError then color = RED
	elseif kind == Enum.MessageType.MessageWarning then color = YELLOW end
	log(msg, color)
end
pcall(function()
	local h = LogService:GetLogHistory()
	for i = math.max(1, #h - 80), #h do
		if h[i] then gameLog(h[i].message, h[i].messageType) end
	end
end)
table.insert(connections, LogService.MessageOut:Connect(gameLog))
clearLog.Activated:Connect(function()
	for _, l in ipairs(logs) do l:Destroy() end
	table.clear(logs)
end)

-- executor
local loader = loadstring or (getgenv and getgenv().loadstring)
local history, favourites = {}, {}
pcall(function()
	if isfile and isfile("temu_favs.json") then favourites = HttpService:JSONDecode(readfile("temu_favs.json")) end
end)

local function execute(code, title)
	if not code or code:match("^%s*$") then return toast("Nothing to execute", YELLOW) end
	if not loader then
		log("No loadstring: run this with an executor", RED)
		return toast("No loadstring here", RED)
	end
	local fn, err = loader(code)
	if not fn then
		log("Syntax error: " .. tostring(err), RED)
		return toast("Syntax error, check Console", RED)
	end
	table.insert(history, 1, {title = title or code:sub(1, 40):gsub("\n", " "), script = code})
	history[21] = nil
	log("> Executed", GREEN)
	toast("Executed", GREEN)
	task.spawn(function()
		local ok, e = pcall(fn)
		if not ok then log("Error: " .. tostring(e), RED) end
	end)
end
runBtn.Activated:Connect(function() execute(editor.Text) end)
clearBtn.Activated:Connect(function() editor.Text = "" end)

-- cloud tab (ScriptBlox), traced from the screenshot
rects[cloudPage] = {283, 57, 1440, 662}
gradient(cloudPage, rgb(12, 17, 27), rgb(9, 13, 21), 90)
words(cloudPage, 320, 76, 470, 105, "Dashboard", TITLEFONT)
corner(box(cloudPage, 1391, 83, 1398, 90, {BackgroundColor3 = GREEN}), UDim.new(1, 0))

local searchBg = box(cloudPage, 319, 126, 1315, 177)
gradient(searchBg, rgb(11, 12, 20), rgb(9, 11, 19), 90)
corner(searchBg)
border(searchBg)
local search = box(searchBg, 362, 141, 1300, 162, {BackgroundTransparency = 1, Text = "", FontFace = UIFONT,
	PlaceholderText = "POWERED BY SCRIPTBLOX", ClearTextOnFocus = false, TextColor3 = WHITE, TextScaled = true,
	TextXAlignment = Enum.TextXAlignment.Left}, "TextBox")

local function iconButton(x1, x2)
	local b = box(cloudPage, x1, 126, x2, 177, {BackgroundColor3 = rgb(10, 12, 21), Text = "",
		AutoButtonColor = false}, "TextButton")
	corner(b)
	border(b)
	return b, square(b, 0.56)
end

local searchBtn, lens = iconButton(1323, 1374)
local ring = shape(lens, 0.42, 0.42, 0.6, 0.6, WHITE, 0, 1)
ring.BackgroundTransparency = 1
make("UIStroke", {Color = WHITE, Thickness = math.max(2, math.floor(gui.AbsoluteSize.Y * 5 / 720))}, ring)
shape(lens, 0.82, 0.82, 0.42, 0.18, WHITE, 45, 0.5)

local gearBtn, gear = iconButton(1378, 1429)
for i = 0, 3 do shape(gear, 0.5, 0.5, 0.24, 1, WHITE, i * 45, 0.2) end
shape(gear, 0.5, 0.5, 0.74, 0.74, WHITE, 0, 1, 2)
shape(gear, 0.5, 0.5, 0.32, 0.32, rgb(10, 12, 21), 0, 1, 3)

local function grid(sf)
	local g = make("UIGridLayout", {CellPadding = px(1, 2), SortOrder = Enum.SortOrder.LayoutOrder}, sf)
	local pad = make("UIPadding", {PaddingLeft = UDim.new(11 / 1112, 0)}, sf)
	local function size()
		local h = sf.AbsoluteSize.Y
		g.CellSize = UDim2.new(533 / 1112, 0, 0, math.max(100, h * 297 / 451))
		pad.PaddingTop = UDim.new(0, h * 13 / 451)
	end
	sf:GetPropertyChangedSignal("AbsoluteSize"):Connect(size)
	size()
end

local results = box(cloudPage, 318, 192, 1430, 643, {BackgroundTransparency = 1, CanvasSize = px(0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6,
	ScrollBarImageColor3 = rgb(25, 28, 45)}, "ScrollingFrame")
local resultEdge = box(cloudPage, 318, 192, 1430, 643, {BackgroundTransparency = 1})
corner(resultEdge)
border(resultEdge)
grid(results)

local showPage
local popup = make("Frame", {BackgroundColor3 = NAVY, AnchorPoint = Vector2.new(0.5, 0.5), Position = sc(0.55, 0.5),
	Size = sc(0.75, 0.8), Visible = false, Active = true, ZIndex = 30}, gui)
corner(popup)
border(popup)

local function card(data, parent)
	local c = make("Frame", {BackgroundColor3 = NAVY}, parent)
	rects[c] = {329, 205, 862, 502}
	gradient(c, rgb(12, 14, 24), rgb(9, 12, 20), 90)
	corner(c)
	border(c, CARDEDGE)

	local thumb = box(c, 339, 218, 852, 435, {Text = "", AutoButtonColor = false}, "TextButton")
	gradient(thumb, CARDBG, rgb(15, 17, 28), 90)
	corner(thumb)
	local mark = box(thumb, 468, 298, 536, 356, {BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit}, "ImageLabel")
	setImage(mark, F_LOGO)
	words(thumb, 534, 303, 722, 357, "luxusz", LOGOFONT)

	-- verified badge
	if data.verified then
		local holder2 = box(c, 345, 444, 394, 493, {BackgroundTransparency = 1})
		local badge = square(holder2, 1)
		local inside = rgb(10, 13, 22)
		for i = 0, 7 do
			local a = i * math.pi / 4
			shape(badge, 0.5 + 0.31 * math.cos(a), 0.5 + 0.31 * math.sin(a), 0.38, 0.38, BLUE, 0, 1, 1)
			shape(badge, 0.5 + 0.27 * math.cos(a), 0.5 + 0.27 * math.sin(a), 0.27, 0.27, inside, 0, 1, 3)
		end
		shape(badge, 0.5, 0.5, 0.68, 0.68, BLUE, 0, 1, 2)
		shape(badge, 0.5, 0.5, 0.58, 0.58, inside, 0, 1, 4)
		shape(badge, 0.41, 0.55, 0.22, 0.1, BLUE, 45, 0.5, 5)
		shape(badge, 0.57, 0.49, 0.36, 0.1, BLUE, -45, 0.5, 5)
	end

	local gameName = (data.game and data.game.name) or "Saved script"
	if data.key then gameName = gameName .. " | Key" end
	if data.isPatched then gameName = gameName .. " | PATCHED" end
	words(c, 410, 441, 785, 459, gameName, MONO, GREY).TextTruncate = Enum.TextTruncate.AtEnd
	words(c, 410, 458, 785, 480, tostring(data.title), MONOBOLD).TextTruncate = Enum.TextTruncate.AtEnd

	-- play button with traced triangle
	local play = box(c, 794, 440, 852, 498, {Text = "", AutoButtonColor = false}, "TextButton")
	gradient(play, rgb(166, 150, 250), rgb(150, 100, 252), 0)
	corner(play)
	local dot = square(play, 0.57)
	dot.BackgroundTransparency = 0
	dot.BackgroundColor3 = WHITE
	corner(dot, UDim.new(1, 0))
	for i = 1, 14 do
		local t = (i - 0.5) / 14
		make("Frame", {BackgroundColor3 = rgb(155, 115, 252), Position = sc(0.37, 0.27 + (i - 1) * 0.46 / 14),
			Size = sc(0.38 * (1 - math.abs(2 * t - 1)), 0.46 / 14 + 0.008)}, dot)
	end
	play.Activated:Connect(function() execute(data.script, data.title) end)

	-- tap the picture for Edit and Fav
	local menu = make("Frame", {BackgroundTransparency = 1, Size = sc(1, 1), Visible = false}, thumb)
	local function option(text, x)
		local b = make("TextButton", {BackgroundColor3 = EDGE, Position = sc(x, 0.72), Size = sc(0.28, 0.22),
			Text = text, TextColor3 = WHITE, TextScaled = true, FontFace = UIFONT}, menu)
		corner(b)
		return b
	end
	thumb.Activated:Connect(function() menu.Visible = not menu.Visible end)
	option("Edit", 0.19).Activated:Connect(function()
		popup.Visible = false
		showPage(execPage)
		editor.Text = data.script or ""
	end)
	option("Fav", 0.53).Activated:Connect(function()
		table.insert(favourites, {title = data.title, script = data.script, game = data.game, verified = data.verified})
		if writefile then pcall(writefile, "temu_favs.json", HttpService:JSONEncode(favourites)) end
		toast("Saved to Favourites", GREEN)
	end)
end

local popTitle = make("TextLabel", {BackgroundTransparency = 1, Position = px(14, 8), Size = UDim2.new(1, -70, 0, 26),
	TextColor3 = WHITE, TextSize = 18, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left,
	Text = ""}, popup)
local popClose = make("TextButton", {BackgroundColor3 = PANEL, Position = UDim2.new(1, -40, 0, 8), Size = px(30, 28),
	Text = "x", TextColor3 = WHITE, TextSize = 16}, popup)
corner(popClose)
local popList = make("ScrollingFrame", {BackgroundTransparency = 1, Position = px(8, 44), Size = UDim2.new(1, -16, 1, -52),
	CanvasSize = px(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5}, popup)
grid(popList)
popClose.Activated:Connect(function() popup.Visible = false end)

local function clearCards(sf)
	for _, c in ipairs(sf:GetChildren()) do
		if c:IsA("GuiObject") then c:Destroy() end
	end
end

local function openList(name, list)
	clearCards(popList)
	popTitle.Text = #list > 0 and name or (name .. " (empty)")
	popup.Visible = true
	for _, data in ipairs(list) do card(data, popList) end
end

local requestId, verifiedOnly = 0, false
local function loadScripts(query)
	requestId += 1
	local mine = requestId
	local function message(text)
		make("TextLabel", {BackgroundTransparency = 1, Text = text, TextColor3 = WHITE, TextSize = 16}, results)
	end
	clearCards(results)
	results.CanvasPosition = Vector2.zero
	message("Loading...")
	task.spawn(function()
		local url = "https://scriptblox.com/api/script/fetch?page=1&max=20"
		if query ~= "" then url = "https://scriptblox.com/api/script/search?max=20&q=" .. HttpService:UrlEncode(query) end
		local ok, data = pcall(function() return HttpService:JSONDecode(game:HttpGet(url)) end)
		if mine ~= requestId then return end
		clearCards(results)
		local list = ok and data.result and data.result.scripts
		if not list then
			log("ScriptBlox error: " .. tostring(data), RED)
			return message("Could not reach ScriptBlox")
		end
		local shown = 0
		for _, s in ipairs(list) do
			if s.verified or not verifiedOnly then
				card(s, results)
				shown += 1
			end
		end
		if shown == 0 then message("No scripts found") end
	end)
end
searchBtn.Activated:Connect(function() loadScripts(search.Text) end)
search.FocusLost:Connect(function(enter) if enter then loadScripts(search.Text) end end)
gearBtn.Activated:Connect(function()
	verifiedOnly = not verifiedOnly
	toast(verifiedOnly and "Verified scripts only" or "Showing all scripts")
	loadScripts(search.Text)
end)

-- dashboard buttons
local key = "temu_" .. player.UserId
hitbox("Reset", home).Activated:Connect(function()
	key = "temu_" .. math.random(100000, 999999)
	toast("New key: " .. key, GREEN)
end)
hitbox("Copy", home).Activated:Connect(function()
	if setclipboard then setclipboard(key) toast("Copied " .. key, GREEN) else toast("No clipboard", RED) end
end)
hitbox("Favs", home).Activated:Connect(function() openList("Favourites", favourites) end)
hitbox("History", home).Activated:Connect(function() openList("History", history) end)
hitbox("Changes", home).Activated:Connect(function() toast("Full screen, tabs, console, ScriptBlox") end)

-- welcome screen
local welcome = make("Frame", {BackgroundColor3 = DARK, Size = px(752, 325), ZIndex = 8, Active = true}, stage)
local shade = img(1066498970, 0, 15, 752, 294, welcome, 0)
shade.ImageColor3 = Color3.new(0, 0, 0)
img(109519950550628, 20, 29, 287, 266, welcome)
img(81289038245317, 292, 55, 216, 214, welcome)
make("TextLabel", {BackgroundTransparency = 1, Position = px(527, 30), Size = px(205, 227), TextScaled = true,
	TextWrapped = true, Font = Enum.Font.SourceSans, TextColor3 = WHITE,
	Text = "Credits to the devs of making the real executor, this is a temu made version so it might not work some times, I hope I made a good job cuz I wasn't making that UI it's too complicated, cuz I used images instead of real UI components, go get the real executor tho, it's better, this is just a bad version. All respect to the DEVS of the executor."}, welcome)
local go = make("TextButton", {BackgroundColor3 = rgb(0, 255, 0), Position = px(534, 262), Size = px(188, 52),
	Text = "Continue", TextScaled = true, TextColor3 = WHITE}, welcome)
corner(go)

local logoBtn = hitbox("Logo", bar)
local homeBtn = hitbox("Home", bar)
local execBtn = hitbox("Exec", bar)
local consoleBtn = hitbox("Console", bar)
local cloudBtn = hitbox("Cloud", bar)
local closeBtn = hitbox("Close", bar)

-- stretch to any phone screen
local function stretch(parent, w, h)
	for _, o in ipairs(parent:GetChildren()) do
		if o:IsA("GuiObject") then
			local p, s = o.Position, o.Size
			local cw, ch = s.X.Scale * w + s.X.Offset, s.Y.Scale * h + s.Y.Offset
			o.Position = sc(p.X.Scale + p.X.Offset / w, p.Y.Scale + p.Y.Offset / h)
			o.Size = sc(cw / w, ch / h)
			if not o:IsA("ScrollingFrame") then stretch(o, cw, ch) end
		end
	end
end
stretch(stage, 752, 325)
stage.Size = sc(1, 1)

-- navigation
local pages = {home, execPage, consolePage, cloudPage}
local spot = {}
for _, p in ipairs(pages) do spot[p] = p.Position end
local current, hidden, loadedCloud = home, false, false

function showPage(p)
	current, hidden = p, false
	popup.Visible = false
	for _, other in ipairs(pages) do
		other.Visible = (other == p)
		other.Position = spot[other]
	end
	p.Position = spot[p] + sc(0.06, 0)
	tween(p, 0.18, {Position = spot[p]}, Enum.EasingStyle.Quint)
	if p == cloudPage and not loadedCloud then
		loadedCloud = true
		loadScripts("")
	end
end

logoBtn.Activated:Connect(function()
	hidden = not hidden
	popup.Visible = false
	local p = current
	if hidden then
		tween(p, 0.25, {Position = spot[p] + sc(1.3, 0)}, Enum.EasingStyle.Quint)
	else
		p.Visible = true
		tween(p, 0.25, {Position = spot[p]}, Enum.EasingStyle.Quint)
	end
end)

local openBtn = make("ImageButton", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 12), Size = px(47, 46), Visible = false}, gui)
setImage(openBtn, 81289038245317)

local busy = false
local function setOpen(open)
	if busy then return end
	busy = true
	if open then
		tween(openBtn, 0.1, {ImageTransparency = 1}).Completed:Wait()
		openBtn.Visible = false
		showPage(current)
		window.GroupTransparency = 1
		window.Visible = true
		tween(window, 0.15, {GroupTransparency = 0}).Completed:Wait()
	else
		popup.Visible = false
		tween(window, 0.12, {GroupTransparency = 1}).Completed:Wait()
		window.Visible = false
		openBtn.Visible = true
		tween(openBtn, 0.1, {ImageTransparency = 0}).Completed:Wait()
	end
	busy = false
end

showPage(home)
homeBtn.Activated:Connect(function() showPage(home) end)
execBtn.Activated:Connect(function() showPage(execPage) end)
consoleBtn.Activated:Connect(function() showPage(consolePage) end)
cloudBtn.Activated:Connect(function() showPage(cloudPage) end)
closeBtn.Activated:Connect(function() setOpen(false) end)

go.Activated:Connect(function()
	welcome:Destroy()
	window.Visible = false
	openBtn.Visible = true
end)

-- smooth delayed dragging
local dragInput, dragStart, startPos
local dragged = false
openBtn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragInput, dragStart, startPos = input, input.Position, openBtn.Position
		dragged = false
	end
end)
table.insert(connections, UserInputService.InputChanged:Connect(function(input)
	if not dragInput then return end
	local mouse = dragInput.UserInputType == Enum.UserInputType.MouseButton1
		and input.UserInputType == Enum.UserInputType.MouseMovement
	if input ~= dragInput and not mouse then return end
	local d = input.Position - dragStart
	if d.Magnitude > 8 then dragged = true end
	if dragged then
		local screen = gui.AbsoluteSize
		local x = math.clamp(startPos.X.Offset + d.X, -screen.X / 2 + 24, screen.X / 2 - 24)
		local y = math.clamp(startPos.Y.Offset + d.Y, 0, screen.Y - 46)
		tween(openBtn, 0.25, {Position = UDim2.new(0.5, x, 0, y)})
	end
end))
table.insert(connections, UserInputService.InputEnded:Connect(function(input)
	if dragInput and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1) then
		dragInput = nil
	end
end))
openBtn.Activated:Connect(function()
	if not dragged then setOpen(true) end
end)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera
local playerGui = player:WaitForChild("PlayerGui")

for _, name in ipairs({ "AdminMenu", "DrinkHub" }) do
	local o = playerGui:FindFirstChild(name)
	if o then o:Destroy() end
end

-- ===== Cấu hình =====
-- Logo: upload ảnh logo lên Roblox (Asset Manager > Images > Bulk Import),
-- chuột phải ảnh > Copy Asset ID, rồi dán số ID vào đây. Để trống sẽ hiện chữ "D".
local LOGO_IMAGE_ID = "79147669862896"

local LIMITS = {
	speed = { min = 16, max = 200, step = 10 },
	fly = { min = 10, max = 300, step = 10 },
	scale = { min = 60, max = 160, step = 10 },
}
local DEFAULT_SPEED = 16

local THEME = {
	bg = Color3.fromRGB(14, 19, 31),
	header = Color3.fromRGB(18, 25, 41),
	side = Color3.fromRGB(16, 22, 36),
	panel = Color3.fromRGB(22, 30, 48),
	line = Color3.fromRGB(40, 54, 82),
	accent = Color3.fromRGB(0, 162, 255),
	text = Color3.fromRGB(236, 240, 250),
	sub = Color3.fromRGB(135, 148, 178),
}

-- ===== Trạng thái =====
local state = { noclip = false, speed = false, fly = false, esp = false }
local values = { speed = 50, fly = 80 }
local collideCache = {}
local flyObjs = nil
local flyUp, flyDown = false, false

local function getHumanoid()
	local char = player.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function getRoot()
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

-- ===== Chức năng: Chạy nhanh =====
local function applySpeed()
	local hum = getHumanoid()
	if hum then
		hum.WalkSpeed = state.speed and values.speed or DEFAULT_SPEED
	end
end

-- ===== Chức năng: No Clip =====
local function restoreCollision()
	for part, original in pairs(collideCache) do
		if part and part.Parent then
			part.CanCollide = original
		end
	end
	table.clear(collideCache)
end

RunService.Stepped:Connect(function()
	if not state.noclip then return end
	local char = player.Character
	if not char then return end
	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") then
			if collideCache[part] == nil then
				collideCache[part] = part.CanCollide
			end
			part.CanCollide = false
		end
	end
end)

-- ===== Chức năng: Fly =====
local function stopFly()
	if flyObjs then
		for _, obj in pairs(flyObjs) do
			if obj and obj.Parent then obj:Destroy() end
		end
		flyObjs = nil
	end
	local hum = getHumanoid()
	if hum then hum.PlatformStand = false end
end

local function startFly()
	stopFly()
	local hrp, hum = getRoot(), getHumanoid()
	if not (hrp and hum) then return end

	local bv = Instance.new("BodyVelocity")
	bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
	bv.Velocity = Vector3.zero
	bv.Parent = hrp

	local bg = Instance.new("BodyGyro")
	bg.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
	bg.P = 1e4
	bg.CFrame = hrp.CFrame
	bg.Parent = hrp

	hum.PlatformStand = true
	flyObjs = { bv = bv, bg = bg }
end

RunService.RenderStepped:Connect(function()
	if not (state.fly and flyObjs) then return end
	local hrp, hum = getRoot(), getHumanoid()
	if not (hrp and hum) then return end

	local cam = Workspace.CurrentCamera
	local move = cam.CFrame:VectorToObjectSpace(hum.MoveDirection)
	local flat = Vector3.new(move.X, 0, move.Z)
	if flat.Magnitude > 0 then
		flat = flat.Unit * math.min(hum.MoveDirection.Magnitude, 1)
	end
	local dir = cam.CFrame:VectorToWorldSpace(flat)

	if flyUp then dir = dir + Vector3.new(0, 1, 0) end
	if flyDown then dir = dir - Vector3.new(0, 1, 0) end
	if dir.Magnitude > 1 then dir = dir.Unit end

	flyObjs.bv.Velocity = dir * values.fly

	local look = cam.CFrame.LookVector
	local face = Vector3.new(look.X, 0, look.Z)
	if face.Magnitude > 0 then
		flyObjs.bg.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + face)
	end
end)

-- ===== Chức năng: ESP Players =====
local espObjs = {}
local espShowBox, espShowName = true, true
local espConns = {}

local function removeEsp(p)
	local obj = espObjs[p]
	if obj then
		if obj.highlight then obj.highlight:Destroy() end
		if obj.billboard then obj.billboard:Destroy() end
		espObjs[p] = nil
	end
end

local function addEsp(p)
	if p == player then return end
	removeEsp(p)
	local char = p.Character
	if not char then return end
	local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
	if not head then return end

	local color = (p.Team and p.TeamColor.Color) or Color3.fromRGB(255, 80, 80)

	local hl = Instance.new("Highlight")
	hl.Adornee = char
	hl.FillColor = color
	hl.FillTransparency = 0.6
	hl.OutlineColor = Color3.new(1, 1, 1)
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Enabled = espShowBox
	hl.Parent = char

	local bb = Instance.new("BillboardGui")
	bb.Adornee = head
	bb.Size = UDim2.fromOffset(140, 34)
	bb.StudsOffset = Vector3.new(0, 2.6, 0)
	bb.AlwaysOnTop = true
	bb.Enabled = espShowName
	bb.Parent = head

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 13
	lbl.TextColor3 = color
	lbl.TextStrokeTransparency = 0.3
	lbl.Text = p.DisplayName
	lbl.Parent = bb

	espObjs[p] = { highlight = hl, billboard = bb, label = lbl, player = p }
end

local function setEsp(on)
	for _, c in ipairs(espConns) do c:Disconnect() end
	table.clear(espConns)
	for p in pairs(espObjs) do removeEsp(p) end
	if not on then return end

	local function hook(p)
		if p == player then return end
		addEsp(p)
		table.insert(espConns, p.CharacterAdded:Connect(function()
			task.wait(0.5)
			if state.esp then addEsp(p) end
		end))
	end
	for _, p in ipairs(Players:GetPlayers()) do hook(p) end
	table.insert(espConns, Players.PlayerAdded:Connect(hook))
	table.insert(espConns, Players.PlayerRemoving:Connect(removeEsp))
end

local espTimer = 0
RunService.Heartbeat:Connect(function(dt)
	if not state.esp then return end
	espTimer = espTimer + dt
	if espTimer < 0.25 then return end
	espTimer = 0
	local myRoot = getRoot()
	for p, obj in pairs(espObjs) do
		local char = p.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and myRoot then
			local dist = math.floor((hrp.Position - myRoot.Position).Magnitude)
			obj.label.Text = string.format("%s  [%dm]", p.DisplayName, dist)
		end
	end
end)

-- ===== Giao diện =====
local gui = Instance.new("ScreenGui")
gui.Name = "DrinkHub"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 100
gui.Parent = playerGui

local function corner(inst, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = inst
	return c
end

local function stroke(inst, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = inst
	return s
end

local function newLabel(parent, text, size, color, font)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color
	l.Font = font or Enum.Font.GothamMedium
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end

local function isPointer(input)
	local t = input.UserInputType
	return t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch
end

local function isMove(input)
	local t = input.UserInputType
	return t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch
end

-- Kéo thả (chuột + cảm ứng), giữ trong màn hình. Chạm nhẹ = onTap
local function makeDraggable(handle, target, onTap)
	local dragging, moved = false, false
	local dragStart, startAbs

	handle.InputBegan:Connect(function(input)
		if isPointer(input) then
			dragging, moved = true, false
			dragStart = input.Position
			startAbs = target.AbsolutePosition
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					if not moved and onTap then onTap() end
				end
			end)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if not dragging or not isMove(input) then return end
		local d = input.Position - dragStart
		if d.Magnitude > 6 then moved = true end
		if moved then
			local vp = gui.AbsoluteSize
			local sz = target.AbsoluteSize
			local x = math.clamp(startAbs.X + d.X, 0, math.max(0, vp.X - sz.X))
			local y = math.clamp(startAbs.Y + d.Y, 0, math.max(0, vp.Y - sz.Y))
			target.Position = UDim2.fromOffset(x, y)
		end
	end)
end

-- Logo (ảnh nếu có ID, không thì chữ D)
local function makeLogo(parent, size)
	local holder = Instance.new("Frame")
	holder.Size = UDim2.fromOffset(size, size)
	holder.BackgroundColor3 = THEME.bg
	holder.ClipsDescendants = true
	holder.Parent = parent
	corner(holder, size / 2)
	stroke(holder, THEME.accent, 1.5, 0.1)

	if LOGO_IMAGE_ID ~= "" then
		local img = Instance.new("ImageLabel")
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.fromScale(0.5, 0.5)
		img.Size = UDim2.fromScale(0.92, 0.92)
		img.BackgroundTransparency = 1
		img.Image = "rbxassetid://" .. LOGO_IMAGE_ID
		img.ScaleType = Enum.ScaleType.Fit
		img.Parent = holder
	else
		local l = newLabel(holder, "D", math.floor(size * 0.55), THEME.accent, Enum.Font.GothamBlack)
		l.Size = UDim2.fromScale(1, 1)
		l.TextXAlignment = Enum.TextXAlignment.Center
	end
	return holder
end

-- ===== Cửa sổ chính =====
local vp = camera.ViewportSize
local MIN_W, MIN_H = 360, 230
local defaultW = math.clamp(vp.X - 40, MIN_W, 520)
local defaultH = math.clamp(vp.Y - 40, MIN_H, 320)
local scalePercent = 100

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.fromOffset(defaultW, defaultH)
main.Position = UDim2.new(0.5, -defaultW / 2, 0.5, -defaultH / 2)
main.BackgroundColor3 = THEME.bg
main.BackgroundTransparency = 0.03
main.ClipsDescendants = true
main.Parent = gui
corner(main, 10)
stroke(main, THEME.accent, 1.5, 0.35)

local uiScale = Instance.new("UIScale")
uiScale.Scale = 1
uiScale.Parent = main

-- Thanh tiêu đề
local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, 40)
titleBar.BackgroundColor3 = THEME.header
titleBar.BorderSizePixel = 0
titleBar.Parent = main

local titleGroup = Instance.new("Frame")
titleGroup.AnchorPoint = Vector2.new(0.5, 0.5)
titleGroup.Position = UDim2.fromScale(0.5, 0.5)
titleGroup.Size = UDim2.fromOffset(150, 34)
titleGroup.BackgroundTransparency = 1
titleGroup.Parent = titleBar

local titleLayout = Instance.new("UIListLayout")
titleLayout.FillDirection = Enum.FillDirection.Horizontal
titleLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
titleLayout.VerticalAlignment = Enum.VerticalAlignment.Center
titleLayout.Padding = UDim.new(0, 8)
titleLayout.SortOrder = Enum.SortOrder.LayoutOrder
titleLayout.Parent = titleGroup

local logo = makeLogo(titleGroup, 32)
logo.LayoutOrder = 1

local titleText = Instance.new("Frame")
titleText.Size = UDim2.fromOffset(100, 34)
titleText.BackgroundTransparency = 1
titleText.LayoutOrder = 2
titleText.Parent = titleGroup

local nameLabel = newLabel(titleText, "Drink Hub", 16, THEME.text, Enum.Font.GothamBlack)
nameLabel.Size = UDim2.new(1, 0, 0, 18)
nameLabel.Position = UDim2.fromOffset(0, 1)

local byLabel = newLabel(titleText, "by Energy", 11, THEME.accent, Enum.Font.GothamMedium)
byLabel.Size = UDim2.new(1, 0, 0, 14)
byLabel.Position = UDim2.fromOffset(1, 19)

local function titleButton(text, fromRight)
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(26, 26)
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Position = UDim2.new(1, -fromRight, 0.5, 0)
	b.BackgroundColor3 = THEME.panel
	b.Text = text
	b.TextColor3 = THEME.text
	b.TextSize = 15
	b.Font = Enum.Font.GothamBold
	b.AutoButtonColor = true
	b.Parent = titleBar
	corner(b, 6)
	return b
end

local closeBtn = titleButton("✕", 8)
local plusBtn = titleButton("+", 38)
local minusBtn = titleButton("−", 68)

-- Thanh bên (tìm kiếm + tab)
local sidebar = Instance.new("Frame")
sidebar.Size = UDim2.new(0, 130, 1, -40)
sidebar.Position = UDim2.fromOffset(0, 40)
sidebar.BackgroundColor3 = THEME.side
sidebar.BorderSizePixel = 0
sidebar.Parent = main

local searchBox = Instance.new("TextBox")
searchBox.Size = UDim2.new(1, -16, 0, 28)
searchBox.Position = UDim2.fromOffset(8, 8)
searchBox.BackgroundColor3 = THEME.panel
searchBox.PlaceholderText = "Tìm chức năng..."
searchBox.PlaceholderColor3 = THEME.sub
searchBox.Text = ""
searchBox.TextColor3 = THEME.text
searchBox.Font = Enum.Font.Gotham
searchBox.TextSize = 12
searchBox.ClearTextOnFocus = false
searchBox.TextXAlignment = Enum.TextXAlignment.Left
searchBox.Parent = sidebar
corner(searchBox, 6)
stroke(searchBox, THEME.line, 1, 0.2)
local searchPad = Instance.new("UIPadding")
searchPad.PaddingLeft = UDim.new(0, 8)
searchPad.Parent = searchBox

local tabList = Instance.new("ScrollingFrame")
tabList.Size = UDim2.new(1, 0, 1, -76)
tabList.Position = UDim2.fromOffset(0, 44)
tabList.BackgroundTransparency = 1
tabList.BorderSizePixel = 0
tabList.ScrollBarThickness = 0
tabList.AutomaticCanvasSize = Enum.AutomaticSize.Y
tabList.CanvasSize = UDim2.new()
tabList.Parent = sidebar

local tabLayout = Instance.new("UIListLayout")
tabLayout.Padding = UDim.new(0, 2)
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
tabLayout.Parent = tabList

local footer = newLabel(sidebar, "v1.0  •  by Energy", 10, THEME.sub, Enum.Font.Gotham)
footer.AnchorPoint = Vector2.new(0, 1)
footer.Position = UDim2.new(0, 12, 1, -6)
footer.Size = UDim2.new(1, -16, 0, 16)

-- Khu nội dung
local contentArea = Instance.new("Frame")
contentArea.Size = UDim2.new(1, -130, 1, -40)
contentArea.Position = UDim2.fromOffset(130, 40)
contentArea.BackgroundTransparency = 1
contentArea.Parent = main

local contentTitle = newLabel(contentArea, "", 13, THEME.text, Enum.Font.GothamBold)
contentTitle.Size = UDim2.new(1, -20, 0, 20)
contentTitle.Position = UDim2.fromOffset(12, 8)

local content = Instance.new("ScrollingFrame")
content.Size = UDim2.new(1, 0, 1, -34)
content.Position = UDim2.fromOffset(0, 34)
content.BackgroundTransparency = 1
content.BorderSizePixel = 0
content.ScrollBarThickness = 3
content.ScrollBarImageColor3 = THEME.accent
content.AutomaticCanvasSize = Enum.AutomaticSize.Y
content.CanvasSize = UDim2.new()
content.Parent = contentArea

local contentPad = Instance.new("UIPadding")
contentPad.PaddingLeft = UDim.new(0, 8)
contentPad.PaddingRight = UDim.new(0, 10)
contentPad.PaddingBottom = UDim.new(0, 24)
contentPad.Parent = content

local contentLayout = Instance.new("UIListLayout")
contentLayout.Padding = UDim.new(0, 6)
contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
contentLayout.Parent = content

-- ===== Hệ thống trang / tìm kiếm =====
local pages = { "Di chuyển", "Hiển thị", "Farm", "Fix Lag", "Cài đặt" }
local items = {}
local tabs = {}
local currentPage = pages[1]
local buildPage = pages[1]
local layoutCounter = 0

local function refresh()
	local q = string.lower(searchBox.Text or "")
	contentTitle.Text = (q ~= "") and "Kết quả tìm kiếm" or currentPage
	for _, it in ipairs(items) do
		local show
		if q == "" then
			show = (it.page == currentPage)
		else
			show = string.find(string.lower(it.title), q, 1, true) ~= nil
				or string.find(it.keywords, q, 1, true) ~= nil
		end
		it.frame.Visible = show
	end
	for name, tab in pairs(tabs) do
		local active = (name == currentPage) and q == ""
		tab.bar.Visible = active
		tab.btn.TextColor3 = active and THEME.text or THEME.sub
	end
end

for i, name in ipairs(pages) do
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 32)
	btn.BackgroundTransparency = 1
	btn.Text = name
	btn.TextXAlignment = Enum.TextXAlignment.Left
	btn.Font = Enum.Font.GothamMedium
	btn.TextSize = 13
	btn.TextColor3 = THEME.sub
	btn.AutoButtonColor = false
	btn.LayoutOrder = i
	btn.Parent = tabList
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 18)
	pad.Parent = btn

	local bar = Instance.new("Frame")
	bar.Size = UDim2.fromOffset(3, 16)
	bar.AnchorPoint = Vector2.new(0, 0.5)
	bar.Position = UDim2.new(0, 8, 0.5, 0)
	bar.BackgroundColor3 = THEME.accent
	bar.BorderSizePixel = 0
	bar.Visible = false
	bar.Parent = btn
	corner(bar, 2)

	tabs[name] = { btn = btn, bar = bar }
	btn.Activated:Connect(function()
		currentPage = name
		if searchBox.Text ~= "" then
			searchBox.Text = "" -- tự gọi refresh
		else
			refresh()
		end
	end)
end

searchBox:GetPropertyChangedSignal("Text"):Connect(refresh)

-- ===== Thành phần dòng chức năng =====
local function makeRow(title, desc, keywords)
	layoutCounter = layoutCounter + 1
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 46)
	row.BackgroundColor3 = THEME.panel
	row.LayoutOrder = layoutCounter
	row.Visible = false
	row.Parent = content
	corner(row, 8)
	stroke(row, THEME.line, 1, 0.5)

	local t = newLabel(row, title, 13, THEME.text, Enum.Font.GothamMedium)
	t.Size = UDim2.new(1, -130, 0, 18)
	t.Position = UDim2.fromOffset(12, 6)
	t.TextTruncate = Enum.TextTruncate.AtEnd

	local d = newLabel(row, desc or "", 11, THEME.sub, Enum.Font.Gotham)
	d.Size = UDim2.new(1, -130, 0, 14)
	d.Position = UDim2.fromOffset(12, 25)
	d.TextTruncate = Enum.TextTruncate.AtEnd

	table.insert(items, {
		frame = row,
		page = buildPage,
		title = title,
		keywords = string.lower(keywords or ""),
	})
	return row
end

-- Ô tick vuông viền xanh giống menu mẫu
local function addToggle(title, desc, keywords, default, onChanged)
	local row = makeRow(title, desc, keywords)

	local box = Instance.new("TextButton")
	box.Text = ""
	box.AutoButtonColor = false
	box.Size = UDim2.fromOffset(26, 26)
	box.AnchorPoint = Vector2.new(1, 0.5)
	box.Position = UDim2.new(1, -12, 0.5, 0)
	box.BackgroundColor3 = THEME.bg
	box.Parent = row
	corner(box, 5)
	stroke(box, THEME.accent, 2, 0)

	local mark = newLabel(box, "✓", 17, Color3.new(1, 1, 1), Enum.Font.GothamBold)
	mark.Size = UDim2.fromScale(1, 1)
	mark.TextXAlignment = Enum.TextXAlignment.Center

	local on = false
	local function set(v)
		on = v
		box.BackgroundColor3 = on and THEME.accent or THEME.bg
		mark.Visible = on
	end
	set(default or false)

	box.Activated:Connect(function()
		set(not on)
		onChanged(on)
	end)
	return set
end

local function addStepper(title, desc, keywords, limits, initial, onChanged)
	local row = makeRow(title, desc, keywords)
	local current = initial

	local function smallButton(text, xOffset)
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(26, 26)
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, xOffset, 0.5, 0)
		b.BackgroundColor3 = THEME.bg
		b.Text = text
		b.TextColor3 = THEME.accent
		b.TextSize = 17
		b.Font = Enum.Font.GothamBold
		b.Parent = row
		corner(b, 5)
		stroke(b, THEME.accent, 1.5, 0)
		return b
	end

	local plus = smallButton("+", -12)
	local minus = smallButton("−", -102)

	local box = Instance.new("TextBox")
	box.Size = UDim2.fromOffset(48, 26)
	box.AnchorPoint = Vector2.new(1, 0.5)
	box.Position = UDim2.new(1, -44, 0.5, 0)
	box.BackgroundColor3 = THEME.bg
	box.TextColor3 = THEME.text
	box.Font = Enum.Font.GothamMedium
	box.TextSize = 13
	box.ClearTextOnFocus = false
	box.Text = tostring(current)
	box.Parent = row
	corner(box, 5)
	stroke(box, THEME.line, 1, 0.2)

	local function setValue(n)
		n = tonumber(n)
		if not n then
			box.Text = tostring(current)
			return
		end
		current = math.clamp(math.floor(n + 0.5), limits.min, limits.max)
		box.Text = tostring(current)
		onChanged(current)
	end

	plus.Activated:Connect(function() setValue(current + limits.step) end)
	minus.Activated:Connect(function() setValue(current - limits.step) end)
	box.FocusLost:Connect(function() setValue(box.Text) end)

	-- Cập nhật hiển thị từ bên ngoài (không gọi onChanged)
	return function(n)
		current = n
		box.Text = tostring(n)
	end
end

local function addAction(title, desc, keywords, buttonText, fn)
	local row = makeRow(title, desc, keywords)
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(70, 26)
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Position = UDim2.new(1, -12, 0.5, 0)
	b.BackgroundColor3 = THEME.accent
	b.Text = buttonText
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextSize = 12
	b.Font = Enum.Font.GothamBold
	b.Parent = row
	corner(b, 5)
	b.Activated:Connect(fn)
end

-- ===== Phóng to / thu nhỏ =====
local setScaleDisplay

local function applyScale(percent)
	scalePercent = math.clamp(percent, LIMITS.scale.min, LIMITS.scale.max)
	uiScale.Scale = scalePercent / 100
end

local function changeScale(delta)
	applyScale(scalePercent + delta)
	if setScaleDisplay then setScaleDisplay(scalePercent) end
end

plusBtn.Activated:Connect(function() changeScale(LIMITS.scale.step) end)
minusBtn.Activated:Connect(function() changeScale(-LIMITS.scale.step) end)

-- Kéo góc dưới phải để đổi kích thước tự do
local grip = Instance.new("TextButton")
grip.Size = UDim2.fromOffset(24, 24)
grip.AnchorPoint = Vector2.new(1, 1)
grip.Position = UDim2.new(1, -2, 1, -2)
grip.BackgroundTransparency = 1
grip.Text = "◢"
grip.TextColor3 = THEME.accent
grip.TextSize = 16
grip.Font = Enum.Font.GothamBold
grip.ZIndex = 20
grip.Parent = main

do
	local resizing = false
	local startPos, startSize
	grip.InputBegan:Connect(function(input)
		if isPointer(input) then
			resizing = true
			startPos = input.Position
			startSize = main.Size
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then resizing = false end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not resizing or not isMove(input) then return end
		local s = uiScale.Scale
		local d = (input.Position - startPos) / s
		local room = (gui.AbsoluteSize - main.AbsolutePosition) / s
		local w = math.clamp(startSize.X.Offset + d.X, MIN_W, math.max(MIN_W, room.X))
		local h = math.clamp(startSize.Y.Offset + d.Y, MIN_H, math.max(MIN_H, room.Y))
		main.Size = UDim2.fromOffset(w, h)
	end)
end

makeDraggable(titleBar, main, nil)


-- ===== Tối ưu đồ họa / lưu trạng thái để khôi phục =====
local graphicsCache = {}
local graphicsApplied = false
local fogCache = {}
local fogApplied = false

local function cacheAndSet(cache, obj, property, value)
	if not obj then return end
	local ok, old = pcall(function() return obj[property] end)
	if not ok then return end
	table.insert(cache, { object = obj, property = property, value = old })
	pcall(function() obj[property] = value end)
end

local function restoreCache(cache)
	for i = #cache, 1, -1 do
		local item = cache[i]
		if item.object and item.object.Parent then
			pcall(function() item.object[item.property] = item.value end)
		end
	end
	table.clear(cache)
end

local function applyLowGraphics()
	if graphicsApplied then return end
	graphicsApplied = true
	local lighting = game:GetService("Lighting")
	cacheAndSet(graphicsCache, lighting, "GlobalShadows", false)
	cacheAndSet(graphicsCache, lighting, "EnvironmentDiffuseScale", 0)
	cacheAndSet(graphicsCache, lighting, "EnvironmentSpecularScale", 0)

	local terrain = Workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		cacheAndSet(graphicsCache, terrain, "Decoration", false)
		cacheAndSet(graphicsCache, terrain, "WaterWaveSize", 0)
		cacheAndSet(graphicsCache, terrain, "WaterWaveSpeed", 0)
		cacheAndSet(graphicsCache, terrain, "WaterReflectance", 0)
	end

	for _, obj in ipairs(Workspace:GetDescendants()) do
		if obj:IsA("BasePart") then
			cacheAndSet(graphicsCache, obj, "CastShadow", false)
			cacheAndSet(graphicsCache, obj, "Reflectance", 0)
			cacheAndSet(graphicsCache, obj, "Material", Enum.Material.SmoothPlastic)
		elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam")
			or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
			cacheAndSet(graphicsCache, obj, "Enabled", false)
		elseif obj:IsA("PostEffect") then
			cacheAndSet(graphicsCache, obj, "Enabled", false)
		end
	end
end

local function removeFog()
	if fogApplied then return end
	fogApplied = true
	local lighting = game:GetService("Lighting")
	cacheAndSet(fogCache, lighting, "FogStart", 0)
	cacheAndSet(fogCache, lighting, "FogEnd", 1000000)
	for _, obj in ipairs(lighting:GetDescendants()) do
		if obj:IsA("Atmosphere") then
			cacheAndSet(fogCache, obj, "Density", 0)
			cacheAndSet(fogCache, obj, "Haze", 0)
			cacheAndSet(fogCache, obj, "Glare", 0)
		end
	end
end

local function restoreGraphics()
	restoreCache(graphicsCache)
	restoreCache(fogCache)
	graphicsApplied = false
	fogApplied = false
end


-- ===== Nội dung các trang =====
buildPage = "Di chuyển"
addToggle("No Clip", "Đi xuyên tường và vật cản", "noclip xuyen tuong", false, function(on)
	state.noclip = on
	if not on then restoreCollision() end
end)
addToggle("Chạy nhanh", "Tăng tốc độ chạy", "speed chay nhanh toc do", false, function(on)
	state.speed = on
	applySpeed()
end)
addStepper("Tốc độ chạy", "Từ 16 đến 200", "speed chay toc do", LIMITS.speed, values.speed, function(n)
	values.speed = n
	if state.speed then applySpeed() end
end)

local flyPad -- khai báo trước để dùng trong callback
addToggle("Fly", "Bay tự do theo hướng camera", "fly bay", false, function(on)
	state.fly = on
	flyUp, flyDown = false, false
	if on then startFly() else stopFly() end
	if flyPad then flyPad.Visible = on end
end)
addStepper("Tốc độ bay", "Từ 10 đến 300", "fly bay speed toc do", LIMITS.fly, values.fly, function(n)
	values.fly = n
end)

buildPage = "Hiển thị"
addToggle("ESP Players", "Hiện người chơi xuyên tường", "esp player nguoi choi", false, function(on)
	state.esp = on
	setEsp(on)
end)
addToggle("ESP: Viền sáng", "Tô viền quanh nhân vật", "esp highlight vien sang", true, function(on)
	espShowBox = on
	for _, obj in pairs(espObjs) do obj.highlight.Enabled = on end
end)
addToggle("ESP: Tên & khoảng cách", "Hiện tên và số mét", "esp name ten distance khoang cach", true, function(on)
	espShowName = on
	for _, obj in pairs(espObjs) do obj.billboard.Enabled = on end
end)


-- Trang Farm: công cụ quét/thống kê NPC; không tự gửi lệnh đánh hoặc nhận quest.
buildPage = "Farm"
do
	local row = makeRow("Quét quái", "Tìm NPC có Humanoid trong Workspace", "farm quest mob npc quai")
	local status = newLabel(row, "Chưa quét", 11, THEME.accent, Enum.Font.Gotham)
	status.AnchorPoint = Vector2.new(1, 0.5)
	status.Position = UDim2.new(1, -92, 0.5, 0)
	status.Size = UDim2.fromOffset(76, 24)
	status.TextXAlignment = Enum.TextXAlignment.Right

	local scan = Instance.new("TextButton")
	scan.Size = UDim2.fromOffset(70, 26)
	scan.AnchorPoint = Vector2.new(1, 0.5)
	scan.Position = UDim2.new(1, -12, 0.5, 0)
	scan.BackgroundColor3 = THEME.accent
	scan.Text = "Quét"
	scan.TextColor3 = Color3.new(1, 1, 1)
	scan.TextSize = 12
	scan.Font = Enum.Font.GothamBold
	scan.Parent = row
	corner(scan, 5)

	scan.Activated:Connect(function()
		local count, nearestName, nearestDistance = 0, nil, math.huge
		local myRoot = getRoot()
		for _, obj in ipairs(Workspace:GetDescendants()) do
			if obj:IsA("Model") and obj ~= player.Character then
				local hum = obj:FindFirstChildOfClass("Humanoid")
				local root = obj:FindFirstChild("HumanoidRootPart")
				if hum and hum.Health > 0 and root then
					count = count + 1
					if myRoot then
						local distance = (root.Position - myRoot.Position).Magnitude
						if distance < nearestDistance then
							nearestDistance = distance
							nearestName = obj.Name
						end
					end
				end
			end
		end
		if nearestName then
			status.Text = string.format("%d NPC • %s", count, nearestName)
		else
			status.Text = string.format("%d NPC", count)
		end
	end)
end
do
	local row = makeRow("Tự động nhận nhiệm vụ & đánh quái", "Chưa tích hợp logic riêng của Blox Fruits", "auto farm quest attack")
	local note = newLabel(row, "Cần API hợp lệ của game", 10, THEME.sub, Enum.Font.Gotham)
	note.AnchorPoint = Vector2.new(1, 0.5)
	note.Position = UDim2.new(1, -12, 0.5, 0)
	note.Size = UDim2.fromOffset(145, 24)
	note.TextXAlignment = Enum.TextXAlignment.Right
end

-- Trang Fix Lag
buildPage = "Fix Lag"
addAction("Giảm đồ họa mạnh", "Tắt bóng, phản chiếu và hiệu ứng nặng", "fix lag fps graphics low", "Áp dụng", applyLowGraphics)
addAction("Xóa sương mù", "Giảm Fog và hiệu ứng Atmosphere", "fog mist sương mù", "Áp dụng", removeFog)
addAction("Khôi phục đồ họa", "Khôi phục các thuộc tính đã thay đổi", "restore reset graphics khoi phuc", "Khôi phục", restoreGraphics)


buildPage = "Cài đặt"
setScaleDisplay = addStepper("Kích thước menu", "Phóng to / thu nhỏ (%)", "scale size zoom kich thuoc phong to thu nho",
	LIMITS.scale, scalePercent, function(n)
		applyScale(n)
	end)
addAction("Đặt lại menu", "Về cỡ và vị trí mặc định", "reset dat lai mac dinh", "Đặt lại", function()
	applyScale(100)
	if setScaleDisplay then setScaleDisplay(100) end
	main.Size = UDim2.fromOffset(defaultW, defaultH)
	main.Position = UDim2.new(0.5, -defaultW / 2, 0.5, -defaultH / 2)
end)
do
	local info = makeRow("Drink Hub v1.0", "by Energy  •  RightShift để ẩn/hiện", "drink hub energy")
end

refresh()

-- ===== Nút lên/xuống khi bay (mobile) =====
flyPad = Instance.new("Frame")
flyPad.Name = "FlyPad"
flyPad.Size = UDim2.fromOffset(56, 120)
flyPad.Position = UDim2.new(1, -170, 1, -200)
flyPad.BackgroundTransparency = 1
flyPad.Visible = false
flyPad.Parent = gui

local function padButton(text, y, setter)
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(56, 56)
	b.Position = UDim2.fromOffset(0, y)
	b.BackgroundColor3 = THEME.header
	b.BackgroundTransparency = 0.1
	b.Text = text
	b.TextColor3 = THEME.text
	b.TextSize = 22
	b.Font = Enum.Font.GothamBold
	b.AutoButtonColor = true
	b.Parent = flyPad
	corner(b, 28)
	stroke(b, THEME.accent, 1.5, 0.2)

	b.InputBegan:Connect(function(i)
		if isPointer(i) then setter(true) end
	end)
	b.InputEnded:Connect(function(i)
		if isPointer(i) then setter(false) end
	end)
end
padButton("▲", 0, function(v) flyUp = v end)
padButton("▼", 64, function(v) flyDown = v end)

-- ===== Nút tròn logo bật/tắt menu (kéo thả được) =====
local toggleHolder = Instance.new("Frame")
toggleHolder.Name = "ToggleMenu"
toggleHolder.Size = UDim2.fromOffset(48, 48)
toggleHolder.Position = UDim2.new(1, -68, 0.5, -24)
toggleHolder.BackgroundTransparency = 1
toggleHolder.ZIndex = 10
toggleHolder.Parent = gui

local toggleLogo = makeLogo(toggleHolder, 48)

local overlay = Instance.new("TextButton")
overlay.Size = UDim2.fromScale(1, 1)
overlay.BackgroundTransparency = 1
overlay.Text = ""
overlay.ZIndex = 12
overlay.Parent = toggleHolder

makeDraggable(overlay, toggleHolder, function()
	main.Visible = not main.Visible
end)

closeBtn.Activated:Connect(function()
	main.Visible = false
end)

-- ===== Phím tắt (PC) =====
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	local k = input.KeyCode
	if k == Enum.KeyCode.RightShift then
		main.Visible = not main.Visible
	elseif state.fly and k == Enum.KeyCode.Space then
		flyUp = true
	elseif state.fly and (k == Enum.KeyCode.LeftControl or k == Enum.KeyCode.LeftShift) then
		flyDown = true
	end
end)

UserInputService.InputEnded:Connect(function(input)
	local k = input.KeyCode
	if k == Enum.KeyCode.Space then
		flyUp = false
	elseif k == Enum.KeyCode.LeftControl or k == Enum.KeyCode.LeftShift then
		flyDown = false
	end
end)

-- ===== Hồi sinh =====
player.CharacterAdded:Connect(function()
	table.clear(collideCache)
	flyObjs = nil
	task.wait(1)
	applySpeed()
	if state.fly then startFly() end
end)

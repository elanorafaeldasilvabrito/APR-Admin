-- APR-Admin Pro v5.6 (MAIN) - LocalScript
-- v5.6: trava anti-duplicado (mata TODAS as janelas antigas),
-- UIScale automatico pra caber na tela (header nunca fica fora),
-- drag 1:1 dividindo pela escala, clamp que nao teleporta.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

-- ANTI-DUPLICADO: destroi qualquer janela antiga, quantas tiver
if _G.APRAdminGui then pcall(function() _G.APRAdminGui:Destroy() end) _G.APRAdminGui = nil end
local function matarAntigas(parent)
	if not parent then return end
	for _, v in ipairs(parent:GetChildren()) do
		if v.Name == "APRAdmin" then pcall(function() v:Destroy() end) end
	end
end
matarAntigas(PlayerGui)
pcall(function() matarAntigas(game:GetService("CoreGui")) end)
pcall(function() if gethui then matarAntigas(gethui()) end end)

local COMPACT = true
local GLITCH_TOP = Vector3.new(166, 1530, 196)
local GLITCH_BOTTOM = Vector3.new(-192, -41, 185)
local GLITCH_VOID_Y = -999
local GLITCH_STEP_Y = 700
local GLITCH_TOP_STEPS = 1
local HUG_TIMEOUT = 0.12
local TROLL_REFRESH = 0.8
local TOGGLE_KEY = Enum.KeyCode.RightControl

local PURE_WHITE = Color3.fromRGB(255, 255, 255)
local SILVER = Color3.fromRGB(205, 208, 218)
local GRAY = Color3.fromRGB(132, 136, 148)
local BG = Color3.fromRGB(9, 10, 13)
local PANEL = Color3.fromRGB(15, 16, 21)
local CARD = Color3.fromRGB(22, 24, 32)
local BTN_DARK = Color3.fromRGB(30, 32, 42)
local GREEN_STATE = Color3.fromRGB(70, 215, 130)
local RED_STATE = Color3.fromRGB(235, 80, 95)
local YELLOW = Color3.fromRGB(255, 210, 90)

local function safeCall(fn, fallback)
	local ok, res = pcall(fn)
	if ok then return res end
	return fallback
end

local function safeWaitRemotes()
	local folder = safeCall(function()
		return ReplicatedStorage:FindFirstChild("HugRemotes") or ReplicatedStorage:WaitForChild("HugRemotes", 5)
	end, nil)
	if not folder then return nil, nil end
	local req = safeCall(function()
		return folder:FindFirstChild("HugRequest") or folder:WaitForChild("HugRequest", 5)
	end, nil)
	local state = safeCall(function()
		return folder:FindFirstChild("HugState") or folder:WaitForChild("HugState", 5)
	end, nil)
	return req, state
end

local HugRequest, HugState = safeWaitRemotes()

local connections = {}
local function track(conn)
	if conn then table.insert(connections, conn) end
	return conn
end
local function disconnectAll()
	for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
	table.clear(connections)
end

local function corner(o, r)
	return safeCall(function()
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, r or 10)
		c.Parent = o
		return c
	end, nil)
end

local function stroke(o, c, t, tr)
	return safeCall(function()
		local s = Instance.new("UIStroke")
		s.Color = c or PURE_WHITE
		s.Thickness = t or 1
		s.Transparency = tr or 0.8
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = o
		return s
	end, nil)
end

local function notify(text)
	pcall(function()
		StarterGui:SetCore("SendNotification", {
			Title = "APR-Admin Pro",
			Text = tostring(text),
			Duration = 3
		})
	end)
end

local function getHumanoid(plr)
	local char = plr and plr.Character
	return char and char:FindFirstChildOfClass("Humanoid") or nil
end

local function getHRP(plrOrChar)
	local char = plrOrChar
	if typeof(plrOrChar) == "Instance" and plrOrChar:IsA("Player") then
		char = plrOrChar.Character
	end
	return char and char:FindFirstChild("HumanoidRootPart") or nil
end

local function isHugged(plr)
	return safeCall(function() return plr and plr:GetAttribute("IsHugged") == true end, false)
end

local function getViewport()
	local cam = workspace.CurrentCamera
	return cam and cam.ViewportSize or Vector2.new(1280, 720)
end

-- GUI
local Gui = Instance.new("ScreenGui")
Gui.Name = "APRAdmin"
Gui.ResetOnSpawn = false
Gui.IgnoreGuiInset = true
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.DisplayOrder = 999
Gui.Parent = PlayerGui
_G.APRAdminGui = Gui

local WIDTH = 360
local HEADER_HEIGHT = 54
local BTN_H = 34
local BTN_GAP = 6
local SEARCH_H = 36
local LIST_H = 122
local LIST_Y = SEARCH_H + 6
local SEL_Y = LIST_Y + LIST_H + 6
local ROW1_Y = SEL_Y + 28
local ROW2_Y = ROW1_Y + BTN_H + BTN_GAP
local ROW3_Y = ROW2_Y + BTN_H + BTN_GAP
local TOOL_Y = ROW3_Y + BTN_H + BTN_GAP
local TOOL_H = 32
local TROLL_Y = TOOL_Y + TOOL_H + 8
local TROLL_H = 118
local SOLTAR_Y = TROLL_Y + TROLL_H + 8
local FULL_HEIGHT = HEADER_HEIGHT + 8 + (SOLTAR_Y + BTN_H) + 34

local Frame = Instance.new("Frame")
Frame.Name = "MainWindow"
Frame.Size = UDim2.new(0, WIDTH, 0, FULL_HEIGHT)
Frame.AnchorPoint = Vector2.new(0.5, 0.5)
Frame.Position = UDim2.new(0.5, 0, 0.5, 0)
Frame.BackgroundColor3 = BG
Frame.BackgroundTransparency = 0.03
Frame.BorderSizePixel = 0
Frame.ClipsDescendants = true
Frame.Parent = Gui
corner(Frame, 16)
stroke(Frame, PURE_WHITE, 1.3, 0.7)

-- ESCALA: encolhe pra caber na tela, header nunca fica fora
local UIScaleObj = Instance.new("UIScale")
UIScaleObj.Parent = Frame

local function fitToScreen()
	local vp = getViewport()
	UIScaleObj.Scale = math.min(1, (vp.X - 12) / WIDTH, (vp.Y - 12) / FULL_HEIGHT)
end
fitToScreen()

local function clampAbsPos(absPos)
	local vp = getViewport()
	local size = Frame.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		size = Vector2.new(WIDTH, FULL_HEIGHT) * UIScaleObj.Scale
	end
	local minX = math.min(0, vp.X - size.X)
	local maxX = math.max(0, vp.X - size.X)
	local minY = math.min(0, vp.Y - size.Y)
	local maxY = math.max(0, vp.Y - size.Y)
	return Vector2.new(
		math.clamp(absPos.X, minX, maxX),
		math.clamp(absPos.Y, minY, maxY)
	)
end

local function clampFrameToViewport()
	fitToScreen()
	if Frame.Parent and Frame.AnchorPoint == Vector2.zero then
		local c = clampAbsPos(Frame.AbsolutePosition)
		local s = UIScaleObj.Scale
		Frame.Position = UDim2.fromOffset(c.X / s, c.Y / s)
	end
end

local camConn = nil
local function bindCamera(cam)
	if camConn then pcall(function() camConn:Disconnect() end) camConn = nil end
	if not cam then return end
	camConn = track(cam:GetPropertyChangedSignal("ViewportSize"):Connect(clampFrameToViewport))
end
bindCamera(workspace.CurrentCamera)
track(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	task.defer(function()
		clampFrameToViewport()
		bindCamera(workspace.CurrentCamera)
	end)
end))

-- Header
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, HEADER_HEIGHT)
Header.BackgroundColor3 = PANEL
Header.BorderSizePixel = 0
Header.Active = true
Header.Parent = Frame

local TopLine = Instance.new("Frame")
TopLine.Size = UDim2.new(1, 0, 0, 2)
TopLine.BackgroundColor3 = PURE_WHITE
TopLine.BorderSizePixel = 0
TopLine.Active = false
TopLine.Parent = Header

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -124, 0, 22)
Title.Position = UDim2.new(0, 16, 0, 6)
Title.BackgroundTransparency = 1
Title.Active = false
Title.Text = "APR-ADMIN // MAIN"
Title.TextColor3 = PURE_WHITE
Title.Font = Enum.Font.GothamBlack
Title.TextSize = 17
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local Sub = Instance.new("TextLabel")
Sub.Size = UDim2.new(1, -124, 0, 18)
Sub.Position = UDim2.new(0, 16, 0, 29)
Sub.BackgroundTransparency = 1
Sub.Active = false
Sub.Text = "bug player • troll esp • click tool"
Sub.TextColor3 = SILVER
Sub.Font = Enum.Font.GothamMedium
Sub.TextSize = 10
Sub.TextXAlignment = Enum.TextXAlignment.Left
Sub.TextTruncate = Enum.TextTruncate.AtEnd
Sub.Parent = Header

local TOP_BTN = 40
local function makeTopBtn(txt, xOffset)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, TOP_BTN, 0, TOP_BTN)
	b.Position = UDim2.new(1, xOffset, 0, (HEADER_HEIGHT - TOP_BTN) / 2)
	b.BackgroundColor3 = BTN_DARK
	b.Text = txt
	b.TextColor3 = PURE_WHITE
	b.Font = Enum.Font.GothamBold
	b.TextSize = 15
	b.BorderSizePixel = 0
	b.AutoButtonColor = false
	b.ZIndex = 5
	b.Parent = Header
	corner(b, 9)
	stroke(b, PURE_WHITE, 1, 0.78)
	return b
end

local Close = makeTopBtn("✕", -(TOP_BTN + 10))
local MinBtn = makeTopBtn("—", -(TOP_BTN + 10) - (TOP_BTN + 6))

-- DRAG 1:1 (divide pela escala, senao teleporta/fica lento)
local dragging = false
local dragStart = nil
local startPos = nil

local function beginDrag(input)
	if dragging or not Gui.Enabled then return end
	local t = input.UserInputType
	if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
	if input.Position.X >= MinBtn.AbsolutePosition.X then return end

	local abs = Frame.AbsolutePosition
	local s = UIScaleObj.Scale
	Frame.AnchorPoint = Vector2.zero
	Frame.Position = UDim2.fromOffset(abs.X / s, abs.Y / s)

	dragging = true
	dragStart = input.Position
	startPos = abs

	local conn
	conn = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
		if input.UserInputState == Enum.UserInputState.End then
			dragging = false
			if conn then conn:Disconnect() end
		end
	end)
end

track(Header.InputBegan:Connect(beginDrag))
track(UserInputService.InputChanged:Connect(function(input)
	if not dragging then return end
	local t = input.UserInputType
	if t ~= Enum.UserInputType.MouseMovement and t ~= Enum.UserInputType.Touch then return end
	local delta = input.Position - dragStart
	local nextAbs = clampAbsPos(startPos + Vector2.new(delta.X, delta.Y))
	local s = UIScaleObj.Scale
	Frame.Position = UDim2.fromOffset(nextAbs.X / s, nextAbs.Y / s)
end))

-- Body
local Body = Instance.new("Frame")
Body.Size = UDim2.new(1, -28, 1, -(HEADER_HEIGHT + 14))
Body.Position = UDim2.new(0, 14, 0, HEADER_HEIGHT + 8)
Body.BackgroundTransparency = 1
Body.Parent = Frame

local Search = Instance.new("TextBox")
Search.Size = UDim2.new(1, -70, 0, SEARCH_H)
Search.BackgroundColor3 = CARD
Search.PlaceholderText = "Buscar jogador..."
Search.Text = ""
Search.TextColor3 = PURE_WHITE
Search.PlaceholderColor3 = GRAY
Search.Font = Enum.Font.Gotham
Search.TextSize = 13
Search.ClearTextOnFocus = false
Search.BorderSizePixel = 0
Search.TextXAlignment = Enum.TextXAlignment.Left
Search.Parent = Body
corner(Search, 9)
stroke(Search, PURE_WHITE, 1, 0.85)
local SearchPad = Instance.new("UIPadding")
SearchPad.PaddingLeft = UDim.new(0, 10)
SearchPad.PaddingRight = UDim.new(0, 10)
SearchPad.Parent = Search

local RefreshBtn = Instance.new("TextButton")
RefreshBtn.Size = UDim2.new(0, 62, 0, SEARCH_H)
RefreshBtn.Position = UDim2.new(1, -62, 0, 0)
RefreshBtn.BackgroundColor3 = BTN_DARK
RefreshBtn.Text = "ATUALIZAR"
RefreshBtn.TextColor3 = PURE_WHITE
RefreshBtn.Font = Enum.Font.GothamBold
RefreshBtn.TextSize = 9
RefreshBtn.BorderSizePixel = 0
RefreshBtn.AutoButtonColor = false
RefreshBtn.Parent = Body
corner(RefreshBtn, 9)
stroke(RefreshBtn, PURE_WHITE, 1, 0.8)

local List = Instance.new("ScrollingFrame")
List.Size = UDim2.new(1, 0, 0, LIST_H)
List.Position = UDim2.new(0, 0, 0, LIST_Y)
List.BackgroundColor3 = PANEL
List.BorderSizePixel = 0
List.ScrollBarThickness = 4
List.ScrollBarImageColor3 = PURE_WHITE
List.AutomaticCanvasSize = Enum.AutomaticSize.Y
List.CanvasSize = UDim2.new(0, 0, 0, 0)
List.Parent = Body
corner(List, 10)
stroke(List, PURE_WHITE, 1, 0.88)

local ListLayout = Instance.new("UIListLayout")
ListLayout.Padding = UDim.new(0, 5)
ListLayout.SortOrder = Enum.SortOrder.LayoutOrder
ListLayout.Parent = List

local ListPad = Instance.new("UIPadding")
ListPad.PaddingTop = UDim.new(0, 5)
ListPad.PaddingBottom = UDim.new(0, 5)
ListPad.PaddingLeft = UDim.new(0, 5)
ListPad.PaddingRight = UDim.new(0, 5)
ListPad.Parent = List

local EmptyLabel = Instance.new("TextLabel")
EmptyLabel.Size = UDim2.new(1, -10, 0, 28)
EmptyLabel.Position = UDim2.new(0, 5, 0, 8)
EmptyLabel.BackgroundTransparency = 1
EmptyLabel.Text = "Nenhum jogador encontrado."
EmptyLabel.TextColor3 = GRAY
EmptyLabel.Font = Enum.Font.Gotham
EmptyLabel.TextSize = 12
EmptyLabel.Visible = false
EmptyLabel.Parent = List

local SelectedLabel = Instance.new("TextLabel")
SelectedLabel.Size = UDim2.new(1, -80, 0, 22)
SelectedLabel.Position = UDim2.new(0, 0, 0, SEL_Y)
SelectedLabel.BackgroundTransparency = 1
SelectedLabel.Text = "ALVO: Nenhum jogador selecionado"
SelectedLabel.TextColor3 = SILVER
SelectedLabel.Font = Enum.Font.GothamBold
SelectedLabel.TextSize = 12
SelectedLabel.TextXAlignment = Enum.TextXAlignment.Left
SelectedLabel.TextTruncate = Enum.TextTruncate.AtEnd
SelectedLabel.Parent = Body

local ClearTargetBtn = Instance.new("TextButton")
ClearTargetBtn.Size = UDim2.new(0, 74, 0, 22)
ClearTargetBtn.Position = UDim2.new(1, -74, 0, SEL_Y)
ClearTargetBtn.BackgroundColor3 = BTN_DARK
ClearTargetBtn.Text = "LIMPAR"
ClearTargetBtn.TextColor3 = PURE_WHITE
ClearTargetBtn.Font = Enum.Font.GothamBold
ClearTargetBtn.TextSize = 10
ClearTargetBtn.BorderSizePixel = 0
ClearTargetBtn.AutoButtonColor = false
ClearTargetBtn.Parent = Body
corner(ClearTargetBtn, 6)
stroke(ClearTargetBtn, PURE_WHITE, 1, 0.82)

local function mkBtn(txt, x, y, w, h, inverted)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, w, 0, h)
	b.Position = UDim2.new(0, x, 0, y)
	b.BackgroundColor3 = inverted and PURE_WHITE or BTN_DARK
	b.Text = txt
	b.TextColor3 = inverted and BG or PURE_WHITE
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.BorderSizePixel = 0
	b.AutoButtonColor = false
	b.Parent = Body
	corner(b, 9)
	stroke(b, PURE_WHITE, 1, inverted and 0.15 or 0.76)
	track(b.MouseEnter:Connect(function()
		pcall(function() TweenService:Create(b, TweenInfo.new(0.1), { BackgroundTransparency = 0.12 }):Play() end)
	end))
	track(b.MouseLeave:Connect(function()
		pcall(function() TweenService:Create(b, TweenInfo.new(0.1), { BackgroundTransparency = 0 }):Play() end)
	end))
	return b
end

local innerW = WIDTH - 28
local gap = 10
local colW = math.floor((innerW - gap) / 2)
local rx = colW + gap

local HugBtn = mkBtn("HUG ADMIN", 0, ROW1_Y, colW, BTN_H, true)
local BugBtn = mkBtn("BUG PLAYER: OFF", rx, ROW1_Y, colW, BTN_H, false)
local ViewBtn = mkBtn("VER: OFF", 0, ROW2_Y, innerW, BTN_H, false)
local EspBtn = mkBtn("ESP: OFF", 0, ROW3_Y, colW, BTN_H, false)
local TrollEspBtn = mkBtn("ESP TROLL: OFF", rx, ROW3_Y, colW, BTN_H, false)
local ToolBtn = mkBtn("CLICK SELECT TOOL", 0, TOOL_Y, innerW, TOOL_H, false)

local TrollList = Instance.new("Frame")
TrollList.Size = UDim2.new(1, 0, 0, TROLL_H)
TrollList.Position = UDim2.new(0, 0, 0, TROLL_Y)
TrollList.BackgroundColor3 = PANEL
TrollList.BorderSizePixel = 0
TrollList.Parent = Body
corner(TrollList, 10)
stroke(TrollList, PURE_WHITE, 1, 0.85)

local TrollTitle = Instance.new("TextLabel")
TrollTitle.Size = UDim2.new(1, -16, 0, 22)
TrollTitle.Position = UDim2.new(0, 10, 0, 4)
TrollTitle.BackgroundTransparency = 1
TrollTitle.Text = "TROLL BALLS (INDIVIDUAL • COR)"
TrollTitle.TextColor3 = SILVER
TrollTitle.Font = Enum.Font.GothamBold
TrollTitle.TextSize = 11
TrollTitle.TextXAlignment = Enum.TextXAlignment.Left
TrollTitle.Parent = TrollList

local TrollRows = {}
for i = 1, 3 do
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -14, 0, 26)
	row.Position = UDim2.new(0, 7, 0, 28 + (i - 1) * 29)
	row.BackgroundColor3 = CARD
	row.BorderSizePixel = 0
	row.Parent = TrollList
	corner(row, 8)

	local dot = Instance.new("Frame")
	dot.Size = UDim2.new(0, 10, 0, 10)
	dot.Position = UDim2.new(0, 10, 0.5, -5)
	dot.BackgroundColor3 = RED_STATE
	dot.BorderSizePixel = 0
	dot.Parent = row
	corner(dot, 5)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -128, 1, 0)
	lbl.Position = UDim2.new(0, 28, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = "Troll " .. i .. " [OFF]"
	lbl.TextColor3 = RED_STATE
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = row

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 96, 0, 24)
	btn.Position = UDim2.new(1, -100, 0.5, -12)
	btn.BackgroundColor3 = BTN_DARK
	btn.Text = "APERTAR"
	btn.TextColor3 = PURE_WHITE
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 11
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = false
	btn.Parent = row
	corner(btn, 6)
	stroke(btn, PURE_WHITE, 1, 0.72)

	TrollRows[i] = { dot = dot, lbl = lbl, btn = btn }
end

local SoltarBtn = mkBtn("SOLTAR / THROW", 0, SOLTAR_Y, innerW, BTN_H, false)

local Status = Instance.new("TextLabel")
Status.Size = UDim2.new(1, -28, 0, 22)
Status.Position = UDim2.new(0, 14, 1, -28)
Status.BackgroundTransparency = 1
Status.Text = "● pronto"
Status.TextColor3 = GREEN_STATE
Status.Font = Enum.Font.GothamBold
Status.TextSize = 12
Status.TextXAlignment = Enum.TextXAlignment.Left
Status.TextTruncate = Enum.TextTruncate.AtEnd
Status.Parent = Frame

local function setStatus(t, cor)
	pcall(function()
		Status.Text = "● " .. tostring(t)
		Status.TextColor3 = cor or SILVER
	end)
end

local Selected = nil
local BugarAtivo = false
local Viewing = false
local Pegando = false
local EspAtivo = false
local TrollEspAtivo = false
local TrollBusy = { false, false, false }
local Closing = false
local Minimizado = false
local BugGeneration = 0
local EspConnections = {}
local EspCharConns = {}
local pararBugar

local EspFolder = Instance.new("Folder")
EspFolder.Name = "APR_ESP"
EspFolder.Parent = Gui

local TrollEspFolder = Instance.new("Folder")
TrollEspFolder.Name = "APR_TROLL_ESP"
TrollEspFolder.Parent = Gui

local function setToggleButton(btn, on, onText, offText)
	btn.Text = on and onText or offText
	btn.BackgroundColor3 = on and PURE_WHITE or BTN_DARK
	btn.TextColor3 = on and BG or PURE_WHITE
end

local function updateSelectedLabel()
	if Selected and Selected.Parent then
		local hug = isHugged(Selected)
		SelectedLabel.Text = "ALVO: " .. Selected.DisplayName .. " (@" .. Selected.Name .. ")" .. (hug and " [HUG]" or "")
		SelectedLabel.TextColor3 = hug and GREEN_STATE or SILVER
	else
		SelectedLabel.Text = "ALVO: Nenhum jogador selecionado"
		SelectedLabel.TextColor3 = SILVER
	end
end

local function setSelected(plr)
	Selected = plr
	updateSelectedLabel()
end

local function ensureSelected()
	if Selected and Selected.Parent == Players then return Selected end
	Selected = nil
	updateSelectedLabel()
	return nil
end

local function restoreCameraToSelf()
	pcall(function()
		local cam = workspace.CurrentCamera
		local hum = getHumanoid(Player)
		if cam and hum then cam.CameraSubject = hum end
	end)
end

local function setMinimized(state)
	Minimizado = state
	Body.Visible = not Minimizado
	Status.Visible = not Minimizado
	MinBtn.Text = Minimizado and "+" or "—"
	pcall(function()
		TweenService:Create(Frame, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.new(0, WIDTH, 0, Minimizado and HEADER_HEIGHT or FULL_HEIGHT)
		}):Play()
	end)
end
track(MinBtn.MouseButton1Click:Connect(function() setMinimized(not Minimizado) end))

local function refreshList()
	safeCall(function()
		for _, v in ipairs(List:GetChildren()) do
			if v:IsA("TextButton") then v:Destroy() end
		end
		local busca = string.lower((Search.Text or ""):gsub("^%s+", ""):gsub("%s+$", ""))
		local players = Players:GetPlayers()
		table.sort(players, function(a, b)
			local an, bn = string.lower(a.DisplayName or a.Name), string.lower(b.DisplayName or b.Name)
			if an == bn then return string.lower(a.Name) < string.lower(b.Name) end
			return an < bn
		end)
		local ordem, count = 0, 0
		for _, plr in ipairs(players) do
			if plr ~= Player then
				local m1 = string.find(string.lower(plr.Name), busca, 1, true)
				local m2 = string.find(string.lower(plr.DisplayName or ""), busca, 1, true)
				if busca == "" or m1 or m2 then
					ordem += 1
					count += 1
					local sel = (Selected == plr)
					local b = Instance.new("TextButton")
					b.Name = "Plr_" .. tostring(plr.UserId)
					b.LayoutOrder = ordem
					b.Size = UDim2.new(1, -6, 0, 38)
					b.BackgroundColor3 = sel and PURE_WHITE or CARD
					b.Text = "   " .. plr.DisplayName .. " (@" .. plr.Name .. ")"
					b.TextColor3 = sel and BG or PURE_WHITE
					b.Font = Enum.Font.GothamBold
					b.TextSize = 12
					b.TextXAlignment = Enum.TextXAlignment.Left
					b.BorderSizePixel = 0
					b.AutoButtonColor = false
					b.Parent = List
					corner(b, 8)
					stroke(b, PURE_WHITE, 1, sel and 0.15 or 0.85)
					b.MouseButton1Click:Connect(function()
						setSelected(plr)
						refreshList()
						setStatus("alvo selecionado: @" .. plr.Name, GREEN_STATE)
					end)
				end
			end
		end
		EmptyLabel.Visible = (count == 0)
		Sub.Text = string.format("bug player • troll esp • click tool  [%d online]", math.max(0, #players - 1))
		updateSelectedLabel()
	end)
end

track(Search:GetPropertyChangedSignal("Text"):Connect(refreshList))
track(RefreshBtn.MouseButton1Click:Connect(function()
	refreshList()
	setStatus("lista atualizada", SILVER)
end))
track(ClearTargetBtn.MouseButton1Click:Connect(function()
	setSelected(nil)
	refreshList()
	setStatus("alvo limpo", SILVER)
end))
track(Players.PlayerAdded:Connect(function() task.defer(refreshList) end))
track(Players.PlayerRemoving:Connect(function(plr)
	if Selected == plr then
		if Viewing then Viewing = false; restoreCameraToSelf(); setToggleButton(ViewBtn, false, "UNVIEW", "VER: OFF") end
		if BugarAtivo and pararBugar then pararBugar() end
		setSelected(nil)
	end
	task.defer(refreshList)
end))
task.defer(refreshList)

local function pegar(plr)
	if not plr or not plr.Parent or not plr.Character then return false end
	if not HugRequest then
		setStatus("HugRequest não encontrado", RED_STATE)
		return false
	end
	if isHugged(plr) then
		updateSelectedLabel()
		return true
	end
	if Pegando then return isHugged(plr) end
	Pegando = true
	setStatus("pegando " .. (plr.DisplayName or plr.Name) .. "...", PURE_WHITE)
	pcall(function()
		local hum = Player.Character and Player.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum:UnequipTools() end
		HugRequest:FireServer("tryGrab", plr.Character)
	end)
	local deadline = os.clock() + HUG_TIMEOUT
	while os.clock() < deadline do
		if isHugged(plr) then break end
		task.wait()
	end
	Pegando = false
	local ok = isHugged(plr)
	updateSelectedLabel()
	setStatus(ok and ("pegou " .. plr.DisplayName) or "sem resposta do remote", ok and GREEN_STATE or RED_STATE)
	return ok
end

pararBugar = function()
	BugGeneration += 1
	BugarAtivo = false
	setToggleButton(BugBtn, false, "BUG PLAYER: ON", "BUG PLAYER: OFF")
end

local function comecarBugar()
	local target = ensureSelected()
	if not target then
		notify("Selecione um jogador")
		setStatus("selecione um alvo primeiro", RED_STATE)
		return
	end
	if not HugRequest then
		notify("HugRequest não encontrado")
		setStatus("remote HugRequest ausente", RED_STATE)
		return
	end
	BugGeneration += 1
	local gen = BugGeneration
	BugarAtivo = true
	setToggleButton(BugBtn, true, "BUG PLAYER: ON", "BUG PLAYER: OFF")
	setStatus("bug ativo em @" .. target.Name, GREEN_STATE)
	task.spawn(function()
		while BugarAtivo and gen == BugGeneration and not Closing do
			local plr = ensureSelected()
			if not plr or plr.Parent ~= Players then
				setStatus("alvo inválido (bug off)", YELLOW)
				break
			end
			if not plr.Character or not getHRP(plr) then
				task.wait()
				continue
			end
			if not isHugged(plr) then
				pcall(function() HugRequest:FireServer("tryGrab", plr.Character) end)
				for _ = 1, 3 do
					if isHugged(plr) then break end
					task.wait()
				end
				if not isHugged(plr) then continue end
			end
			for i = 1, GLITCH_TOP_STEPS do
				if not BugarAtivo or gen ~= BugGeneration or Closing then break end
				if not isHugged(plr) then break end
				local hrp = getHRP(Player)
				if not hrp then break end
				pcall(function()
					hrp.AssemblyLinearVelocity = Vector3.new(math.random(-400, 400), 900, math.random(-400, 400))
					hrp.AssemblyAngularVelocity = Vector3.new(300, 500, 300)
					hrp.CFrame = CFrame.new(GLITCH_TOP) * CFrame.Angles(0, math.rad(i * 45), 0)
				end)
				task.wait()
			end
			if not BugarAtivo or gen ~= BugGeneration or Closing then break end
			if not isHugged(plr) then continue end
			local step = 0
			while BugarAtivo and gen == BugGeneration and not Closing do
				if not isHugged(plr) then break end
				step += 1
				local hrp = getHRP(Player)
				if not hrp then break end
				local y = math.max(GLITCH_VOID_Y, GLITCH_BOTTOM.Y - (step * GLITCH_STEP_Y))
				pcall(function()
					hrp.AssemblyLinearVelocity = Vector3.new(-700, -1200, 700)
					hrp.AssemblyAngularVelocity = Vector3.new(-400, 600, -400)
					hrp.CFrame = CFrame.new(GLITCH_BOTTOM.X, y, GLITCH_BOTTOM.Z) * CFrame.Angles(math.rad(step * 35), 0, 0)
				end)
				if y <= GLITCH_VOID_Y + 12 then break end
				task.wait()
			end
		end
		if gen == BugGeneration then
			pararBugar()
			if not Closing then setStatus("bug player parado", SILVER) end
		end
	end)
end

local function getTrollPart(index)
	local map = workspace:FindFirstChild("Map")
	local tower = map and map:FindFirstChild("Tower")
	local spawn = tower and tower:FindFirstChild("Spawn")
	if not spawn then return nil end
	local target = nil
	if index == 1 then
		target = safeCall(function() return spawn.Reward2.RockTroll.RockButton.PressPart end, nil)
	elseif index == 2 then
		target = safeCall(function() return spawn.Reward1.TrollButton.PressPart end, nil)
	elseif index == 3 then
		target = safeCall(function()
			local r1 = spawn:FindFirstChild("Reward1")
			local ch = r1 and r1:GetChildren()
			return ch and ch[16] or nil
		end, nil)
	end
	if target and not target:IsA("BasePart") then
		target = safeCall(function() return target:FindFirstChildWhichIsA("BasePart", true) end, nil)
	end
	return target
end

local function isPartGreenNormal(part)
	if not part or not part:IsA("BasePart") or not part.Parent then return false end
	local col = part.Color
	if col.R > 0.65 and col.G < 0.35 then return false end
	if col.G >= col.R * 0.95 and col.G > 0.25 then return true end
	return (col.R + col.G + col.B) > 0.9
end

local function refreshTrollColors()
	for i = 1, 3 do
		local part = getTrollPart(i)
		local active = isPartGreenNormal(part)
		local row = TrollRows[i]
		if row then
			row.dot.BackgroundColor3 = active and GREEN_STATE or RED_STATE
			row.lbl.TextColor3 = active and GREEN_STATE or RED_STATE
			row.lbl.Text = string.format("Troll %d [%s]", i, active and "VERDE" or "OFF")
		end
	end
end

local function hideVisuals(part, saved)
	for _, d in ipairs(part:GetDescendants()) do
		if d:IsA("Decal") or d:IsA("Texture") then
			table.insert(saved, { obj = d, prop = "Transparency", val = d.Transparency })
			d.Transparency = 1
		elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter")
			or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Highlight") or d:IsA("Light") then
			table.insert(saved, { obj = d, prop = "Enabled", val = d.Enabled })
			d.Enabled = false
		end
	end
end

local function restoreVisuals(saved)
	for _, item in ipairs(saved) do
		pcall(function()
			if item.obj and item.obj.Parent then item.obj[item.prop] = item.val end
		end)
	end
end

local function getLocalFoot()
	local char = Player.Character
	if not char then return nil end
	return char:FindFirstChild("LeftFoot") or char:FindFirstChild("RightFoot")
		or char:FindFirstChild("Left Leg") or char:FindFirstChild("Right Leg")
		or char:FindFirstChild("HumanoidRootPart")
end

local function apertarTrollIndividual(index)
	if TrollBusy[index] then return end
	local part = getTrollPart(index)
	local char = Player.Character
	local foot = getLocalFoot()
	if not part or not char or not foot then
		setStatus("Troll " .. index .. " indisponível", RED_STATE)
		refreshTrollColors()
		return
	end
	TrollBusy[index] = true
	local origCF, origTrans, origCollide, origAnchored, origCast, origLocalTrans =
		part.CFrame, part.Transparency, part.CanCollide, part.Anchored, part.CastShadow, part.LocalTransparencyModifier
	local savedVis = {}
	task.spawn(function()
		local touched = false
		local conn = safeCall(function()
			return part.Touched:Connect(function(hit)
				if hit == foot or hit:IsDescendantOf(char) then touched = true end
			end)
		end, nil)
		pcall(function()
			hideVisuals(part, savedVis)
			part.Anchored = true; part.CanCollide = false; part.CastShadow = false
			part.Transparency = 1; part.LocalTransparencyModifier = 1
			for _ = 1, 3 do
				local f = getLocalFoot()
				if not f then break end
				part.CFrame = f.CFrame * CFrame.new(0, -0.35, 0)
				task.wait(0.02)
			end
		end)
		local t0 = os.clock()
		while not touched and (os.clock() - t0) < 0.45 do
			local f = getLocalFoot()
			if f and (part.Position - f.Position).Magnitude <= 3.2 then touched = true; break end
			task.wait(0.02)
		end
		if conn then pcall(function() conn:Disconnect() end) end
		pcall(function()
			part.CFrame = origCF; part.Anchored = origAnchored; part.CanCollide = origCollide
			part.CastShadow = origCast; part.Transparency = origTrans; part.LocalTransparencyModifier = origLocalTrans
			restoreVisuals(savedVis)
		end)
		TrollBusy[index] = false
		refreshTrollColors()
		setStatus(string.format("Troll %d: %s", index, touched and "pisou & ocultou" or "restaurado"), touched and GREEN_STATE or SILVER)
	end)
end

local function clearEsp()
	for _, c in ipairs(EspConnections) do pcall(function() c:Disconnect() end) end
	table.clear(EspConnections)
	for _, c in ipairs(EspCharConns) do pcall(function() c:Disconnect() end) end
	table.clear(EspCharConns)
	pcall(function() for _, o in ipairs(EspFolder:GetChildren()) do o:Destroy() end end)
end

local function removeEspForPlayer(plr)
	for _, o in ipairs(EspFolder:GetChildren()) do
		if o:GetAttribute("UserId") == plr.UserId then pcall(function() o:Destroy() end) end
	end
end

local function attachEsp(plr)
	if plr == Player then return end
	local function apply(char)
		if not EspAtivo or not char or Closing then return end
		task.spawn(function()
			local hrp = char:FindFirstChild("HumanoidRootPart") or safeCall(function() return char:WaitForChild("HumanoidRootPart", 5) end, nil)
			local hum = char:FindFirstChildOfClass("Humanoid") or safeCall(function() return char:WaitForChild("Humanoid", 5) end, nil)
			if not EspAtivo or Closing or not hrp or not hum then return end
			removeEspForPlayer(plr)
			local hl = Instance.new("Highlight")
			hl.Name = "ESP_" .. plr.Name
			hl.Adornee = char
			hl.FillColor = PURE_WHITE; hl.FillTransparency = 0.85
			hl.OutlineColor = PURE_WHITE; hl.OutlineTransparency = 0.25
			hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			hl:SetAttribute("UserId", plr.UserId)
			hl.Parent = EspFolder
			local bb = Instance.new("BillboardGui")
			bb.Name = "ESPName_" .. plr.Name
			bb.Adornee = hrp
			bb.Size = UDim2.new(0, 140, 0, 24)
			bb.StudsOffset = Vector3.new(0, 3.2, 0)
			bb.AlwaysOnTop = true
			bb:SetAttribute("UserId", plr.UserId)
			bb.Parent = EspFolder
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.new(1, 0, 1, 0)
			tl.BackgroundTransparency = 0.35; tl.BackgroundColor3 = BG
			tl.TextColor3 = PURE_WHITE; tl.Font = Enum.Font.GothamBold; tl.TextSize = 11
			tl.Text = plr.DisplayName
			tl.Parent = bb
			corner(tl, 6)
			local conn
			conn = RunService.RenderStepped:Connect(function()
				if not EspAtivo or Closing or not plr.Parent or not char.Parent or not char:FindFirstChildOfClass("Humanoid") then
					pcall(function() hl:Destroy() end)
					pcall(function() bb:Destroy() end)
					if conn then
						pcall(function() conn:Disconnect() end)
						for i, c in ipairs(EspConnections) do
							if c == conn then table.remove(EspConnections, i) break end
						end
					end
				else
					tl.Text = plr.DisplayName .. " (@" .. plr.Name .. ")"
				end
			end)
			table.insert(EspConnections, conn)
		end)
	end
	if plr.Character then apply(plr.Character) end
	table.insert(EspCharConns, plr.CharacterAdded:Connect(apply))
end

local function setEsp(state)
	EspAtivo = state
	setToggleButton(EspBtn, state, "ESP: ON", "ESP: OFF")
	clearEsp()
	if state then
		for _, p in ipairs(Players:GetPlayers()) do attachEsp(p) end
		table.insert(EspCharConns, Players.PlayerAdded:Connect(function(p)
			if EspAtivo and not Closing then attachEsp(p) end
		end))
		setStatus("ESP ligado", GREEN_STATE)
	else
		setStatus("ESP desligado", SILVER)
	end
end

local function clearTrollEsp()
	pcall(function() for _, o in ipairs(TrollEspFolder:GetChildren()) do o:Destroy() end end)
end

local function renderTrollEsp()
	clearTrollEsp()
	if not TrollEspAtivo then return end
	for i = 1, 3 do
		local part = getTrollPart(i)
		if part then
			local active = isPartGreenNormal(part)
			local hl = Instance.new("Highlight")
			hl.Name = "TrollHL_" .. i
			hl.Adornee = part
			hl.FillColor = active and GREEN_STATE or RED_STATE
			hl.OutlineColor = PURE_WHITE; hl.FillTransparency = 0.45; hl.OutlineTransparency = 0.1
			hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			hl.Parent = TrollEspFolder
			local bg = Instance.new("BillboardGui")
			bg.Name = "TrollBB_" .. i
			bg.Adornee = part; bg.Size = UDim2.new(0, 110, 0, 26); bg.StudsOffset = Vector3.new(0, 2.8, 0); bg.AlwaysOnTop = true; bg.Parent = TrollEspFolder
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, 0, 1, 0); lbl.BackgroundColor3 = BG; lbl.BackgroundTransparency = 0.2
			lbl.TextColor3 = active and GREEN_STATE or RED_STATE; lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 11
			lbl.Text = string.format("TROLL #%d [%s]", i, active and "ON" or "OFF")
			lbl.Parent = bg
			corner(lbl, 5)
			stroke(lbl, PURE_WHITE, 1, 0.75)
		end
	end
end

local function setTrollEsp(state)
	TrollEspAtivo = state
	setToggleButton(TrollEspBtn, state, "ESP TROLL: ON", "ESP TROLL: OFF")
	renderTrollEsp()
	setStatus(state and "ESP Troll ligado" or "ESP Troll desligado", state and GREEN_STATE or SILVER)
end

local function giveClickSelectTool()
	local backpack = Player:FindFirstChildOfClass("Backpack") or safeCall(function() return Player:WaitForChild("Backpack", 3) end, nil)
	if not backpack then
		setStatus("Backpack não encontrada", RED_STATE)
		return
	end
	local old = backpack:FindFirstChild("ClickSelect")
	if old then pcall(function() old:Destroy() end) end
	local equipped = Player.Character and Player.Character:FindFirstChild("ClickSelect")
	if equipped then pcall(function() equipped:Destroy() end) end
	local tool = Instance.new("Tool")
	tool.Name = "ClickSelect"
	tool.ToolTip = "Toque/clique em um jogador para selecioná-lo no APR-Admin"
	tool.RequiresHandle = false
	tool.CanBeDropped = false
	tool.Parent = backpack
	tool.Activated:Connect(function()
		pcall(function()
			local mouse = Player:GetMouse()
			local target = mouse and mouse.Target
			if not target then return end
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= Player and plr.Character and target:IsDescendantOf(plr.Character) then
					setSelected(plr)
					refreshList()
					setStatus("selecionado via Tool: @" .. plr.Name, GREEN_STATE)
					break
				end
			end
		end)
	end)
	setStatus("Tool ClickSelect entregue na Backpack", GREEN_STATE)
	notify("ClickSelect adicionado na Backpack")
end

track(HugBtn.MouseButton1Click:Connect(function()
	local target = ensureSelected()
	if not target then notify("Selecione um jogador"); setStatus("selecione um alvo primeiro", RED_STATE); return end
	task.spawn(pegar, target)
end))
track(BugBtn.MouseButton1Click:Connect(function()
	if BugarAtivo then pararBugar(); setStatus("bug player desligado", SILVER) else comecarBugar() end
end))
track(ViewBtn.MouseButton1Click:Connect(function()
	local cam = workspace.CurrentCamera
	if not cam then return end
	if Viewing then
		Viewing = false
		restoreCameraToSelf()
		setToggleButton(ViewBtn, false, "UNVIEW", "VER: OFF")
		setStatus("câmera restaurada", SILVER)
		return
	end
	local target = ensureSelected()
	local hum = target and getHumanoid(target)
	if not hum then
		setStatus("alvo sem humanoid para visualizar", RED_STATE)
		return
	end
	Viewing = true
	cam.CameraSubject = hum
	setToggleButton(ViewBtn, true, "UNVIEW", "VER: OFF")
	setStatus("visualizando @" .. target.Name, GREEN_STATE)
end))
track(EspBtn.MouseButton1Click:Connect(function() setEsp(not EspAtivo) end))
track(TrollEspBtn.MouseButton1Click:Connect(function() setTrollEsp(not TrollEspAtivo) end))
track(ToolBtn.MouseButton1Click:Connect(giveClickSelectTool))
for i = 1, 3 do
	track(TrollRows[i].btn.MouseButton1Click:Connect(function() apertarTrollIndividual(i) end))
end
track(SoltarBtn.MouseButton1Click:Connect(function()
	pararBugar()
	if HugRequest then
		local ok = pcall(function() HugRequest:FireServer("throw") end)
		setStatus(ok and "throw enviado" or "falha ao enviar throw", ok and GREEN_STATE or RED_STATE)
	else
		setStatus("HugRequest ausente", RED_STATE)
	end
end))

if HugState then
	track(safeCall(function()
		return HugState.OnClientEvent:Connect(function(acao)
			if acao == "started" or acao == "ended" then
				updateSelectedLabel()
				task.defer(refreshList)
			end
		end)
	end, nil))
end

track(UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == TOGGLE_KEY then
		Gui.Enabled = not Gui.Enabled
		setStatus(Gui.Enabled and "UI visível" or "UI ocultada (RCtrl)", SILVER)
	end
end))

task.spawn(function()
	while not Closing and Gui.Parent do
		refreshTrollColors()
		if TrollEspAtivo then renderTrollEsp() end
		updateSelectedLabel()
		task.wait(TROLL_REFRESH)
	end
end)

track(Close.MouseButton1Click:Connect(function()
	if Closing then return end
	Closing = true
	pararBugar(); setEsp(false); setTrollEsp(false)
	restoreCameraToSelf()
	disconnectAll()
	if _G.APRAdminGui == Gui then _G.APRAdminGui = nil end
	pcall(function() Gui:Destroy() end)
end))

refreshList()
refreshTrollColors()
if not HugRequest then
	setStatus("carregado (HugRequest ausente)", YELLOW)
	notify("APR-Admin Pro v5.6 carregado (sem HugRequest)")
else
	setStatus("pronto (remotes OK)", GREEN_STATE)
	notify("APR-Admin Pro v5.6 carregado")
end

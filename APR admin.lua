-- // APR-Admin Pro v5.1 (MAIN) - LocalScript
-- Melhorias: drag corrigido, cleanup de conexões, UI mais estável, estados consistentes,
-- ESP/TrollESP mais confiáveis, validações extras, hotkey toggle, seleção/refresh melhorados.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- CONFIG
local CONFIG = {
  GLITCH_TOP = Vector3.new(166, 1530, 196),
  GLITCH_BOTTOM = Vector3.new(-192, -41, 185),
  GLITCH_VOID_Y = -999,
  GLITCH_STEP_Y = 48,
  GLITCH_TOP_STEPS = 10,
  GLITCH_TOP_WAIT = 0.03,
  GLITCH_DOWN_WAIT = 0.03,
  BUG_RETRY_WAIT = 0.45,
  HUG_WAIT = 0.35,
  TROLL_TOUCH_TIMEOUT = 0.45,
  TROLL_REFRESH = 0.8,
  TOGGLE_KEY = Enum.KeyCode.RightControl,
}

-- LIMPA VERSÃO ANTERIOR
local existing = PlayerGui:FindFirstChild("APRAdmin")
if existing then pcall(function() existing:Destroy() end) end

-- CORES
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

-- UTIL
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
  for _, c in ipairs(connections) do
    pcall(function() c:Disconnect() end)
  end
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
      Duration = 3,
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

local function isAlive(plr)
  local hum = getHumanoid(plr)
  return hum ~= nil and hum.Health > 0
end

local function isHugged(plr)
  return safeCall(function() return plr and plr:GetAttribute("IsHugged") == true end, false)
end

-- GUI
local Gui = Instance.new("ScreenGui")
Gui.Name = "APRAdmin"
Gui.ResetOnSpawn = false
Gui.IgnoreGuiInset = true
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.DisplayOrder = 999
Gui.Parent = PlayerGui

local WIDTH = 430
local FULL_HEIGHT = 676
local HEADER_HEIGHT = 68

local Frame = Instance.new("Frame")
Frame.Name = "MainWindow"
Frame.Size = UDim2.new(0, WIDTH, 0, FULL_HEIGHT)
Frame.Position = UDim2.new(0, 28, 0.5, -(FULL_HEIGHT / 2))
Frame.BackgroundColor3 = BG
Frame.BackgroundTransparency = 0.03
Frame.BorderSizePixel = 0
Frame.ClipsDescendants = true
Frame.Visible = true
Frame.Parent = Gui
corner(Frame, 16)
stroke(Frame, PURE_WHITE, 1.3, 0.7)

local UIScale = Instance.new("UIScale")
UIScale.Parent = Frame

local function getViewport()
  local cam = workspace.CurrentCamera
  return cam and cam.ViewportSize or Vector2.new(1280, 720)
end

local function updateScale()
  local vp = getViewport()
  UIScale.Scale = math.clamp(math.min(vp.X / 500, vp.Y / (FULL_HEIGHT + 40), 1), 0.72, 1.05)
end
updateScale()

local function bindCamera(cam)
  if not cam then return end
  track(cam:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale))
end
bindCamera(workspace.CurrentCamera)
track(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
  task.defer(function()
    updateScale()
    bindCamera(workspace.CurrentCamera)
  end)
end))

-- HEADER
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, HEADER_HEIGHT)
Header.BackgroundColor3 = PANEL
Header.BorderSizePixel = 0
Header.Parent = Frame

local TopLine = Instance.new("Frame")
TopLine.Size = UDim2.new(1, 0, 0, 2)
TopLine.BackgroundColor3 = PURE_WHITE
TopLine.BorderSizePixel = 0
TopLine.Parent = Header

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -112, 0, 28)
Title.Position = UDim2.new(0, 16, 0, 10)
Title.BackgroundTransparency = 1
Title.Text = "APR-ADMIN // MAIN"
Title.TextColor3 = PURE_WHITE
Title.Font = Enum.Font.GothamBlack
Title.TextSize = 20
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local Sub = Instance.new("TextLabel")
Sub.Size = UDim2.new(1, -112, 0, 18)
Sub.Position = UDim2.new(0, 16, 0, 38)
Sub.BackgroundTransparency = 1
Sub.Text = "bug player • troll esp • click tool  [RCtrl: ocultar]"
Sub.TextColor3 = SILVER
Sub.Font = Enum.Font.GothamMedium
Sub.TextSize = 11
Sub.TextXAlignment = Enum.TextXAlignment.Left
Sub.Parent = Header

local function makeTopBtn(txt, xOffset)
  local b = Instance.new("TextButton")
  b.Size = UDim2.new(0, 36, 0, 36)
  b.Position = UDim2.new(1, xOffset, 0, 16)
  b.BackgroundColor3 = BTN_DARK
  b.Text = txt
  b.TextColor3 = PURE_WHITE
  b.Font = Enum.Font.GothamBold
  b.TextSize = 15
  b.BorderSizePixel = 0
  b.AutoButtonColor = false
  b.Parent = Header
  corner(b, 9)
  stroke(b, PURE_WHITE, 1, 0.78)
  return b
end

local MinBtn = makeTopBtn("—", -88)
local CloseBtn = makeTopBtn("✕", -46)

-- DRAG (corrigido)
local dragging = false
local dragInput = nil
local dragStart = nil
local startPos = nil

local function clampToViewport(pos)
  local vp = getViewport()
  local scale = UIScale.Scale
  local w = Frame.AbsoluteSize.X
  local h = Frame.AbsoluteSize.Y
  local minX = 0
  local minY = 0
  local maxX = math.max(0, vp.X - w)
  local maxY = math.max(0, vp.Y - h)
  local x = math.clamp(pos.X.Offset, minX, maxX)
  local y = math.clamp(pos.Y.Offset, minY, maxY)
  return UDim2.fromOffset(x, y)
end

local function beginDrag(input)
  if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
    return
  end
  dragging = true
  dragInput = input
  dragStart = input.Position
  startPos = Frame.Position
end

local function endDrag(input)
  if input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
    dragging = false
    dragInput = nil
  end
end

track(Header.InputBegan:Connect(beginDrag))
track(UserInputService.InputChanged:Connect(function(input)
  if not dragging then return end
  if input ~= dragInput and input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
    return
  end
  local delta = input.Position - dragStart
  local nextPos = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
  Frame.Position = clampToViewport(nextPos)
end))
track(UserInputService.InputEnded:Connect(endDrag))

-- BODY
local Body = Instance.new("Frame")
Body.Size = UDim2.new(1, -28, 1, -(HEADER_HEIGHT + 14))
Body.Position = UDim2.new(0, 14, 0, HEADER_HEIGHT + 8)
Body.BackgroundTransparency = 1
Body.Parent = Frame

local Search = Instance.new("TextBox")
Search.Size = UDim2.new(1, -78, 0, 38)
Search.Position = UDim2.new(0, 0, 0, 0)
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
RefreshBtn.Size = UDim2.new(0, 72, 0, 38)
RefreshBtn.Position = UDim2.new(1, -72, 0, 0)
RefreshBtn.BackgroundColor3 = BTN_DARK
RefreshBtn.Text = "ATUALIZAR"
RefreshBtn.TextColor3 = PURE_WHITE
RefreshBtn.Font = Enum.Font.GothamBold
RefreshBtn.TextSize = 10
RefreshBtn.BorderSizePixel = 0
RefreshBtn.AutoButtonColor = false
RefreshBtn.Parent = Body
corner(RefreshBtn, 9)
stroke(RefreshBtn, PURE_WHITE, 1, 0.8)

local List = Instance.new("ScrollingFrame")
List.Size = UDim2.new(1, 0, 0, 174)
List.Position = UDim2.new(0, 0, 0, 44)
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
SelectedLabel.Position = UDim2.new(0, 0, 0, 224)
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
ClearTargetBtn.Position = UDim2.new(1, -74, 0, 224)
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
  b.TextSize = 12
  b.BorderSizePixel = 0
  b.AutoButtonColor = false
  b.Parent = Body
  corner(b, 9)
  stroke(b, PURE_WHITE, 1, inverted and 0.15 or 0.76)
  track(b.MouseEnter:Connect(function()
    pcall(function()
      TweenService:Create(b, TweenInfo.new(0.1), { BackgroundTransparency = 0.12 }):Play()
    end)
  end))
  track(b.MouseLeave:Connect(function()
    pcall(function()
      TweenService:Create(b, TweenInfo.new(0.1), { BackgroundTransparency = 0 }):Play()
    end)
  end))
  return b
end

local innerW = WIDTH - 28
local gap = 10
local colW = math.floor((innerW - gap) / 2)
local rx = colW + gap

local HugBtn = mkBtn("HUG ADMIN", 0, 252, colW, 38, true)
local BugBtn = mkBtn("BUG PLAYER: OFF", rx, 252, colW, 38, false)
local CtrlBtn = mkBtn("CONTROLLBUG: OFF", 0, 298, colW, 38, false)
local ViewBtn = mkBtn("VER: OFF", rx, 298, colW, 38, false)
local EspBtn = mkBtn("ESP: OFF", 0, 344, colW, 38, false)
local TrollEspBtn = mkBtn("ESP TROLL: OFF", rx, 344, colW, 38, false)
local ToolBtn = mkBtn("CLICK SELECT TOOL", 0, 390, innerW, 36, false)

-- TROLL BALLS
local TrollList = Instance.new("Frame")
TrollList.Size = UDim2.new(1, 0, 0, 128)
TrollList.Position = UDim2.new(0, 0, 0, 434)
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
  row.Size = UDim2.new(1, -14, 0, 30)
  row.Position = UDim2.new(0, 7, 0, 28 + (i - 1) * 32)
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

local SoltarBtn = mkBtn("SOLTAR / THROW", 0, 570, innerW, 38, false)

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

local function setStatus(text, color)
  pcall(function()
    Status.Text = "● " .. tostring(text)
    Status.TextColor3 = color or SILVER
  end)
end

-- ESTADO
local Selected = nil
local BugarAtivo = false
local ControllBugAtivo = false
local Viewing = false
local Pegando = false
local EspAtivo = false
local TrollEspAtivo = false
local TrollBusy = { false, false, false }
local Closing = false
local Minimizado = false

local BugGeneration = 0
local ControllGeneration = 0
local ControllConn = nil
local EspConnections = {}
local EspCharConns = {}

local EspFolder = Instance.new("Folder")
EspFolder.Name = "APR_ESP"
EspFolder.Parent = Gui

local TrollEspFolder = Instance.new("Folder")
TrollEspFolder.Name = "APR_TROLL_ESP"
TrollEspFolder.Parent = Gui

-- UI HELPERS
local function setToggleButton(btn, on, onText, offText)
  btn.Text = on and onText or offText
  btn.BackgroundColor3 = on and PURE_WHITE or BTN_DARK
  btn.TextColor3 = on and BG or PURE_WHITE
end

local function getSelectedName()
  if Selected and Selected.Parent then
    return Selected.DisplayName .. " (@" .. Selected.Name .. ")"
  end
  return nil
end

local function updateSelectedLabel()
  local name = getSelectedName()
  if name then
    local hugTxt = isHugged(Selected) and " [HUG]" or ""
    SelectedLabel.Text = "ALVO: " .. name .. hugTxt
    SelectedLabel.TextColor3 = isHugged(Selected) and GREEN_STATE or SILVER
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
  if Selected and Selected.Parent == Players then
    return Selected
  end
  Selected = nil
  updateSelectedLabel()
  return nil
end

-- MINIMIZAR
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

track(MinBtn.MouseButton1Click:Connect(function()
  setMinimized(not Minimizado)
end))

-- LISTA DE JOGADORES
local function clearListButtons()
  for _, child in ipairs(List:GetChildren()) do
    if child:IsA("TextButton") then
      child:Destroy()
    end
  end
end

local function refreshList()
  safeCall(function()
    clearListButtons()
    local query = string.lower((Search.Text or ""):gsub("^%s+", ""):gsub("%s+$", ""))
    local players = Players:GetPlayers()
    table.sort(players, function(a, b)
      local an = string.lower(a.DisplayName or a.Name)
      local bn = string.lower(b.DisplayName or b.Name)
      if an == bn then
        return string.lower(a.Name) < string.lower(b.Name)
      end
      return an < bn
    end)

    local count = 0
    local order = 0
    for _, plr in ipairs(players) do
      if plr ~= LocalPlayer then
        local nameMatch = string.find(string.lower(plr.Name), query, 1, true)
        local displayMatch = string.find(string.lower(plr.DisplayName or ""), query, 1, true)
        if query == "" or nameMatch or displayMatch then
          count += 1
          order += 1
          local isSel = (Selected == plr)
          local b = Instance.new("TextButton")
          b.Name = "Plr_" .. tostring(plr.UserId)
          b.LayoutOrder = order
          b.Size = UDim2.new(1, -6, 0, 38)
          b.BackgroundColor3 = isSel and PURE_WHITE or CARD
          b.Text = "   " .. plr.DisplayName .. " (@" .. plr.Name .. ")"
          b.TextColor3 = isSel and BG or PURE_WHITE
          b.Font = Enum.Font.GothamBold
          b.TextSize = 12
          b.TextXAlignment = Enum.TextXAlignment.Left
          b.BorderSizePixel = 0
          b.AutoButtonColor = false
          b.Parent = List
          corner(b, 8)
          stroke(b, PURE_WHITE, 1, isSel and 0.15 or 0.85)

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

track(Players.PlayerAdded:Connect(function()
  task.defer(refreshList)
end))
track(Players.PlayerRemoving:Connect(function(plr)
  if Selected == plr then
    Selected = nil
    if Viewing then
      Viewing = false
      local cam = workspace.CurrentCamera
      local hum = getHumanoid(LocalPlayer)
      if cam and hum then cam.CameraSubject = hum end
      setToggleButton(ViewBtn, false, "UNVIEW", "VER: OFF")
    end
    if BugarAtivo then pararBugar() end
    if ControllBugAtivo then pararControllBug() end
    updateSelectedLabel()
  end
  task.defer(refreshList)
end))

-- HUG / CONTROLE
local function pegar(plr)
  if Pegando or not plr or not plr.Parent or not plr.Character or not HugRequest then
    if not HugRequest then setStatus("HugRequest não encontrado", RED_STATE) end
    return false
  end
  Pegando = true
  setStatus("pegando " .. (plr.DisplayName or plr.Name) .. "...", PURE_WHITE)
  pcall(function()
    local hum = getHumanoid(LocalPlayer)
    if hum then hum:UnequipTools() end
    HugRequest:FireServer("tryGrab", plr.Character)
  end)
  task.wait(CONFIG.HUG_WAIT)
  Pegando = false
  local ok = isHugged(plr)
  updateSelectedLabel()
  setStatus(ok and ("pegou " .. (plr.DisplayName or plr.Name)) or "sem resposta do remote", ok and GREEN_STATE or RED_STATE)
  return ok
end

function pararControllBug()
  ControllGeneration += 1
  ControllBugAtivo = false
  if ControllConn then
    pcall(function() ControllConn:Disconnect() end)
    ControllConn = nil
  end
  setToggleButton(CtrlBtn, false, "CONTROLLBUG: ON", "CONTROLLBUG: OFF")
end

local function setControllBug(state, plr)
  pararControllBug()
  if not state then
    setStatus("controllbug desligado", SILVER)
    return
  end
  if not plr or not plr.Parent or not plr.Character then
    notify("Selecione um jogador válido")
    setStatus("alvo inválido para controllbug", RED_STATE)
    return
  end
  ControllGeneration += 1
  local gen = ControllGeneration
  ControllBugAtivo = true
  setToggleButton(CtrlBtn, true, "CONTROLLBUG: ON", "CONTROLLBUG: OFF")
  setStatus("controllbug ativo em @" .. plr.Name, GREEN_STATE)

  task.spawn(function()
    if not isHugged(plr) then
      pegar(plr)
    end
    if not ControllBugAtivo or gen ~= ControllGeneration or Closing then return end

    ControllConn = RunService.Heartbeat:Connect(function()
      if not ControllBugAtivo or gen ~= ControllGeneration or Closing then return end
      local target = plr
      if not target or target.Parent ~= Players or not target.Character then
        pararControllBug()
        setStatus("alvo saiu (controllbug off)", YELLOW)
        return
      end
      local myHrp = getHRP(LocalPlayer)
      local tHrp = getHRP(target)
      local tHum = getHumanoid(target)
      if not myHrp or not tHrp then return end
      pcall(function()
        tHrp.AssemblyLinearVelocity = Vector3.zero
        tHrp.AssemblyAngularVelocity = Vector3.zero
        tHrp.CFrame = myHrp.CFrame
        if tHum then tHum.PlatformStand = true end
      end)
    end)
  end)
end

-- BUG PLAYER
function pararBugar()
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
        task.wait(0.2)
        continue
      end

      if not isHugged(plr) then
        local ok = pegar(plr)
        if not ok then
          task.wait(CONFIG.BUG_RETRY_WAIT)
          continue
        end
      end

      setStatus("glitch topo -> " .. tostring(CONFIG.GLITCH_TOP), PURE_WHITE)
      for i = 1, CONFIG.GLITCH_TOP_STEPS do
        if not BugarAtivo or gen ~= BugGeneration or Closing then break end
        if not isHugged(plr) then break end
        local myHrp = getHRP(LocalPlayer)
        if not myHrp then break end
        pcall(function()
          myHrp.AssemblyLinearVelocity = Vector3.new(math.random(-220, 220), 480, math.random(-220, 220))
          myHrp.AssemblyAngularVelocity = Vector3.new(120, 240, 120)
          myHrp.CFrame = CFrame.new(CONFIG.GLITCH_TOP) * CFrame.Angles(0, math.rad(i * 45), 0)
        end)
        task.wait(CONFIG.GLITCH_TOP_WAIT)
      end

      if not BugarAtivo or gen ~= BugGeneration or Closing then break end
      if not isHugged(plr) then
        task.wait(0.2)
        continue
      end

      setStatus("teleport bruto -> " .. tostring(CONFIG.GLITCH_BOTTOM), PURE_WHITE)
      local step = 0
      while BugarAtivo and gen == BugGeneration and not Closing do
        if not isHugged(plr) then break end
        step += 1
        local myHrp = getHRP(LocalPlayer)
        if not myHrp then break end

        local y = math.max(CONFIG.GLITCH_VOID_Y, CONFIG.GLITCH_BOTTOM.Y - (step * CONFIG.GLITCH_STEP_Y))
        pcall(function()
          myHrp.AssemblyLinearVelocity = Vector3.new(-350, -520, 350)
          myHrp.AssemblyAngularVelocity = Vector3.new(-180, 280, -180)
          myHrp.CFrame = CFrame.new(CONFIG.GLITCH_BOTTOM.X, y, CONFIG.GLITCH_BOTTOM.Z) * CFrame.Angles(math.rad(step * 35), 0, 0)
        end)

        if y <= CONFIG.GLITCH_VOID_Y + 12 then
          break
        end
        task.wait(CONFIG.GLITCH_DOWN_WAIT)
      end

      task.wait(0.05)
    end

    if gen == BugGeneration then
      BugarAtivo = false
      setToggleButton(BugBtn, false, "BUG PLAYER: ON", "BUG PLAYER: OFF")
      if not Closing then
        setStatus("bug player parado", SILVER)
      end
    end
  end)
end

-- TROLL BALLS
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

  if not target then return nil end
  if target:IsA("BasePart") then return target end
  return safeCall(function() return target:FindFirstChildWhichIsA("BasePart", true) end, nil)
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
    elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight") then
      local prop = (d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Light")) and "Enabled" or "Enabled"
      table.insert(saved, { obj = d, prop = prop, val = d.Enabled })
      d.Enabled = false
    elseif d:IsA("Highlight") then
      table.insert(saved, { obj = d, prop = "Enabled", val = d.Enabled })
      d.Enabled = false
    end
  end
end

local function restoreVisuals(saved)
  for _, item in ipairs(saved) do
    pcall(function()
      if item.obj and item.obj.Parent then
        item.obj[item.prop] = item.val
      end
    end)
  end
end

local function getLocalFoot()
  local char = LocalPlayer.Character
  if not char then return nil end
  return char:FindFirstChild("LeftFoot")
    or char:FindFirstChild("RightFoot")
    or char:FindFirstChild("Left Leg")
    or char:FindFirstChild("Right Leg")
    or char:FindFirstChild("HumanoidRootPart")
end

local function apertarTrollIndividual(index)
  if TrollBusy[index] then return end
  local part = getTrollPart(index)
  local char = LocalPlayer.Character
  local foot = getLocalFoot()
  if not part or not char or not foot then
    setStatus("Troll " .. index .. " indisponível", RED_STATE)
    refreshTrollColors()
    return
  end

  TrollBusy[index] = true
  local origCF = part.CFrame
  local origTrans = part.Transparency
  local origCollide = part.CanCollide
  local origAnchored = part.Anchored
  local origCast = part.CastShadow
  local origLocalTrans = part.LocalTransparencyModifier
  local savedVis = {}

  task.spawn(function()
    local touched = false
    local touchConn
    touchConn = part.Touched:Connect(function(hit)
      if hit and char and (hit == foot or hit:IsDescendantOf(char)) then
        touched = true
      end
    end)

    pcall(function()
      hideVisuals(part, savedVis)
      part.Anchored = true
      part.CanCollide = false
      part.CastShadow = false
      part.Transparency = 1
      part.LocalTransparencyModifier = 1
      for _ = 1, 3 do
        local f = getLocalFoot()
        if not f then break end
        part.CFrame = f.CFrame * CFrame.new(0, -0.35, 0)
        task.wait(0.02)
      end
    end)

    local t0 = os.clock()
    while not touched and (os.clock() - t0) < CONFIG.TROLL_TOUCH_TIMEOUT do
      local f = getLocalFoot()
      if part and f and (part.Position - f.Position).Magnitude <= 3.2 then
        touched = true
        break
      end
      task.wait(0.02)
    end

    if touchConn then pcall(function() touchConn:Disconnect() end) end

    pcall(function()
      part.CFrame = origCF
      part.Anchored = origAnchored
      part.CanCollide = origCollide
      part.CastShadow = origCast
      part.Transparency = origTrans
      part.LocalTransparencyModifier = origLocalTrans
      restoreVisuals(savedVis)
    end)

    TrollBusy[index] = false
    refreshTrollColors()
    setStatus(string.format("Troll %d: %s", index, touched and "pisou/ativou" or "tentativa concluída"), touched and GREEN_STATE or SILVER)
  end)
end

-- ESP
local function clearEsp()
  for _, c in ipairs(EspConnections) do
    pcall(function() c:Disconnect() end)
  end
  table.clear(EspConnections)

  for _, c in ipairs(EspCharConns) do
    pcall(function() c:Disconnect() end)
  end
  table.clear(EspCharConns)

  pcall(function()
    for _, obj in ipairs(EspFolder:GetChildren()) do
      obj:Destroy()
    end
  end)
end

local function removeEspForPlayer(plr)
  for _, obj in ipairs(EspFolder:GetChildren()) do
    if obj:GetAttribute("UserId") == plr.UserId then
      pcall(function() obj:Destroy() end)
    end
  end
end

local function attachEsp(plr)
  if plr == LocalPlayer then return end

  local function apply(char)
    if not EspAtivo or not char or Closing then return end
    task.spawn(function()
      local hrp = char:FindFirstChild("HumanoidRootPart") or char:WaitForChild("HumanoidRootPart", 5)
      local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
      if not EspAtivo or Closing or not hrp or not hum then return end

      removeEspForPlayer(plr)

      local hl = Instance.new("Highlight")
      hl.Name = "ESP_" .. plr.Name
      hl.Adornee = char
      hl.FillColor = PURE_WHITE
      hl.FillTransparency = 0.85
      hl.OutlineColor = PURE_WHITE
      hl.OutlineTransparency = 0.25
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
      tl.BackgroundTransparency = 0.35
      tl.BackgroundColor3 = BG
      tl.TextColor3 = PURE_WHITE
      tl.Font = Enum.Font.GothamBold
      tl.TextSize = 11
      tl.Text = plr.DisplayName
      tl.Parent = bb
      corner(tl, 6)

      local conn
      conn = RunService.RenderStepped:Connect(function()
        if not EspAtivo or Closing or not plr.Parent or not char.Parent or not char:FindFirstChildOfClass("Humanoid") then
          pcall(function() hl:Destroy() end)
          pcall(function() bb:Destroy() end)
          if conn then pcall(function() conn:Disconnect() end) end
        else
          tl.Text = plr.DisplayName .. " (@" .. plr.Name .. ")"
        end
      end)
      table.insert(EspConnections, conn)
    end)
  end

  if plr.Character then
    apply(plr.Character)
  end
  local c = plr.CharacterAdded:Connect(function(char)
    task.wait(0.2)
    apply(char)
  end)
  table.insert(EspCharConns, c)
end

local function setEsp(state)
  EspAtivo = state
  setToggleButton(EspBtn, state, "ESP: ON", "ESP: OFF")
  clearEsp()
  if state then
    for _, p in ipairs(Players:GetPlayers()) do
      attachEsp(p)
    end
    table.insert(EspCharConns, Players.PlayerAdded:Connect(function(p)
      if EspAtivo then
        task.wait(0.2)
        attachEsp(p)
      end
    end))
    setStatus("ESP ligado", GREEN_STATE)
  else
    setStatus("ESP desligado", SILVER)
  end
end

-- TROLL ESP
local function clearTrollEsp()
  pcall(function()
    for _, obj in ipairs(TrollEspFolder:GetChildren()) do
      obj:Destroy()
    end
  end)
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
      hl.OutlineColor = PURE_WHITE
      hl.FillTransparency = 0.45
      hl.OutlineTransparency = 0.1
      hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
      hl.Parent = TrollEspFolder

      local bg = Instance.new("BillboardGui")
      bg.Name = "TrollBB_" .. i
      bg.Adornee = part
      bg.Size = UDim2.new(0, 120, 0, 28)
      bg.StudsOffset = Vector3.new(0, 2.8, 0)
      bg.AlwaysOnTop = true
      bg.Parent = TrollEspFolder

      local lbl = Instance.new("TextLabel")
      lbl.Size = UDim2.new(1, 0, 1, 0)
      lbl.BackgroundColor3 = BG
      lbl.BackgroundTransparency = 0.2
      lbl.TextColor3 = active and GREEN_STATE or RED_STATE
      lbl.Font = Enum.Font.GothamBold
      lbl.TextSize = 11
      lbl.Text = string.format("TROLL #%d [%s]", i, active and "ON" or "OFF")
      lbl.Parent = bg
      corner(lbl, 6)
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

-- CLICK SELECT TOOL
local function giveClickSelectTool()
  local backpack = LocalPlayer:FindFirstChildOfClass("Backpack") or LocalPlayer:WaitForChild("Backpack", 3)
  if not backpack then
    setStatus("Backpack não encontrada", RED_STATE)
    return
  end

  local old = backpack:FindFirstChild("ClickSelect")
  if old then pcall(function() old:Destroy() end) end
  local char = LocalPlayer.Character
  if char then
    local equipped = char:FindFirstChild("ClickSelect")
    if equipped then pcall(function() equipped:Destroy() end) end
  end

  local tool = Instance.new("Tool")
  tool.Name = "ClickSelect"
  tool.ToolTip = "Clique em um jogador para selecioná-lo no APR-Admin"
  tool.RequiresHandle = false
  tool.CanBeDropped = false
  tool.Parent = backpack

  tool.Activated:Connect(function()
    local mouse = LocalPlayer:GetMouse()
    local target = mouse and mouse.Target
    if not target then return end

    local model = target:FindFirstAncestorOfClass("Model")
    while model do
      local plr = Players:GetPlayerFromCharacter(model)
      if plr and plr ~= LocalPlayer then
        setSelected(plr)
        refreshList()
        setStatus("selecionado via tool: @" .. plr.Name, GREEN_STATE)
        return
      end
      model = model.Parent and model.Parent:FindFirstAncestorOfClass("Model")
    end
  end)

  setStatus("Tool ClickSelect entregue na Backpack", GREEN_STATE)
  notify("ClickSelect adicionado na Backpack")
end

-- AÇÕES
track(HugBtn.MouseButton1Click:Connect(function()
  local target = ensureSelected()
  if not target then
    notify("Selecione um jogador")
    setStatus("selecione um alvo primeiro", RED_STATE)
    return
  end
  task.spawn(function()
    pegar(target)
  end)
end))

track(BugBtn.MouseButton1Click:Connect(function()
  if BugarAtivo then
    pararBugar()
    setStatus("bug player desligado", SILVER)
  else
    comecarBugar()
  end
end))

track(CtrlBtn.MouseButton1Click:Connect(function()
  if ControllBugAtivo then
    setControllBug(false)
  else
    setControllBug(true, ensureSelected())
  end
end))

track(ViewBtn.MouseButton1Click:Connect(function()
  local cam = workspace.CurrentCamera
  if not cam then return end

  if Viewing then
    Viewing = false
    local hum = getHumanoid(LocalPlayer)
    if hum then cam.CameraSubject = hum end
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

track(EspBtn.MouseButton1Click:Connect(function()
  setEsp(not EspAtivo)
end))

track(TrollEspBtn.MouseButton1Click:Connect(function()
  setTrollEsp(not TrollEspAtivo)
end))

track(ToolBtn.MouseButton1Click:Connect(giveClickSelectTool))

for i = 1, 3 do
  track(TrollRows[i].btn.MouseButton1Click:Connect(function()
    apertarTrollIndividual(i)
  end))
end

track(SoltarBtn.MouseButton1Click:Connect(function()
  pararControllBug()
  pararBugar()
  if HugRequest then
    local ok = pcall(function()
      HugRequest:FireServer("throw")
    end)
    if ok then
      setStatus("throw enviado", GREEN_STATE)
    else
      setStatus("falha ao enviar throw", RED_STATE)
    end
  else
    setStatus("HugRequest ausente", RED_STATE)
  end
end))

-- REMOTE STATE
if HugState and HugState.OnClientEvent then
  track(HugState.OnClientEvent:Connect(function(acao)
    if acao == "started" or acao == "ended" then
      updateSelectedLabel()
      task.defer(refreshList)
    end
  end))
end

-- HOTKEY
track(UserInputService.InputBegan:Connect(function(input, gp)
  if gp then return end
  if input.KeyCode == CONFIG.TOGGLE_KEY then
    Gui.Enabled = not Gui.Enabled
    setStatus(Gui.Enabled and "UI visível" or "UI ocultada (RCtrl)", SILVER)
  end
end))

-- LOOP DE REFRESH TROLL
task.spawn(function()
  while not Closing do
    refreshTrollColors()
    if TrollEspAtivo then
      -- atualiza apenas cores/textos sem recriar demais objetos desnecessariamente
      -- recriação simples e segura (3 itens apenas)
      renderTrollEsp()
    end
    updateSelectedLabel()
    task.wait(CONFIG.TROLL_REFRESH)
  end
end)

-- CLOSE
track(CloseBtn.MouseButton1Click:Connect(function()
  if Closing then return end
  Closing = true
  pararBugar()
  pararControllBug()
  setEsp(false)
  setTrollEsp(false)

  pcall(function()
    local cam = workspace.CurrentCamera
    local hum = getHumanoid(LocalPlayer)
    if cam and hum then cam.CameraSubject = hum end
  end)

  disconnectAll()
  pcall(function() Gui:Destroy() end)
end))

-- INIT
refreshList()
refreshTrollColors()
if not HugRequest then
  setStatus("carregado (HugRequest ausente)", YELLOW)
  notify("APR-Admin Pro v5.1 carregado (sem HugRequest)")
else
  setStatus("pronto (remotes OK)", GREEN_STATE)
  notify("APR-Admin Pro v5.1 carregado")
end

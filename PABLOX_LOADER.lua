--====================================================
-- PABLOX KEY SYSTEM V11 — AMOLED
-- KEY ONLINE + CONTROLE V5 · NEVE
-- DELTA / XENO | PC + MOBILE
--====================================================

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

--====================================================
-- BLOQUEIO DO PABLOX HUB
-- Aguarda brevemente, mostra o aviso antes da Key e encerra o loader.
--====================================================
do
    task.wait(1.5)

    local blockedGuiName = "PABLOX_HUB_BLOQUEADO"

    pcall(function()
        local oldGui = PlayerGui:FindFirstChild(blockedGuiName)
        if oldGui then oldGui:Destroy() end

        local gui = Instance.new("ScreenGui")
        gui.Name = blockedGuiName
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 1000000
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        gui.Parent = PlayerGui

        local overlay = Instance.new("Frame")
        overlay.Name = "Overlay"
        overlay.Size = UDim2.fromScale(1, 1)
        overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        overlay.BackgroundTransparency = 0.12
        overlay.BorderSizePixel = 0
        overlay.Parent = gui

        local panel = Instance.new("Frame")
        panel.Name = "Aviso"
        panel.AnchorPoint = Vector2.new(0.5, 0.5)
        panel.Position = UDim2.fromScale(0.5, 0.5)
        panel.Size = UDim2.new(0.9, 0, 0.78, 0)
        panel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        panel.BorderSizePixel = 0
        panel.Parent = overlay

        local sizeLimit = Instance.new("UISizeConstraint")
        sizeLimit.MinSize = Vector2.new(290, 350)
        sizeLimit.MaxSize = Vector2.new(560, 470)
        sizeLimit.Parent = panel

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 16)
        corner.Parent = panel

        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(75, 75, 75)
        stroke.Thickness = 1.2
        stroke.Transparency = 0.08
        stroke.Parent = panel

        local title = Instance.new("TextLabel")
        title.Name = "Titulo"
        title.BackgroundTransparency = 1
        title.Position = UDim2.new(0, 24, 0, 22)
        title.Size = UDim2.new(1, -82, 0, 42)
        title.Font = Enum.Font.GothamBold
        title.Text = "PABLOX HUB — AVISO"
        title.TextColor3 = Color3.fromRGB(255, 255, 255)
        title.TextSize = 22
        title.TextWrapped = true
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.TextYAlignment = Enum.TextYAlignment.Center
        title.Parent = panel

        local close = Instance.new("TextButton")
        close.Name = "Fechar"
        close.AnchorPoint = Vector2.new(1, 0)
        close.Position = UDim2.new(1, -14, 0, 14)
        close.Size = UDim2.fromOffset(42, 42)
        close.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
        close.BorderSizePixel = 0
        close.AutoButtonColor = true
        close.Font = Enum.Font.GothamBold
        close.Text = "X"
        close.TextColor3 = Color3.fromRGB(255, 255, 255)
        close.TextSize = 18
        close.Parent = panel

        local closeCorner = Instance.new("UICorner")
        closeCorner.CornerRadius = UDim.new(0, 10)
        closeCorner.Parent = close

        local body = Instance.new("TextLabel")
        body.Name = "Motivo"
        body.BackgroundTransparency = 1
        body.Position = UDim2.new(0, 24, 0, 82)
        body.Size = UDim2.new(1, -48, 1, -108)
        body.Font = Enum.Font.Gotham
        body.Text = "Devido à implementação de um novo sistema Anti-Cheat no jogo, decidimos interromper o funcionamento do PABLOX HUB por questões de segurança.\n\nA atualização desse sistema pode alterar a forma como scripts e ferramentas externas são identificados, aumentando o risco de detecção e possíveis banimentos das contas dos usuários.\n\nNenhuma função estará disponível enquanto o bloqueio estiver ativo. Essa decisão foi tomada como medida preventiva para evitar que os usuários coloquem suas contas em risco.\n\nAtenciosamente, Equipe PABLOX HUB."
        body.TextColor3 = Color3.fromRGB(255, 255, 255)
        body.TextSize = 16
        body.TextWrapped = true
        body.TextXAlignment = Enum.TextXAlignment.Left
        body.TextYAlignment = Enum.TextYAlignment.Top
        body.Parent = panel

        close.MouseButton1Click:Connect(function()
            if gui and gui.Parent then
                gui:Destroy()
            end
        end)
    end)

    warn("[PABLOX HUB] Acesso bloqueado: novo Anti-Cheat e risco de banimentos.")
end

return

local CONTROL_URL = "https://pabloxhub-online-v5.pruan3733.workers.dev"
local API = CONTROL_URL .. "/api/public/validate"
local HUB_ENDPOINT = CONTROL_URL .. "/api/public/load-hub"

local KEY_FILE = "PABLOX_KEY_V5_" .. tostring(Player.UserId) .. ".txt"

-- Paleta AMOLED: tudo preto, bordas cinza escuro, texto branco.
local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)
local BORDER = Color3.fromRGB(42, 42, 46)
local MUTED = Color3.fromRGB(150, 150, 156)
local OK_COLOR = Color3.fromRGB(34, 224, 122)
local ERR_COLOR = Color3.fromRGB(255, 110, 110)

-- Mensagens que aparecem na tela (nunca erros técnicos).
local MSG = {
    no_http = "Seu executor não suporta a conexão necessária.",
    network = "Sem conexão com o servidor. Tente novamente.",
    server = "Servidor indisponível no momento.",
    bad_response = "Resposta inválida do servidor.",
    empty_key = "Digite sua Key para continuar.",
    checking = "Verificando Key...",
    loading = "Carregando Hub...",
    valid = "Key validada com sucesso!",
    invalid = "Key inválida.",
    expired = "Sua Key expirou.",
    revoked = "Sua Key foi cancelada pelo criador.",
    banned = "Acesso bloqueado.",
    disabled = "O criador desativou o Hub para você.",
    kicked = "Você foi expulso pelo criador do Hub.",
    hub_error = "Hub indisponível agora. Avise o criador.",
    start_error = "Erro ao iniciar o Hub.",
}

-- Evita criar dois monitores ao executar o loader novamente.
if _G.PABLOX_V9_CONTROL then
    _G.PABLOX_V9_CONTROL.running = false
end
local Monitor = {running = false}
_G.PABLOX_V9_CONTROL = Monitor

for _, name in ipairs({"PABLOX_KEY_SYSTEM", "PABLOX_KEY_NOTIFICATION"}) do
    local old = PlayerGui:FindFirstChild(name)
    if old then old:Destroy() end
end
local oldBlur = Lighting:FindFirstChild("PABLOX_KEY_BLUR")
if oldBlur then oldBlur:Destroy() end

--====================================================
-- Arquivo local da Key (isolado por conta)
--====================================================
local function SaveKey(key)
    if type(writefile) ~= "function" then return false end
    return pcall(function() writefile(KEY_FILE, key) end)
end

local function LoadKey()
    if type(readfile) ~= "function" then return nil end
    local ok, result = pcall(function() return readfile(KEY_FILE) end)
    if ok and type(result) == "string" then
        result = result:match("^%s*(.-)%s*$")
        if result ~= "" then return result end
    end
    return nil
end

local function DeleteKey()
    if type(delfile) == "function" then
        pcall(function() delfile(KEY_FILE) end)
    elseif type(writefile) == "function" then
        pcall(function() writefile(KEY_FILE, "") end)
    end
end

--====================================================
-- Rede
--====================================================
local function GetRequest()
    if type(request) == "function" then return request end
    if type(http_request) == "function" then return http_request end
    if syn and type(syn.request) == "function" then return syn.request end
    if http and type(http.request) == "function" then return http.request end
    return nil
end

-- Devolve (dados, mensagemAmigável, statusCode). Detalhes técnicos vão só para o console.
local function HttpJson(url, method, body)
    local requestFn = GetRequest()
    if not requestFn then return nil, MSG.no_http end
    local options = {
        Url = url,
        Method = method or "GET",
        Headers = {["Content-Type"] = "application/json"}
    }
    if body ~= nil then
        options.Body = HttpService:JSONEncode(body)
    end
    local ok, response = pcall(function() return requestFn(options) end)
    if not ok or type(response) ~= "table" then
        warn("[PABLOX] falha de rede:", response)
        return nil, MSG.network
    end
    local statusCode = tonumber(response.StatusCode or response.Status) or 0
    local decoded, data = pcall(function()
        return HttpService:JSONDecode(response.Body or "")
    end)
    if not decoded or type(data) ~= "table" then
        if statusCode >= 500 or statusCode == 0 then
            warn("[PABLOX] HTTP", statusCode, "sem JSON válido")
            return nil, MSG.server, statusCode
        end
        warn("[PABLOX] resposta sem JSON:", statusCode)
        return nil, MSG.bad_response, statusCode
    end
    return data, nil, statusCode
end

-- Converte a resposta do Worker numa mensagem curta para a tela.
local function ControlMessage(data)
    if not data then return MSG.server end
    if data.kicked then return MSG.kicked end
    if data.banned then return MSG.banned end
    if data.disabled then return MSG.disabled end
    if data.invalidKey then return MSG.invalid end
    if data.maintenance then
        return tostring(data.message or "O Hub está atualizando.")
    end
    if type(data.message) == "string" and #data.message < 120 then
        return data.message
    end
    return MSG.server
end

local function ValidateKey(key)
    local data, err, code = HttpJson(API, "POST", {
        key = key, userId = tostring(Player.UserId),
        username = Player.Name, displayName = Player.DisplayName,
        script = "normal"
    })
    if not data then return false, err or MSG.network, "network" end
    if data.maintenance then
        return false, ControlMessage(data), "maintenance"
    end
    if code == 200 and data.ok == true then
        return true, MSG.valid, "valid"
    end
    local resultType = (code == 403) and "invalid" or "network"
    local message = ControlMessage(data)
    local err2 = tostring(data.error or "")
    if err2:find("expir") then message = MSG.expired end
    if err2:find("cancelad") then message = MSG.revoked end
    return false, message, resultType
end

local function CheckControl()
    return HttpJson(CONTROL_URL .. "/api/public/status", "GET")
end

local ActiveKey = nil
local HubUrl = nil
local LoadedVersion = nil

local function SendHeartbeat()
    return HttpJson(CONTROL_URL .. "/api/public/heartbeat", "POST", {
        userId = tostring(Player.UserId),
        username = Player.Name,
        displayName = Player.DisplayName,
        key = ActiveKey,
        version = LoadedVersion,
        script = "normal"
    })
end

-- O Worker devolve o Hub com WORKER_URL/WORKER_KEY já preenchidos.
local function LoadHub(key)
    local requestFn = GetRequest()
    if not requestFn then return false, MSG.no_http end
    local ok, response = pcall(function()
        return requestFn({
            Url = HUB_ENDPOINT,
            Method = "POST",
            Headers = {["Content-Type"] = "application/json"},
            Body = HttpService:JSONEncode({
                key = key,
                userId = tostring(Player.UserId),
                username = Player.Name,
                displayName = Player.DisplayName,
                script = "normal"
            })
        })
    end)
    if not ok or type(response) ~= "table" then
        warn("[PABLOX] falha de rede no load-hub:", response)
        return false, MSG.network
    end
    local statusCode = tonumber(response.StatusCode or response.Status) or 0
    local source = response.Body
    local headers = response.Headers or {}
    LoadedVersion = headers["x-pablox-version"] or headers["X-Pablox-Version"] or LoadedVersion

    if statusCode ~= 200 then
        local parsed, info = pcall(function() return HttpService:JSONDecode(source or "") end)
        local reason = parsed and type(info) == "table" and (info.message or info.error)
        warn("[PABLOX] load-hub HTTP", statusCode, reason)
        if reason and #tostring(reason) < 120 then return false, tostring(reason) end
        return false, MSG.hub_error
    end
    if type(source) ~= "string" or #source < 100 then
        warn("[PABLOX] resposta vazia do load-hub")
        return false, MSG.bad_response
    end
    if source:sub(1, 5) == "PBX1." then
        warn("[PABLOX] Hub chegou criptografado; o loader não consegue decifrar.")
        return false, MSG.hub_error
    end
    local fn, compileError = loadstring(source)
    if type(fn) ~= "function" then
        warn("[PABLOX] erro de compilação do Hub:", compileError)
        return false, MSG.hub_error
    end
    local executed, executionError = pcall(fn)
    if not executed then
        warn("[PABLOX] erro ao iniciar o Hub:", executionError)
        return false, MSG.start_error
    end
    return true
end

--====================================================
-- Monitor de controle (expulsão, pausa, desativação)
--====================================================
local function StopHub(reason)
    Monitor.running = false
    if tostring(reason or ""):find(MSG.kicked, 1, true) then
        pcall(function() Player:Kick(MSG.kicked) end)
        return
    end
    local message = tostring(reason or "O Hub está atualizando.")
    if type(_G.PABLOX_HUB_MAINTENANCE) == "function" then
        pcall(_G.PABLOX_HUB_MAINTENANCE, message)
    elseif type(_G.PABLOX_HUB_CLEANUP) == "function" then
        pcall(_G.PABLOX_HUB_CLEANUP)
    end
end

local function StartControl()
    if Monitor.running then return end
    Monitor.running = true
    task.spawn(function()
        while Monitor.running do
            local data = SendHeartbeat()
            if data then
                if data.kicked or data.maintenance or data.banned or data.disabled or data.ok == false then
                    StopHub(ControlMessage(data))
                    break
                end
                if data.hubUrl and data.hubUrl ~= "" then
                    HubUrl = data.hubUrl
                end
            end
            task.wait(5)
        end
    end)
end

--====================================================
-- Interface
--====================================================
local function Corner(parent, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius)
    corner.Parent = parent
    return corner
end

local function Stroke(parent, color, thickness, transparency)
    local s = Instance.new("UIStroke")
    s.Color = color or BORDER
    s.Thickness = thickness or 1
    s.Transparency = transparency or 0
    s.Parent = parent
    return s
end

local function CreateGui(name)
    local gui = Instance.new("ScreenGui")
    gui.Name = name
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999
    gui.Parent = PlayerGui
    return gui
end

-- Tamanho do painel: um pouco maior no PC, um pouco maior no celular.
local function PanelSize()
    local camera = workspace.CurrentCamera
    local vp = camera and camera.ViewportSize or Vector2.new(1280, 720)
    if UIS.TouchEnabled and vp.X < 900 then
        return UDim2.fromOffset(340, 262)
    end
    return UDim2.fromOffset(380, 272)
end

-- Desfoque do jogo atrás do painel (o GUI não desfoca o que está atrás dele, então o efeito vai na câmera).
local BlurRef = {effect = nil}

local function EnsureBlur()
    if BlurRef.effect and BlurRef.effect.Parent then return end
    local blur = Instance.new("BlurEffect")
    blur.Name = "PABLOX_KEY_BLUR"
    blur.Size = 0
    blur.Parent = Lighting
    BlurRef.effect = blur
    TweenService:Create(blur, TweenInfo.new(0.35, Enum.EasingStyle.Quad), {Size = 18}):Play()
end

local function RemoveBlur()
    local blur = BlurRef.effect
    BlurRef.effect = nil
    if blur and blur.Parent then blur:Destroy() end
end

-- Neve em três camadas de profundidade: pontos pequenos e lentos ao fundo,
-- maiores e mais rápidos na frente, com balanço suave.
local SNOW_LAYERS = {
    {count = 70, minS = 2, maxS = 3, speedMin = 0.03, speedMax = 0.05, alpha = 0.55, sway = 0.010},
    {count = 40, minS = 3, maxS = 4, speedMin = 0.05, speedMax = 0.08, alpha = 0.35, sway = 0.015},
    {count = 16, minS = 5, maxS = 7, speedMin = 0.09, speedMax = 0.12, alpha = 0.18, sway = 0.022},
}

local function StartSnow(parent)
    local container = Instance.new("Frame")
    container.Name = "Snow"
    container.Size = UDim2.fromScale(1, 1)
    container.BackgroundTransparency = 1
    container.ClipsDescendants = true
    container.Parent = parent

    local flakes = {}
    for _, layer in ipairs(SNOW_LAYERS) do
        for _ = 1, layer.count do
            local size = math.random(layer.minS, layer.maxS)
            local dot = Instance.new("Frame")
            dot.Size = UDim2.fromOffset(size, size)
            dot.AnchorPoint = Vector2.new(0.5, 0.5)
            dot.BackgroundColor3 = WHITE
            dot.BackgroundTransparency = 1 - (math.random() * layer.alpha + layer.alpha * 0.5)
            dot.BorderSizePixel = 0
            dot.Parent = container
            Corner(dot, 999)
            table.insert(flakes, {
                frame = dot,
                baseX = math.random(),
                y = math.random(),
                speed = math.random() * (layer.speedMax - layer.speedMin) + layer.speedMin,
                sway = layer.sway,
                swaySpeed = math.random() * 0.8 + 0.8,
                phase = math.random() * math.pi * 2,
            })
        end
    end

    local conn
    conn = RunService.RenderStepped:Connect(function(dt)
        -- Para de animar quando a interface é destruída.
        if not container:IsDescendantOf(PlayerGui) then
            conn:Disconnect()
            return
        end
        for _, f in ipairs(flakes) do
            f.y = f.y + f.speed * dt
            f.phase = f.phase + f.swaySpeed * dt
            if f.y > 1.03 then
                f.y = -0.03
                f.baseX = math.random()
            end
            local x = f.baseX + math.sin(f.phase) * f.sway
            f.frame.Position = UDim2.fromScale(x, f.y)
        end
    end)
    return container
end

local Gui = CreateGui("PABLOX_KEY_SYSTEM")

-- Fundo: escurecido (meio preto) com neve. O desfoque vem da câmera.
local Backdrop = Instance.new("Frame")
Backdrop.Name = "Backdrop"
Backdrop.Size = UDim2.fromScale(1, 1)
Backdrop.BackgroundColor3 = BLACK
Backdrop.BackgroundTransparency = 0.45
Backdrop.BorderSizePixel = 0
Backdrop.Visible = false
Backdrop.Parent = Gui

StartSnow(Backdrop)

-- Painel principal: preto AMOLED, borda cinza escuro, sem brilho azul.
local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = PanelSize()
Main.AnchorPoint = Vector2.new(0.5, 0.5)
Main.Position = UDim2.fromScale(0.5, 0.5)
Main.BackgroundColor3 = BLACK
Main.BorderSizePixel = 0
Main.Active = true
Main.ZIndex = 5
Main.Parent = Gui
Corner(Main, 28)
Stroke(Main, BORDER, 1)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -90, 0, 26)
Title.Position = UDim2.fromOffset(22, 18)
Title.BackgroundTransparency = 1
Title.Text = "PABLOX KEY"
Title.TextColor3 = WHITE
Title.Font = Enum.Font.GothamMedium
Title.TextSize = 18
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Active = true
Title.ZIndex = 6
Title.Parent = Main

local Subtitle = Instance.new("TextLabel")
Subtitle.Size = UDim2.new(1, -90, 0, 16)
Subtitle.Position = UDim2.fromOffset(22, 44)
Subtitle.BackgroundTransparency = 1
Subtitle.Text = "Acesso ao Hub · Verificação online"
Subtitle.TextColor3 = MUTED
Subtitle.Font = Enum.Font.Gotham
Subtitle.TextSize = 11
Subtitle.TextXAlignment = Enum.TextXAlignment.Left
Subtitle.ZIndex = 6
Subtitle.Parent = Main

local Close = Instance.new("TextButton")
Close.Size = UDim2.fromOffset(34, 34)
Close.Position = UDim2.new(1, -48, 0, 16)
Close.BackgroundColor3 = BLACK
Close.BorderSizePixel = 0
Close.Text = "–"
Close.TextColor3 = WHITE
Close.Font = Enum.Font.GothamMedium
Close.TextSize = 18
Close.AutoButtonColor = false
Close.ZIndex = 6
Close.Parent = Main
Corner(Close, 999)
Stroke(Close, BORDER, 1)

local Input = Instance.new("TextBox")
Input.Size = UDim2.new(1, -44, 0, 48)
Input.Position = UDim2.fromOffset(22, 84)
Input.BackgroundColor3 = BLACK
Input.BorderSizePixel = 0
Input.PlaceholderText = "Cole sua Key aqui"
Input.PlaceholderColor3 = MUTED
Input.Text = ""
Input.TextColor3 = WHITE
Input.Font = Enum.Font.Gotham
Input.TextSize = 14
Input.ClearTextOnFocus = false
Input.ZIndex = 6
Input.Parent = Main
Corner(Input, 999)
Stroke(Input, BORDER, 1)
local inputPad = Instance.new("UIPadding")
inputPad.PaddingLeft = UDim.new(0, 18)
inputPad.PaddingRight = UDim.new(0, 18)
inputPad.Parent = Input

-- Botão: pequeno, preto, borda cinza, texto branco.
local Verify = Instance.new("TextButton")
Verify.Size = UDim2.new(1, -44, 0, 44)
Verify.Position = UDim2.fromOffset(22, 144)
Verify.BackgroundColor3 = BLACK
Verify.BorderSizePixel = 0
Verify.Text = "Verificar Key"
Verify.TextColor3 = WHITE
Verify.Font = Enum.Font.Gotham
Verify.TextSize = 14
Verify.AutoButtonColor = false
Verify.ZIndex = 6
Verify.Parent = Main
Corner(Verify, 999)
Stroke(Verify, BORDER, 1)

local Status = Instance.new("TextLabel")
Status.Size = UDim2.new(1, -44, 0, 40)
Status.Position = UDim2.fromOffset(22, 204)
Status.BackgroundTransparency = 1
Status.Text = "Digite sua Key para continuar."
Status.TextColor3 = MUTED
Status.Font = Enum.Font.Gotham
Status.TextSize = 12
Status.TextWrapped = true
Status.ZIndex = 6
Status.Parent = Main

local function SetStatus(text, kind)
    local colors = {
        info = MUTED,
        ok = OK_COLOR,
        error = ERR_COLOR,
        busy = WHITE,
    }
    Status.Text = text
    Status.TextColor3 = colors[kind or "info"] or colors.info
end

-- Botão flutuante (quando o painel é minimizado)
local Open = Instance.new("ImageButton")
Open.Size = UDim2.fromOffset(48, 48)
Open.AnchorPoint = Vector2.new(0.5, 0.5)
Open.Position = UDim2.new(0, 35, 0.5, 0)
Open.BackgroundColor3 = BLACK
Open.BorderSizePixel = 0
Open.Image = "rbxassetid://129346114110422"
Open.ScaleType = Enum.ScaleType.Crop
Open.Visible = false
Open.Active = true
Open.ZIndex = 8
Open.Parent = Gui
Corner(Open, 999)
Stroke(Open, BORDER, 1)

local function MakeDraggable(object, handle)
    local dragging = false
    local dragStart, startPos, dragInput

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPos = object.Position
            dragInput = input
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)

    handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseMovement then
            dragInput = input
        end
    end)

    UIS.InputChanged:Connect(function(input)
        if dragging and input == dragInput then
            local delta = input.Position - dragStart
            object.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)
end

MakeDraggable(Main, Title)

local openMoved = false
local openStart

Open.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
        openMoved = false
        openStart = input.Position
    end
end)

MakeDraggable(Open, Open)

Open.InputChanged:Connect(function(input)
    if openStart and (
        input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseMovement
    ) then
        if (input.Position - openStart).Magnitude > 10 then
            openMoved = true
        end
    end
end)

local function ShowPanel()
    Open.Visible = false
    Backdrop.Visible = true
    Main.Visible = true
    EnsureBlur()
end

local function HidePanel()
    Main.Visible = false
    Backdrop.Visible = false
    RemoveBlur()
    Open.Visible = true
end

Close.MouseButton1Click:Connect(HidePanel)

Open.MouseButton1Click:Connect(function()
    if openMoved then
        openMoved = false
        return
    end
    ShowPanel()
end)

--====================================================
-- Fluxo de login
--====================================================
local Busy = false

local function Finish()
    RemoveBlur()
    StartControl()
    Gui:Destroy()
    Busy = false
end

local function Login(key, automatic)
    if Busy then return end
    Busy = true

    if automatic then
        -- Verificação automática: a tela só aparece se a Key falhar
        Backdrop.Visible = false
        Main.Visible = false
        Open.Visible = false
    else
        Verify.Text = "Verificando..."
        SetStatus(MSG.checking, "busy")
    end

    local valid, message, resultType = ValidateKey(key)

    if valid then
        ActiveKey = key
        local control = CheckControl()
        if not control then
            ShowPanel()
            SetStatus(MSG.network, "error")
        elseif control.maintenance then
            ShowPanel()
            SetStatus(ControlMessage(control), "error")
        else
            local heartbeat = SendHeartbeat()
            if not heartbeat or heartbeat.ok ~= true then
                ShowPanel()
                SetStatus(ControlMessage(heartbeat), "error")
            else
                SaveKey(key)
                SetStatus(MSG.loading, "busy")
                local loaded, loadError = LoadHub(key)
                if loaded then
                    Finish()
                    return
                end
                ShowPanel()
                SetStatus(loadError or MSG.hub_error, "error")
            end
        end
    else
        if resultType == "invalid" then DeleteKey() end
        ShowPanel()
        Input.Text = key
        SetStatus(message or MSG.invalid, "error")
    end

    Verify.Text = "Verificar Key"
    Busy = false
end

Verify.MouseButton1Click:Connect(function()
    local key = Input.Text:match("^%s*(.-)%s*$")
    if key == "" then
        SetStatus(MSG.empty_key, "error")
        return
    end
    task.spawn(function() Login(key, false) end)
end)

task.spawn(function()
    local savedKey = LoadKey()
    if savedKey then
        Login(savedKey, true)
    else
        ShowPanel()
    end
end)

-- PABLOX HUB - Loader 4.0 (F.R.I.D.A.Y.)
-- Entra com a Key salva, com uma Key digitada, ou pedindo acesso (fica esperando o criador liberar).

-- Troque pelo endereço do seu Worker (o mesmo usado para abrir o painel, sem /admin).
local WORKER_URL = "https://pabloxhub-online-v5.pruan3733.workers.dev/"
local SCRIPT_KIND = "normal" -- "normal" (PABLOX_HUB.lua), "lite" ou "love"
local LOADER_VERSION = "4.0"

local AUTO_TENTATIVAS = 3     -- tentativas automáticas quando a internet falha
local AUTO_ESPERA = 2         -- segundos entre tentativas
local PENDENTE_INTERVALO = 5  -- segundos entre consultas enquanto espera liberação
local PENDENTE_LIMITE = 900   -- 15 minutos esperando antes de desistir

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

if not game:IsLoaded() then
    game.Loaded:Wait()
end

local player = Players.LocalPlayer
while not player do
    task.wait(0.1)
    player = Players.LocalPlayer
end
local playerGui = player:WaitForChild("PlayerGui")
local httpRequest = request or http_request or (syn and syn.request)

-- ================= Arquivos do executor =================
-- Não depende de isfile: vários executores de celular não têm essa função.
local function readText(path)
    if typeof(readfile) ~= "function" then return "" end
    local ok, text = pcall(readfile, path)
    if not ok or type(text) ~= "string" then return "" end
    return text:match("^%s*(.-)%s*$") or ""
end

local function writeText(path, text)
    if typeof(writefile) ~= "function" then return false end
    pcall(writefile, path, text)
    return readText(path) == text -- confere se gravou de verdade
end

-- Memória da sessão (vale enquanto o jogo estiver aberto, mesmo sem arquivos).
local memory = {}
if typeof(getgenv) == "function" then
    local env = getgenv()
    env.PABLOX_MEMORY = env.PABLOX_MEMORY or {}
    memory = env.PABLOX_MEMORY
end

-- ================= Aparelho e IP =================
local DEVICE_FILE = "PABLOX_DEVICE.txt"
local function getDeviceId()
    local saved = readText(DEVICE_FILE)
    if #saved >= 8 then return saved end
    if memory.device then return memory.device end
    local newId = HttpService:GenerateGUID(false)
    memory.device = newId
    if writeText(DEVICE_FILE, newId) then return newId end
    return "" -- sem como salvar: não usa trava de aparelho
end
local DEVICE_ID = getDeviceId()

local function detectPlatform()
    local ok, plat = pcall(function() return UserInputService:GetPlatform() end)
    if ok and plat then
        if plat == Enum.Platform.IOS or plat == Enum.Platform.Android then return "Celular" end
        if plat == Enum.Platform.Windows or plat == Enum.Platform.OSX then return "PC" end
    end
    return (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) and "Celular" or "PC"
end
local PLATFORM = detectPlatform()

-- IP comum (IPv4): o servidor muitas vezes só enxerga o IPv6, então consultamos e enviamos junto.
local IP4, ip4Done = "", false
task.spawn(function()
    local ok, res = pcall(function()
        return game:HttpGet("https://api.ipify.org")
    end)
    if ok and type(res) == "string" then
        IP4 = res:match("^%s*(%d+%.%d+%.%d+%.%d+)%s*$") or ""
    end
    ip4Done = true
end)
local function getIp4()
    local start = os.clock()
    while not ip4Done and os.clock() - start < 2 do
        task.wait(0.1)
    end
    return IP4
end

-- ================= Key salva (um arquivo por conta Roblox) =================
local KEY_FILE = "PABLOX_KEY_" .. tostring(player.UserId) .. ".txt"
local KEY_SLOT = "key_" .. tostring(player.UserId)

local function loadKey()
    local key = memory[KEY_SLOT]
    if type(key) == "string" and key ~= "" then return key end
    return readText(KEY_FILE)
end

-- Retorna true se a Key ficou gravada no aparelho.
local function saveKey(key)
    memory[KEY_SLOT] = key
    return writeText(KEY_FILE, key)
end

-- ================= Worker =================
-- Os executores devolvem os cabeçalhos com maiúsculas diferentes: procura sem diferenciar.
local function header(headers, name)
    if type(headers) ~= "table" then return nil end
    for k, v in pairs(headers) do
        if type(k) == "string" and k:lower() == name then return v end
    end
    return nil
end

-- Retorna: "ok", fonte, Key emitida | "pending", mensagem, nil, Key invalida |
--          "nosession" | "denied", mensagem | "offline", mensagem | "error", mensagem, nil, Key rejeitada
local function loadHub(key, auto)
    if not httpRequest then
        return "error", "Seu executor não suporta requisições HTTP (request)."
    end
    local base = (WORKER_URL:gsub("/+$", ""):gsub("/admin$", ""))
    local payload = {
        key = key or "",
        userId = tostring(player.UserId),
        username = player.Name,
        displayName = player.DisplayName,
        script = SCRIPT_KIND,
        version = LOADER_VERSION,
        device = DEVICE_ID,
        platform = PLATFORM,
        ip4 = getIp4(),
    }
    if auto then payload.auto = true end
    local ok, res = pcall(httpRequest, {
        Url = base .. "/api/public/load-hub",
        Method = "POST",
        Headers = { ["Content-Type"] = "application/json" },
        Body = HttpService:JSONEncode(payload),
    })
    if not ok or type(res) ~= "table" or res.StatusCode == 0 then
        return "offline", "Sem conexão. Confira a internet."
    end

    local body = res.Body or ""
    local code = res.StatusCode
    local decodedOk, data = pcall(HttpService.JSONDecode, HttpService, body)
    local isTable = decodedOk and type(data) == "table"

    if code == 200 then
        if isTable and data.noSession then return "nosession" end
        if body:sub(1, 5) == "PBX1." then
            return "error", "O arquivo no R2 está criptografado. Publique o .lua pelo painel."
        end
        return "ok", body, header(res.Headers, "x-pablox-issued-key")
    end

    if code == 202 then
        local aviso = isTable and data.message or ""
        local erro = isTable and data.error or "Aguardando o criador liberar seu acesso."
        return "pending", (aviso ~= "" and aviso) or erro, nil, isTable and data.keyInvalid == true
    end

    local message = (isTable and (data.error or data.message)) or ("Erro HTTP " .. tostring(code))
    if isTable and data.denied then
        return "denied", tostring(message)
    end
    local rejected = code == 401 or (isTable and data.keyInvalid == true)
    return "error", tostring(message), nil, rejected
end

-- ================= Interface =================
for _, name in ipairs({ "PABLOX_AVISO_ENCERRAMENTO", "PABLOX_LOADER" }) do
    local old = playerGui:FindFirstChild(name)
    if old then old:Destroy() end
end

local gui = Instance.new("ScreenGui")
gui.Name = "PABLOX_LOADER"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 1000
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local oldBlur = Lighting:FindFirstChild("PABLOX_BLUR")
if oldBlur then oldBlur:Destroy() end
local blur = Instance.new("BlurEffect")
blur.Name = "PABLOX_BLUR"
blur.Size = 22
blur.Parent = Lighting

local function create(class, props, parent)
    local obj = Instance.new(class)
    for key, value in pairs(props) do obj[key] = value end
    obj.Parent = parent
    return obj
end
local function round(obj, radius)
    create("UICorner", { CornerRadius = radius and UDim.new(0, radius) or UDim.new(1, 0) }, obj)
end
local function stroke(obj, color, transparency)
    return create("UIStroke", { Color = color, Transparency = transparency, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, obj)
end

local WHITE = Color3.fromRGB(245, 246, 248)
local BLACK = Color3.fromRGB(0, 0, 0)
local MUTED = Color3.fromRGB(138, 141, 150)
local FIELD = Color3.fromRGB(13, 14, 17)
local GREEN = Color3.fromRGB(74, 222, 128)
local YELLOW = Color3.fromRGB(250, 204, 92)
local RED = Color3.fromRGB(248, 96, 96)

create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BackgroundTransparency = 0.25, BorderSizePixel = 0, Active = true }, gui)

-- Painel deitado: orb à esquerda, formulário à direita (cabe no celular na horizontal).
local WIDTH, HEIGHT = 500, 260
local panel = create("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(WIDTH, HEIGHT),
    BackgroundColor3 = BLACK,
    BorderSizePixel = 0,
}, gui)
round(panel, 22)
local edge = stroke(panel, WHITE, 0.75)
create("UIGradient", {
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 0.85), NumberSequenceKeypoint.new(1, 0.35),
    }),
    Rotation = 35,
}, edge)

local scale = create("UIScale", { Scale = 1 }, panel)
local function fit()
    local size = gui.AbsoluteSize
    if size.X > 0 and size.Y > 0 then
        scale.Scale = math.min(1, (size.X - 24) / WIDTH, (size.Y - 24) / HEIGHT)
    end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()

-- ================= Orb =================
local ORB_CX, ORB_CY, ORB_R = 98, 114, 46
local orbColor = WHITE
local busy = false

local function dot(size, z, transparency)
    local d = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(size, size),
        BackgroundColor3 = WHITE,
        BackgroundTransparency = transparency or 0,
        BorderSizePixel = 0,
        ZIndex = z,
    }, panel)
    round(d)
    return d
end

local function disc(radius, z, color, transparency)
    local d = dot(radius * 2, z, transparency)
    d.BackgroundColor3 = color
    d.Position = UDim2.fromOffset(ORB_CX, ORB_CY)
    return d
end

-- brilho em volta, corpo escuro e núcleo claro
local glows = {
    disc(ORB_R + 30, 2, WHITE, 0.975),
    disc(ORB_R + 18, 2, WHITE, 0.96),
    disc(ORB_R + 8, 2, WHITE, 0.94),
}
local body = disc(ORB_R, 3, Color3.fromRGB(22, 23, 28), 0)
local rim = stroke(body, WHITE, 0.6)
local cores = {
    disc(33, 4, WHITE, 0.93),
    disc(24, 4, WHITE, 0.88),
    disc(16, 4, WHITE, 0.76),
    disc(9, 4, WHITE, 0.4),
    disc(4, 4, WHITE, 0),
}

-- pontos na superfície da esfera (giram em 3D)
local surface = {}
for i = 1, 54 do
    local y = 1 - (i - 0.5) / 54 * 2
    local r = math.sqrt(1 - y * y)
    local a = i * 2.39996
    surface[i] = { x = math.cos(a) * r, y = y, z = math.sin(a) * r, dot = dot(2, 5) }
end

-- anéis em órbita, cada um com uma "cabeça" brilhante
local rings = {}
for index, cfg in ipairs({
    { radius = 66, flat = 0.34, tilt = -22, speed = 0.9 },
    { radius = 60, flat = 0.5, tilt = 38, speed = -0.7 },
    { radius = 74, flat = 0.18, tilt = 4, speed = 0.45 },
}) do
    local list = {}
    for i = 1, 40 do list[i] = dot(2, 5) end
    rings[index] = { cfg = cfg, dots = list }
end

local function paintOrb(color)
    orbColor = color
    rim.Color = color
    for _, d in ipairs(glows) do d.BackgroundColor3 = color end
    for _, d in ipairs(cores) do d.BackgroundColor3 = color end
    for _, p in ipairs(surface) do p.dot.BackgroundColor3 = color end
    for _, ring in ipairs(rings) do
        for _, d in ipairs(ring.dots) do d.BackgroundColor3 = color end
    end
end

local clock, spin, acc = 0, 0, 0
local function drawOrb(dt)
    clock = clock + dt
    spin = spin + dt * (busy and 2.2 or 0.55)
    local pulse = 1 + math.sin(clock * (busy and 7 or 2)) * (busy and 0.09 or 0.035)
    cores[3].Size = UDim2.fromOffset(32 * pulse, 32 * pulse)
    cores[2].Size = UDim2.fromOffset(48 * pulse, 48 * pulse)
    glows[3].Size = UDim2.fromOffset((ORB_R + 8) * 2 * pulse, (ORB_R + 8) * 2 * pulse)

    local cs, sn = math.cos(spin), math.sin(spin)
    for _, p in ipairs(surface) do
        local x, z = p.x * cs - p.z * sn, p.x * sn + p.z * cs
        local depth = (z + 1) / 2
        p.dot.Position = UDim2.fromOffset(ORB_CX + x * (ORB_R - 3), ORB_CY + p.y * (ORB_R - 3))
        p.dot.BackgroundTransparency = 0.92 - depth * 0.7
        local size = 1 + depth * 1.8
        p.dot.Size = UDim2.fromOffset(size, size)
    end

    for _, ring in ipairs(rings) do
        local cfg = ring.cfg
        local tilt = math.rad(cfg.tilt) + math.sin(clock * 0.4) * 0.08
        local ct, st = math.cos(tilt), math.sin(tilt)
        local count = #ring.dots
        for i, d in ipairs(ring.dots) do
            local a = (i / count) * math.pi * 2 + spin * cfg.speed
            local ex, ey = math.cos(a) * cfg.radius, math.sin(a) * cfg.radius * cfg.flat
            local front = math.sin(a) > 0
            local hidden = not front and math.abs(ex) < ORB_R and math.abs(ey) < ORB_R
            d.Visible = not hidden
            d.Position = UDim2.fromOffset(ORB_CX + ex * ct - ey * st, ORB_CY + ex * st + ey * ct)
            local tail = i / count -- o rastro fica mais forte perto da cabeça
            d.BackgroundTransparency = math.min(0.94, 0.9 - tail * tail * 0.75 + (front and 0 or 0.08))
            local size = i == count and 5 or 1 + tail * 1.4
            d.Size = UDim2.fromOffset(size, size)
        end
    end
end

local function label(text, x, y, w, h, size, color, font, align)
    return create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, h),
        Font = font or Enum.Font.Gotham,
        Text = text,
        TextSize = size,
        TextColor3 = color or WHITE,
        TextXAlignment = align or Enum.TextXAlignment.Left,
        ZIndex = 6,
    }, panel)
end

label("F . R . I . D . A . Y", 18, 204, 160, 18, 12, WHITE, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
label("v" .. LOADER_VERSION, 18, 224, 160, 14, 10, MUTED, Enum.Font.Gotham, Enum.TextXAlignment.Center)

create("Frame", { Position = UDim2.fromOffset(196, 24), Size = UDim2.fromOffset(1, HEIGHT - 48), BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, BorderSizePixel = 0, ZIndex = 6 }, panel)

label("PABLOX HUB", 218, 24, 220, 24, 20, WHITE, Enum.Font.GothamBlack)
label("Olá, " .. player.DisplayName, 218, 49, 250, 18, 12, MUTED)

local function button(text, x, y, w, h, filled)
    local b = create("TextButton", {
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, h),
        BackgroundColor3 = filled and WHITE or BLACK,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Font = Enum.Font.GothamBold,
        Text = text,
        TextColor3 = filled and BLACK or WHITE,
        TextSize = 13,
        ZIndex = 6,
    }, panel)
    round(b, 12)
    if not filled then stroke(b, WHITE, 0.8) end
    b.MouseButton1Down:Connect(function() b.BackgroundTransparency = 0.25 end)
    b.MouseButton1Up:Connect(function() b.BackgroundTransparency = 0 end)
    b.MouseLeave:Connect(function() b.BackgroundTransparency = 0 end)
    return b
end

local close = button("X", WIDTH - 44, 16, 28, 28, false)

local keyBox = create("TextBox", {
    Position = UDim2.fromOffset(218, 80),
    Size = UDim2.fromOffset(262, 46),
    BackgroundColor3 = FIELD,
    BorderSizePixel = 0,
    ClearTextOnFocus = false,
    Font = Enum.Font.Code,
    PlaceholderText = "Cole sua Key aqui",
    PlaceholderColor3 = Color3.fromRGB(86, 89, 98),
    Text = "",
    TextColor3 = WHITE,
    TextSize = 16,
    ZIndex = 6,
}, panel)
round(keyBox, 12)
local keyStroke = stroke(keyBox, WHITE, 0.86)
keyBox.Focused:Connect(function() keyStroke.Transparency = 0.4 end)

local checkBtn = button("ENTRAR", 218, 136, 127, 44, true)
local reqBtn = button("PEDIR ACESSO", 353, 136, 127, 44, false)

local statusDot = create("Frame", { Position = UDim2.fromOffset(219, 201), Size = UDim2.fromOffset(7, 7), BackgroundColor3 = MUTED, BorderSizePixel = 0, ZIndex = 6 }, panel)
round(statusDot)
local status = label("", 233, 193, 247, 40, 12, MUTED)
status.TextWrapped = true
status.TextYAlignment = Enum.TextYAlignment.Top
status.Position = UDim2.fromOffset(233, 197)

local savedNote = label("", 218, 233, 262, 14, 10, MUTED)

local pendingToken = 0
local waitingToken = nil
local waitNote = "Aguardando o criador liberar"

local function setStatus(text, color)
    status.Text = text
    status.TextColor3 = color or MUTED
    statusDot.BackgroundColor3 = color or MUTED
    paintOrb((color == GREEN or color == YELLOW or color == RED) and color or WHITE)
end

local function refreshSaved()
    local key = loadKey()
    savedNote.Text = key ~= "" and ("Key salva neste aparelho: ••••" .. key:sub(-4)) or "A Key fica salva neste aparelho."
end

local alive = true
local connection = RunService.RenderStepped:Connect(function(dt)
    acc = acc + dt
    if acc >= 1 / 32 then
        drawOrb(acc)
        acc = 0
    end
end)
local function shutdown()
    if not alive then return end
    alive = false
    connection:Disconnect()
    blur:Destroy()
end
gui.Destroying:Connect(shutdown)
local function closeGui()
    shutdown()
    gui:Destroy()
end
drawOrb(0)

local function animateWait(token)
    task.spawn(function()
        local n = 0
        while gui.Parent and waitingToken == token do
            n = (n % 3) + 1
            setStatus(waitNote .. string.rep(".", n), YELLOW)
            task.wait(0.5)
        end
    end)
end

local function notify(text)
    pcall(function()
        StarterGui:SetCore("SendNotification", { Title = "F.R.I.D.A.Y.", Text = text, Duration = 7 })
    end)
end

local function finish(source, issued, key)
    local keep = (issued and issued ~= "") and issued or key
    -- Salva antes de rodar o Hub: mesmo que o Hub dê erro, a Key fica guardada.
    local saved = keep ~= "" and saveKey(keep)

    local chunk, compileError = loadstring(source, "PABLOX_HUB")
    if not chunk then
        busy = false
        warn("[PABLOX HUB] Erro de compilação: " .. tostring(compileError))
        setStatus("O Hub tem um erro de código. Veja o console.", RED)
        return
    end

    busy = true
    setStatus("Acesso liberado. Abrindo o Hub...", GREEN)
    task.wait(0.8)
    closeGui()
    if keep ~= "" and not saved then
        notify("Seu executor não salvou a Key. Anote: " .. keep)
    end
    task.spawn(function()
        local ran, runError = pcall(chunk)
        if not ran then
            warn("[PABLOX HUB] Erro ao executar: " .. tostring(runError))
        end
    end)
end

-- mode: "manual" (botão/Enter) ou "auto" (ao abrir)
local function attempt(key, mode)
    key = key or ""
    pendingToken = pendingToken + 1
    local token = pendingToken
    local auto = mode == "auto"
    busy = true

    if auto then
        setStatus(key ~= "" and "Entrando com a sua Key salva..." or "Verificando seu acesso...")
    else
        setStatus(key == "" and "Enviando pedido de acesso..." or "Validando a Key...")
    end

    local tentativas = auto and AUTO_TENTATIVAS or 1
    local state, payload, issued, rejected
    for n = 1, tentativas do
        state, payload, issued, rejected = loadHub(key, auto and key == "")
        if state ~= "offline" or n == tentativas then break end
        setStatus("Sem conexão, tentando de novo (" .. n .. "/" .. tentativas .. ")...", YELLOW)
        task.wait(AUTO_ESPERA)
        if not gui.Parent or token ~= pendingToken then return end
    end

    -- Fica esperando enquanto o criador não libera o acesso.
    if state == "pending" then
        local inicio = os.clock()
        waitingToken = token
        waitNote = payload or "Aguardando o criador liberar"
        animateWait(token)
        while state == "pending" and gui.Parent and token == pendingToken do
            if rejected then
                -- A Key não vale mais: apaga a salva e segue na fila sem ela.
                if key ~= "" and key == loadKey() then saveKey("") end
                key = ""
                keyBox.Text = ""
                refreshSaved()
            end
            task.wait(PENDENTE_INTERVALO)
            if not gui.Parent or token ~= pendingToken then return end
            if os.clock() - inicio > PENDENTE_LIMITE then
                state = "timeout"
                break
            end
            state, payload, issued, rejected = loadHub(key)
            if state == "pending" and payload and payload ~= "" then waitNote = payload end
        end
        waitingToken = nil
    end

    if not gui.Parent or token ~= pendingToken then return end

    if state == "ok" then
        finish(payload, issued, key)
        return
    end

    busy = false
    if state == "error" and rejected and key ~= "" and key == loadKey() then saveKey("") end
    if state == "nosession" then
        setStatus("Cole sua Key ou peça acesso.")
    elseif state == "timeout" then
        setStatus("Tempo esgotado. Toque em PEDIR ACESSO de novo.", YELLOW)
    elseif state == "offline" then
        setStatus(payload, YELLOW)
    else
        setStatus(payload or "Erro ao validar a Key.", RED)
    end
    refreshSaved()
end

local function verifyKey()
    local typed = keyBox.Text:match("^%s*(.-)%s*$") or ""
    if typed == "" then
        setStatus("Cole uma Key para entrar.", YELLOW)
        return
    end
    attempt(typed, "manual")
end

checkBtn.Activated:Connect(verifyKey)
reqBtn.Activated:Connect(function() attempt("", "manual") end)
keyBox.FocusLost:Connect(function(enterPressed)
    keyStroke.Transparency = 0.86
    if enterPressed then verifyKey() end
end)
close.Activated:Connect(closeGui)

-- Entrada automática: pela Key salva, ou pela conta/aparelho que o Worker já conhece.
local savedKey = loadKey()
keyBox.Text = savedKey
refreshSaved()
task.spawn(attempt, savedKey, "auto")

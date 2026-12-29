-- PABLOX HUB - Loader (v3)
-- Entra com Key salva, com Key digitada, ou pedindo acesso sem Key (fica processando até o criador liberar).

-- Troque pelo endereço do seu Worker (o mesmo usado para abrir o painel, sem /admin).
local WORKER_URL = "https://pabloxhub-online-v5.pruan3733.workers.dev/"
local SCRIPT_KIND = "normal" -- "normal" (PABLOX_HUB.lua), "lite" ou "love"
local LOADER_VERSION = "3.0"

local AUTO_TENTATIVAS = 3     -- tentativas automáticas quando a internet falha
local AUTO_ESPERA = 2         -- segundos entre tentativas
local PENDENTE_INTERVALO = 5  -- segundos entre consultas enquanto espera liberação
local PENDENTE_LIMITE = 900   -- 15 minutos esperando antes de desistir

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")

-- Identificação do aparelho: um ID guardado no próprio celular/PC, para a Key ficar presa a ele.
local DEVICE_FILE = "PABLOX_DEVICE.txt"
-- Usa a plataforma real do Roblox (iOS/Android x Windows/macOS); se não der, cai na detecção por toque/teclado.
local function detectPlatform()
    local ok, plat = pcall(function() return UserInputService:GetPlatform() end)
    if ok and plat then
        if plat == Enum.Platform.IOS or plat == Enum.Platform.Android then
            return "Celular"
        end
        if plat == Enum.Platform.Windows or plat == Enum.Platform.OSX then
            return "PC"
        end
    end
    return (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) and "Celular" or "PC"
end
local PLATFORM = detectPlatform()
local function getDeviceId()
    if typeof(readfile) ~= "function" or typeof(writefile) ~= "function" or typeof(isfile) ~= "function" then
        return "" -- sem como salvar: não usa trava de aparelho
    end
    local ok, id = pcall(function()
        if isfile(DEVICE_FILE) then
            local saved = readfile(DEVICE_FILE)
            if type(saved) == "string" and #saved >= 8 then return saved end
        end
        local newId = HttpService:GenerateGUID(false)
        writefile(DEVICE_FILE, newId)
        return newId
    end)
    return (ok and type(id) == "string") and id or ""
end
local DEVICE_ID = getDeviceId()
-- IP comum (IPv4): o servidor muitas vezes só enxerga o IPv6, então consultamos e enviamos junto.
local IP4, ip4Done = "", false
task.spawn(function()
    local ok, res = pcall(function()
        return game:HttpGet("https://api.ipify.org")
    end)
    if ok and type(res) == "string" then
        local found = res:match("^%s*(%d+%.%d+%.%d+%.%d+)%s*$")
        if found then IP4 = found end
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

for _, name in ipairs({ "PABLOX_AVISO_ENCERRAMENTO", "PABLOX_LOADER" }) do
    local old = playerGui:FindFirstChild(name)
    if old then
        old:Destroy()
    end
end

local gui = Instance.new("ScreenGui")
gui.Name = "PABLOX_LOADER"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 1000
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local oldBlur = Lighting:FindFirstChild("PABLOX_BLUR")
if oldBlur then
    oldBlur:Destroy()
end
local blur = Instance.new("BlurEffect")
blur.Name = "PABLOX_BLUR"
blur.Size = 18
blur.Parent = Lighting
gui.Destroying:Connect(function()
    blur:Destroy()
end)

local function create(class, props, parent)
    local obj = Instance.new(class)
    for key, value in pairs(props) do
        obj[key] = value
    end
    obj.Parent = parent
    return obj
end

local function round(obj, radius)
    create("UICorner", { CornerRadius = UDim.new(0, radius) }, obj)
end

local WHITE = Color3.fromRGB(255, 255, 255)
local MUTED = Color3.fromRGB(140, 140, 146)
-- borda de vidro: linha branca bem transparente
local function glass(obj, alpha)
    create("UIStroke", { Color = WHITE, Transparency = alpha or 0.82, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, obj)
end
local GREEN = Color3.fromRGB(52, 199, 89)
local YELLOW = Color3.fromRGB(255, 200, 87)
local RED = Color3.fromRGB(255, 69, 58)
local BLUE = Color3.fromRGB(0, 122, 255)
local TILE = Color3.fromRGB(12, 12, 14)
local CHIP = Color3.fromRGB(20, 20, 23)

-- Escurece o jogo atras da janela.
create("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(0, 0, 0),
    BackgroundTransparency = 0.4,
    BorderSizePixel = 0,
    Active = true,
}, gui)

local panel = create("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(340, 222),
    BackgroundColor3 = Color3.fromRGB(0, 0, 0),
    BorderSizePixel = 0,
}, gui)
round(panel, 16)
glass(panel, 0.8)
local sheen = create("Frame", {
    Size = UDim2.new(1, -2, 0.55, 0),
    Position = UDim2.fromOffset(1, 1),
    BackgroundColor3 = WHITE,
    BackgroundTransparency = 0.94,
    BorderSizePixel = 0,
}, panel)
round(sheen, 16)
create("UIGradient", {
    Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
    Rotation = 90,
}, sheen)

-- Cabeçalho: nome curto, versao e fechar
create("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(16, 10),
    Size = UDim2.fromOffset(160, 26),
    Font = Enum.Font.GothamBold,
    Text = "PABLOX",
    TextColor3 = WHITE,
    TextSize = 16,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local versionChip = create("TextLabel", {
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -54, 0, 14),
    Size = UDim2.fromOffset(46, 20),
    BackgroundColor3 = CHIP,
    BorderSizePixel = 0,
    Font = Enum.Font.Gotham,
    Text = "v" .. LOADER_VERSION,
    TextColor3 = MUTED,
    TextSize = 11,
}, panel)
round(versionChip, 6)

local close = create("TextButton", {
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -10, 0, 9),
    Size = UDim2.fromOffset(28, 28),
    BackgroundColor3 = CHIP,
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Font = Enum.Font.GothamBold,
    Text = "X",
    TextColor3 = MUTED,
    TextSize = 13,
}, panel)
round(close, 8)

local keyBox = create("TextBox", {
    Position = UDim2.fromOffset(14, 56),
    Size = UDim2.new(1, -28, 0, 46),
    BackgroundColor3 = TILE,
    BorderSizePixel = 0,
    ClearTextOnFocus = false,
    Font = Enum.Font.Gotham,
    PlaceholderText = "Cole ou digite sua Key",
    PlaceholderColor3 = Color3.fromRGB(90, 90, 96),
    Text = "",
    TextColor3 = WHITE,
    TextSize = 15,
}, panel)
round(keyBox, 10)
glass(keyBox, 0.86)

-- Dois botões lado a lado: verificar a Key digitada, ou pedir acesso sem Key.
local BTN_Y = 114
local function makeButton(text, position, color)
    local b = create("TextButton", {
        Position = position,
        Size = UDim2.new(0.5, -20, 0, 52),
        BackgroundColor3 = color,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Font = Enum.Font.GothamBold,
        Text = text,
        TextColor3 = WHITE,
        TextSize = 15,
    }, panel)
    round(b, 12)
    glass(b, 0.7)
    return b
end
local checkBtn = makeButton("VERIFICAR KEY", UDim2.new(0, 14, 0, BTN_Y), Color3.fromRGB(38, 38, 42))
local reqBtn = makeButton("PEDIR ACESSO", UDim2.new(0.5, 6, 0, BTN_Y), CHIP)

local function setButtons(visible)
    checkBtn.Visible = visible
    reqBtn.Visible = visible
end

local status = create("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(14, 176),
    Size = UDim2.new(1, -28, 0, 36),
    Font = Enum.Font.Gotham,
    Text = "",
    TextColor3 = MUTED,
    TextSize = 12,
    TextWrapped = true,
}, panel)

-- ================= Key salva (um arquivo por conta Roblox) =================
local KEY_FILE = "PABLOX_KEY_" .. tostring(player.UserId) .. ".txt"
local canSave = typeof(writefile) == "function" and typeof(readfile) == "function" and typeof(isfile) == "function"

local function loadKey()
    if not canSave then
        return ""
    end
    local ok, text = pcall(function()
        return isfile(KEY_FILE) and readfile(KEY_FILE) or ""
    end)
    if not ok or type(text) ~= "string" then
        return ""
    end
    return text:match("^%s*(.-)%s*$") or ""
end

local function saveKey(key)
    if canSave then
        pcall(writefile, KEY_FILE, key)
    end
end

-- ================= Worker =================
-- Retorna: "ok", fonte, Key emitida | "pending", mensagem, nil, Key invalida |
--          "denied", mensagem | "offline", mensagem | "error", mensagem, nil, Key rejeitada
local function loadHub(key)
    if not httpRequest then
        return "error", "Seu executor não suporta requisições HTTP (request)."
    end
    if WORKER_URL:find("SEU-", 1, true) then
        return "error", "Falta colocar o endereço do Worker em WORKER_URL."
    end

    local base = (WORKER_URL:gsub("/+$", ""):gsub("/admin$", ""))
    local ok, res = pcall(httpRequest, {
        Url = base .. "/api/public/load-hub",
        Method = "POST",
        Headers = { ["Content-Type"] = "application/json" },
        Body = HttpService:JSONEncode({
            key = key or "",
            userId = tostring(player.UserId),
            username = player.Name,
            displayName = player.DisplayName,
            script = SCRIPT_KIND,
            version = LOADER_VERSION,
            device = DEVICE_ID,
            platform = PLATFORM,
            ip4 = getIp4(),
        }),
    })
    if not ok or type(res) ~= "table" or res.StatusCode == 0 then
        return "offline", "Sem conexão com o Worker. Confira a internet."
    end

    local body = res.Body or ""
    local code = res.StatusCode
    local decodedOk, data = pcall(HttpService.JSONDecode, HttpService, body)
    local isTable = decodedOk and type(data) == "table"

    if code == 200 then
        if body:sub(1, 5) == "PBX1." then
            return "error", "O arquivo no R2 está criptografado. Publique o .lua pelo painel."
        end
        local headers = res.Headers or {}
        local issued = headers["x-pablox-issued-key"] or headers["X-Pablox-Issued-Key"]
        return "ok", body, issued
    end

    if code == 202 then
        local aviso = isTable and data.message or ""
        local erro = isTable and data.error or "Aguardando o criador liberar seu acesso."
        local message = (aviso ~= "" and aviso) or erro
        return "pending", message, nil, isTable and data.keyInvalid == true
    end

    local message = (isTable and (data.error or data.message)) or ("Erro HTTP " .. tostring(code))
    if isTable and data.denied then
        return "denied", tostring(message)
    end
    local rejected = code == 401 or (isTable and data.keyInvalid == true)
    return "error", tostring(message), nil, rejected
end

-- ================= Interface =================
local pendingToken = 0
local waitingToken = nil
local waitNote = "Aguardando o criador liberar seu acesso"

local function setStatus(text, color)
    status.Text = text
    status.TextColor3 = color or MUTED
end

local function updateButton()
    local typed = keyBox.Text:match("^%s*(.-)%s*$") or ""
    checkBtn.BackgroundTransparency = typed == "" and 0.45 or 0
end
keyBox:GetPropertyChangedSignal("Text"):Connect(updateButton)

-- Mostra "processando" enquanto espera: pontos animados.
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

local function finish(source, issued, key)
    if issued and issued ~= "" then
        saveKey(issued)
    elseif key ~= "" then
        saveKey(key)
    end

    local chunk, compileError = loadstring(source, "PABLOX_HUB")
    if not chunk then
        warn("[PABLOX HUB] Erro de compilação: " .. tostring(compileError))
        setStatus("O Hub tem um erro de código. Veja o console.", RED)
        return
    end

    setStatus("Acesso liberado. Carregando...", GREEN)
    gui:Destroy()
    task.spawn(function()
        local ran, runError = pcall(chunk)
        if not ran then
            warn("[PABLOX HUB] Erro ao executar: " .. tostring(runError))
        end
    end)
end

-- mode: "manual" (botao/Enter) ou "auto" (Key salva ao abrir)
local function attempt(key, mode)
    key = key or ""
    pendingToken = pendingToken + 1
    local token = pendingToken

    if mode == "auto" then
        keyBox.Visible = false
        setButtons(false)
        setStatus("Entrando com a sua Key salva...", MUTED)
    else
        keyBox.Visible = true
        setButtons(true)
        setStatus(key == "" and "Enviando pedido de acesso..." or "Validando Key...", MUTED)
    end

    local tentativas = mode == "auto" and AUTO_TENTATIVAS or 1
    local state, payload, issued, rejected
    for n = 1, tentativas do
        state, payload, issued, rejected = loadHub(key)
        if state ~= "offline" or n == tentativas then
            break
        end
        setStatus("Sem conexão, tentando de novo (" .. n .. "/" .. tentativas .. ")...", YELLOW)
        task.wait(AUTO_ESPERA)
        if not gui.Parent or token ~= pendingToken then
            return
        end
    end

    -- Fica processando enquanto o criador não libera o acesso.
    if state == "pending" then
        keyBox.Visible = true
        setButtons(true)
        local inicio = os.clock()
        waitingToken = token
        waitNote = "Processando. " .. (payload or "Aguardando o criador liberar seu acesso")
        animateWait(token)
        while state == "pending" and gui.Parent and token == pendingToken do
            if rejected then
                -- A Key salva nao vale mais: segue na fila sem ela e apaga o arquivo.
                if key ~= "" and key == loadKey() then
                    saveKey("")
                end
                key = ""
                keyBox.Text = ""
            end

            task.wait(PENDENTE_INTERVALO)
            if not gui.Parent or token ~= pendingToken then
                return
            end
            if os.clock() - inicio > PENDENTE_LIMITE then
                state = "timeout"
                break
            end
            state, payload, issued, rejected = loadHub(key)
            if state == "pending" and payload and payload ~= "" then
                waitNote = "Processando. " .. payload
            end
        end
        waitingToken = nil
    end

    if not gui.Parent or token ~= pendingToken then
        return
    end

    if state == "ok" then
        finish(payload, issued, key)
        return
    end

    -- Erro, recusa ou tempo esgotado: mostra a caixa de novo.
    if state == "error" and rejected and key ~= "" and key == loadKey() then
        saveKey("")
    end
    keyBox.Visible = true
    setButtons(true)
    if state == "denied" then
        setStatus(payload, RED)
    elseif state == "timeout" then
        setStatus("Tempo esgotado. Toque em PEDIR ACESSO para tentar de novo.", YELLOW)
    elseif state == "offline" then
        setStatus(payload, YELLOW)
    else
        setStatus(payload or "Erro ao validar a Key.", RED)
    end
    updateButton()
end

local function verifyKey()
    local typed = keyBox.Text:match("^%s*(.-)%s*$") or ""
    if typed == "" then
        setStatus("Digite uma Key para verificar.", YELLOW)
        return
    end
    attempt(typed, "manual")
end

checkBtn.Activated:Connect(verifyKey)
reqBtn.Activated:Connect(function()
    attempt("", "manual")
end)
keyBox.FocusLost:Connect(function(enterPressed)
    if enterPressed then
        verifyKey()
    end
end)
close.Activated:Connect(function()
    gui:Destroy()
end)

-- Entrada automatica com a Key salva.
local savedKey = loadKey()
if savedKey ~= "" then
    keyBox.Text = savedKey
    task.spawn(attempt, savedKey, "auto")
else
    updateButton()
end

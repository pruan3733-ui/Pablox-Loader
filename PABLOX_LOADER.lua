-- PABLOX HUB - Loader com Key
-- Pede a Key, valida no Worker (/api/public/load-hub) e executa o Hub guardado no R2.

-- Troque pelo endereço do seu Worker (o mesmo usado para abrir o painel, sem /admin).
local WORKER_URL = "https://pabloxhub-online-v5.pruan3733.workers.dev/"
local SCRIPT_KIND = "normal" -- "normal" (PABLOX_HUB.lua), "lite" ou "love"

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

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
blur.Size = 24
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

local white = Color3.fromRGB(255, 255, 255)

-- Escurece o jogo atrás da janela.
create("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(0, 0, 0),
    BackgroundTransparency = 0.35,
    BorderSizePixel = 0,
    Active = true,
}, gui)

local panel = create("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(300, 220),
    BackgroundColor3 = Color3.fromRGB(0, 0, 0),
    BorderSizePixel = 0,
}, gui)
round(panel, 14)
create("UIStroke", { Color = Color3.fromRGB(85, 85, 85), Thickness = 1.5 }, panel)

create("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(20, 10),
    Size = UDim2.new(1, -80, 0, 40),
    Font = Enum.Font.GothamBold,
    Text = "PABLOX HUB",
    TextColor3 = white,
    TextSize = 20,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local close = create("TextButton", {
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -10, 0, 10),
    Size = UDim2.fromOffset(40, 40),
    BackgroundColor3 = Color3.fromRGB(0, 0, 0),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    Text = "X",
    TextColor3 = white,
    TextSize = 18,
}, panel)
round(close, 9)
create("UIStroke", {
    Color = Color3.fromRGB(55, 55, 55),
    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, close)

local keyBox = create("TextBox", {
    Position = UDim2.fromOffset(20, 60),
    Size = UDim2.new(1, -40, 0, 42),
    BackgroundColor3 = Color3.fromRGB(0, 0, 0),
    BorderSizePixel = 0,
    ClearTextOnFocus = false,
    Font = Enum.Font.Gotham,
    PlaceholderText = "Cole sua Key (PBX-...)",
    Text = "",
    TextColor3 = white,
    TextSize = 16,
}, panel)
round(keyBox, 9)
create("UIStroke", {
    Color = Color3.fromRGB(55, 55, 55),
    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, keyBox)

local enter = create("TextButton", {
    Position = UDim2.fromOffset(20, 110),
    Size = UDim2.new(1, -40, 0, 42),
    BackgroundColor3 = Color3.fromRGB(0, 0, 0),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    Text = "ENTRAR",
    TextColor3 = white,
    TextSize = 16,
}, panel)
round(enter, 9)
create("UIStroke", {
    Color = Color3.fromRGB(255, 255, 255),
    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, enter)

local status = create("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(20, 158),
    Size = UDim2.new(1, -40, 0, 52),
    Font = Enum.Font.Gotham,
    Text = "",
    TextColor3 = Color3.fromRGB(200, 200, 200),
    TextSize = 14,
    TextWrapped = true,
}, panel)

local busy = false

-- A Key fica salva no aparelho (um arquivo por conta Roblox).
local KEY_FILE = "PABLOX_KEY_" .. tostring(player.UserId) .. ".txt"
local canSave = typeof(writefile) == "function" and typeof(readfile) == "function" and typeof(isfile) == "function"

local function loadKey()
    if not canSave then
        return ""
    end
    local ok, text = pcall(function()
        return isfile(KEY_FILE) and readfile(KEY_FILE) or ""
    end)
    return ok and text:match("^%s*(.-)%s*$") or ""
end

local function saveKey(key)
    if canSave then
        pcall(writefile, KEY_FILE, key)
    end
end

-- Retorna o código do Hub, ou nil e a mensagem de erro.
local function fetchHub(key)
    if not httpRequest then
        return nil, "Seu executor não suporta requisições HTTP (request)."
    end

    if WORKER_URL:find("SEU-", 1, true) then
        return nil, "Falta colocar o endereço do Worker em WORKER_URL."
    end

    local ok, res = pcall(httpRequest, {
        Url = (WORKER_URL:gsub("/+$", ""):gsub("/admin$", "")) .. "/api/public/load-hub",
        Method = "POST",
        Headers = { ["Content-Type"] = "application/json" },
        Body = HttpService:JSONEncode({
            key = key,
            userId = tostring(player.UserId),
            username = player.Name,
            displayName = player.DisplayName,
            script = SCRIPT_KIND,
        }),
    })
    if not ok or type(res) ~= "table" then
        return nil, "Sem conexão com o Worker."
    end

    local body = res.Body or ""
    if res.StatusCode == 0 then
        return nil, "Não consegui chegar ao Worker. Confira o WORKER_URL e a internet."
    end
    if res.StatusCode ~= 200 then
        local decoded, data = pcall(HttpService.JSONDecode, HttpService, body)
        if decoded and type(data) == "table" then
            local refused = res.StatusCode == 403 and tostring(data.error):find("Key", 1, true) ~= nil
            if refused and key == loadKey() then
                saveKey("")
            end
            return nil, data.error or data.message or ("Erro HTTP " .. tostring(res.StatusCode))
        end
        return nil, "Erro HTTP " .. tostring(res.StatusCode)
    end

    if body:sub(1, 5) == "PBX1." then
        return nil, "O arquivo no R2 está criptografado. Publique o .lua pelo painel."
    end
    return body
end

local function submit()
    if busy then
        return
    end
    local key = keyBox.Text:match("^%s*(.-)%s*$")
    if key == "" then
        status.Text = "Digite sua Key."
        return
    end

    busy = true
    status.Text = "Validando Key..."
    local source, problem = fetchHub(key)

    if not gui.Parent then
        return -- o jogador fechou a janela durante a espera
    end
    if not source then
        status.Text = problem
        keyBox.Visible = true
        enter.Visible = true
        busy = false
        return
    end

    saveKey(key) -- o Worker aceitou a Key

    local chunk, compileError = loadstring(source, "PABLOX_HUB")
    if not chunk then
        warn("[PABLOX HUB] Erro de compilação: " .. tostring(compileError))
        status.Text = "O Hub tem um erro de código. Veja o console."
        keyBox.Visible = true
        enter.Visible = true
        busy = false
        return
    end

    gui:Destroy()
    task.spawn(function()
        local ran, runError = pcall(chunk)
        if not ran then
            warn("[PABLOX HUB] Erro ao executar: " .. tostring(runError))
        end
    end)
end

enter.Activated:Connect(submit)
keyBox.FocusLost:Connect(function(enterPressed)
    if enterPressed then
        submit()
    end
end)
close.Activated:Connect(function()
    gui:Destroy()
end)

-- Entrada automática com a Key salva.
local savedKey = loadKey()
if savedKey ~= "" then
    keyBox.Text = savedKey
    keyBox.Visible = false
    enter.Visible = false
    task.spawn(submit)
end

-- SLIDE_DASH_PC.lua
-- Coloque este arquivo na pasta "autoexec" do executor. Aperte T para executar.

if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local K = Enum.KeyCode

local TECLA = K.T      -- tecla que dispara o macro
local VELOCIDADE = 1.5 -- 1 = igual ao gravado; maior = mais rapido
local COOLDOWN = 0.05

-- Seu macro gravado: {tempo em segundos, tecla, apertou?}
local MACRO = {
    {0.0000, K.Q, true},
    {0.0025, K.Q, false},
    {0.0034, K.Q, true},
    {0.0056, K.S, true},
    {0.0342, K.Q, false},
    {0.0379, K.Q, true},
    {0.0409, K.Q, false},
    {0.0417, K.Q, true},
    {0.0440, K.Q, false},
    {0.0449, K.Q, true},
    {0.0482, K.Q, false},
    {0.0491, K.Q, true},
    {0.0692, K.Q, false},
    {0.0732, K.Q, true},
    {0.0847, K.Q, false},
    {0.0874, K.Q, true},
    {0.0922, K.Q, false},
    {0.0932, K.Q, true},
    {0.0945, K.Q, false},
    {0.0958, K.Q, true},
    {0.0977, K.Q, false},
    {0.0997, K.Q, true},
    {0.1234, K.Q, false},
    {0.1248, K.Q, true},
    {0.1275, K.Q, false},
    {0.1285, K.Q, true},
    {0.1296, K.Q, false},
    {0.1302, K.Q, true},
    {0.1316, K.Q, false},
    {0.1325, K.Q, true},
    {0.1371, K.Q, false},
    {0.1404, K.Q, true},
    {0.1575, K.Q, false},
    {0.1593, K.Q, true},
    {0.1605, K.Q, false},
    {0.1611, K.Q, true},
    {0.1628, K.Q, false},
    {0.1632, K.Q, true},
    {0.1643, K.Q, false},
    {0.2224, K.S, false},
}

local USAR_KEYPRESS = type(keypress) == "function" and type(keyrelease) == "function"
local VK = { [K.Q] = 0x51, [K.S] = 0x53 }

local busy, lastRun = false, 0
local pressed, connections = {}, {}

local function sendKey(down, key)
    if USAR_KEYPRESS then
        if down then keypress(VK[key]) else keyrelease(VK[key]) end
    else
        VirtualInputManager:SendKeyEvent(down, key, false, game)
    end
    pressed[key] = down or nil
end

local function releaseKeys()
    for key in pairs(pressed) do
        pcall(sendKey, false, key)
    end
end

-- se rodar de novo, desliga a copia anterior
local env = getgenv and getgenv() or _G
if env.SlideDashStop then env.SlideDashStop() end

local function run()
    if busy or os.clock() - lastRun < COOLDOWN then return end
    busy, lastRun = true, os.clock()

    task.spawn(function()
        -- guarda o mouse como estava
        local sens = UserInputService.MouseDeltaSensitivity
        local icon = UserInputService.MouseIconEnabled

        local ok, err = pcall(function()
            local elapsed, i = 0, 1
            while i <= #MACRO do
                while i <= #MACRO and MACRO[i][1] <= elapsed * VELOCIDADE do
                    sendKey(MACRO[i][3], MACRO[i][2])
                    i += 1
                end
                if i <= #MACRO then
                    elapsed += math.min(RunService.Heartbeat:Wait(), 1 / 30)
                end
            end
        end)

        releaseKeys()
        busy = false
        task.wait()
        UserInputService.MouseDeltaSensitivity = sens
        UserInputService.MouseIconEnabled = icon
        if not ok then warn("[SlideDash] " .. tostring(err)) end
    end)
end

table.insert(connections, UserInputService.InputBegan:Connect(function(input)
    if input.KeyCode == TECLA and not UserInputService:GetFocusedTextBox() then
        run()
    end
end))

env.SlideDashStop = function()
    releaseKeys()
    for _, c in ipairs(connections) do c:Disconnect() end
end

print("[SlideDash PC] Carregado. Aperte T.")

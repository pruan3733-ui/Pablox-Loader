-- PABLOX HUB / LOVE HUB - AVISO DE ENCERRAMENTO
-- Este arquivo apenas mostra o aviso. Nenhum Hub ou sistema de Key e iniciado.

local Players = game:GetService("Players")

-- Aguarda o cliente e a interface do jogador estarem disponiveis.
if not game:IsLoaded() then
    game.Loaded:Wait()
end

local player = Players.LocalPlayer
while not player do
    task.wait(0.1)
    player = Players.LocalPlayer
end

local playerGui = player:WaitForChild("PlayerGui")
task.wait(1.5)

-- Usa PlayerGui diretamente para garantir que o ScreenGui apareca no jogo.
local guiName = "PABLOX_AVISO_ENCERRAMENTO"
local previous = playerGui:FindFirstChild(guiName)
if previous then
    previous:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = guiName
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 1000
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = true
gui.Parent = playerGui

local overlay = Instance.new("Frame")
overlay.Name = "Fundo"
overlay.Size = UDim2.fromScale(1, 1)
overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
overlay.BackgroundTransparency = 0.22
overlay.BorderSizePixel = 0
overlay.Parent = gui

local panel = Instance.new("Frame")
panel.Name = "Aviso"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.new(0.9, 0, 0.8, 0)
panel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
panel.BorderSizePixel = 0
panel.Parent = overlay

local limit = Instance.new("UISizeConstraint")
limit.MinSize = Vector2.new(260, 300)
limit.MaxSize = Vector2.new(560, 520)
limit.Parent = panel

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 14)
panelCorner.Parent = panel

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(85, 85, 85)
stroke.Thickness = 1.5
stroke.Parent = panel

local title = Instance.new("TextLabel")
title.Name = "Titulo"
title.BackgroundTransparency = 1
title.Position = UDim2.new(0, 20, 0, 17)
title.Size = UDim2.new(1, -82, 0, 54)
title.Font = Enum.Font.GothamBold
title.Text = "PABLOX HUB — AVISO"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextSize = 22
title.TextWrapped = true
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local close = Instance.new("TextButton")
close.Name = "Fechar"
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -13, 0, 13)
close.Size = UDim2.fromOffset(42, 42)
close.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
close.BorderSizePixel = 0
close.AutoButtonColor = true
close.Font = Enum.Font.GothamBold
close.Text = "X"
close.TextColor3 = Color3.fromRGB(255, 255, 255)
close.TextSize = 19
close.Parent = panel

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 9)
closeCorner.Parent = close

local divider = Instance.new("Frame")
divider.Name = "Separador"
divider.Position = UDim2.new(0, 20, 0, 77)
divider.Size = UDim2.new(1, -40, 0, 1)
divider.BackgroundColor3 = Color3.fromRGB(65, 65, 65)
divider.BorderSizePixel = 0
divider.Parent = panel

local bodyScroll = Instance.new("ScrollingFrame")
bodyScroll.Name = "Texto"
bodyScroll.Position = UDim2.new(0, 20, 0, 91)
bodyScroll.Size = UDim2.new(1, -40, 1, -108)
bodyScroll.BackgroundTransparency = 1
bodyScroll.BorderSizePixel = 0
bodyScroll.ScrollBarThickness = 4
bodyScroll.ScrollBarImageColor3 = Color3.fromRGB(170, 170, 170)
bodyScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
bodyScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
bodyScroll.Parent = panel

local message = Instance.new("TextLabel")
message.Name = "Mensagem"
message.BackgroundTransparency = 1
message.Size = UDim2.new(1, -8, 0, 0)
message.AutomaticSize = Enum.AutomaticSize.Y
message.Font = Enum.Font.Gotham
message.Text = [[Devido à implementação de um novo sistema Anti-Cheat no jogo, decidimos interromper o funcionamento do PABLOX HUB por questões de segurança.

A atualização desse sistema pode alterar a forma como scripts e ferramentas externas são identificados, aumentando o risco de detecção e possíveis banimentos das contas dos usuários.

Nenhuma função estará disponível enquanto o bloqueio estiver ativo. Essa decisão foi tomada como medida preventiva para evitar que os usuários coloquem suas contas em risco.

Atenciosamente, Anthropic.]]
message.TextColor3 = Color3.fromRGB(255, 255, 255)
message.TextSize = 17
message.TextWrapped = true
message.TextXAlignment = Enum.TextXAlignment.Left
message.TextYAlignment = Enum.TextYAlignment.Top
message.Parent = bodyScroll

close.Activated:Connect(function()
    gui:Destroy()
end)

print("[PABLOX HUB] Aviso exibido. Nenhum Hub foi carregado.")

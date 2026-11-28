--====================================================
-- Pablox • dono — LOADER COM KEY (versão MOBILE)
-- Valida a Key no mesmo Worker de Keys do PABLOX e baixa o
-- PABLOX_DONO_HUB.lua do Worker novo (R2). Script: "dono".
-- A Key precisa ser "Qualquer Hub".
--====================================================

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

-- Worker das Keys (o mesmo dos loaders do PABLOX).
local CONTROL_URL = "https://pabloxhub-online-v5.pruan3733.workers.dev"
-- Worker novo, que guarda e entrega o hub (TROQUE pela URL do seu Worker "dono").
local DONO_URL = "https://pabloxhub-online-v5.pruan3733.workers.dev"

local API = CONTROL_URL .. "/api/public/validate"
local HUB_ENDPOINT = DONO_URL .. "/api/public/load-hub"
local VERSION_ENDPOINT = DONO_URL .. "/api/public/version"
local SCRIPT_NAME = "dono"

local KEY_FILE = "PABLOX_DONO_KEY_V1_" .. tostring(Player.UserId) .. ".txt"

-- Estado próprio: não mexe no PABLOX nem no LOVE.
local Env = (type(getgenv) == "function" and getgenv()) or _G
if Env.PABLOX_DONO_LOADER_CONTROL then
	Env.PABLOX_DONO_LOADER_CONTROL.running = false
end
local Monitor = {running = false}
Env.PABLOX_DONO_LOADER_CONTROL = Monitor

local function GuiParent()
	if type(gethui) == "function" then
		local ok, h = pcall(gethui)
		if ok and h then return h end
	end
	return PlayerGui
end

for _, name in ipairs({"PABLOX_DONO_KEY_SYSTEM", "PABLOX_DONO_KEY_NOTIFICATION"}) do
	for _, root in ipairs({PlayerGui, GuiParent()}) do
		local old = root:FindFirstChild(name)
		if old then old:Destroy() end
	end
end

--------------------------------------------------------
-- Arquivo da Key (opcional, depende do executor)
--------------------------------------------------------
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

--------------------------------------------------------
-- HTTP
--------------------------------------------------------
local function GetRequest()
	if type(request) == "function" then return request end
	if type(http_request) == "function" then return http_request end
	if syn and type(syn.request) == "function" then return syn.request end
	if http and type(http.request) == "function" then return http.request end
	return nil
end

-- Devolve (tabela JSON, erro, status). Se o servidor respondeu um JSON, ele vem sempre,
-- para o motivo real (manutenção, Key, etc.) aparecer em vez de um erro genérico.
local function HttpJson(url, method, body)
	local requestFn = GetRequest()
	if not requestFn then return nil, "HTTP INDISPONÍVEL NESTE EXECUTOR" end
	local options = {
		Url = url,
		Method = method or "GET",
		Headers = {["Content-Type"] = "application/json"},
	}
	if body ~= nil then
		options.Body = HttpService:JSONEncode(body)
	end
	local ok, response = pcall(function() return requestFn(options) end)
	if not ok or type(response) ~= "table" then
		return nil, "ERRO DE CONEXÃO"
	end
	local statusCode = tonumber(response.StatusCode or response.Status)
	local decoded, data = pcall(function()
		return HttpService:JSONDecode(response.Body or "")
	end)
	if decoded and type(data) == "table" then
		return data, nil, statusCode
	end
	if not statusCode or statusCode >= 500 then
		return nil, "SERVIDOR INDISPONÍVEL" .. (statusCode and (" (HTTP " .. statusCode .. ")") or ""), statusCode
	end
	return nil, "RESPOSTA INVÁLIDA (HTTP " .. tostring(statusCode) .. ")", statusCode
end

local function Identity()
	return {
		userId = tostring(Player.UserId),
		username = Player.Name,
		displayName = Player.DisplayName,
		script = SCRIPT_NAME,
	}
end

local function ValidateKey(key)
	local body = Identity()
	body.key = key
	local data, err, code = HttpJson(API, "POST", body)
	if not data then return false, err, "network" end
	if data.maintenance then
		return false, tostring(data.message or "O Hub está atualizando"), "maintenance"
	end
	if code == 200 and data.ok == true then
		return true, "KEY VÁLIDA", "valid"
	end
	return false, tostring(data.error or data.message or "KEY INVÁLIDA"),
		((code == 403 or code == 401) and "invalid" or "network")
end

local function CheckControl()
	return HttpJson(CONTROL_URL .. "/api/public/status", "GET")
end

local function SendHeartbeat(key)
	local body = Identity()
	body.key = key
	return HttpJson(CONTROL_URL .. "/api/public/heartbeat", "POST", body)
end

local function ControlMessage(data)
	if data.banned then return "ACESSO BLOQUEADO" end
	if data.disabled then return "HUB DESATIVADO PELO ADMINISTRADOR" end
	if data.invalidKey then return "KEY CANCELADA OU EXPIRADA" end
	if data.maintenance then
		return tostring(data.message or "O Hub está atualizando")
	end
	return tostring(data.message or data.error or "SERVIDOR INDISPONÍVEL")
end

-- Pergunta ao Worker novo se o hub já foi publicado (rota pública, só metadados).
local function CheckPublished()
	local data = HttpJson(VERSION_ENDPOINT, "GET")
	if type(data) == "table" and data.ok == true then
		return data.published == true, tostring(data.version or "")
	end
	return nil, "" -- rota indisponível: deixa o load-hub responder
end

-- Baixa o PABLOX_DONO_HUB.lua (entrega privada, exige Key válida) e executa.
local function LoadHub(key)
	local requestFn = GetRequest()
	if not requestFn then return false, "HTTP INDISPONÍVEL NESTE EXECUTOR" end
	local body = Identity()
	body.key = key
	local ok, response = pcall(function()
		return requestFn({
			Url = HUB_ENDPOINT,
			Method = "POST",
			Headers = {["Content-Type"] = "application/json"},
			Body = HttpService:JSONEncode(body),
		})
	end)
	if not ok or type(response) ~= "table" then
		return false, "ERRO DE CONEXÃO COM O WORKER"
	end
	local statusCode = tonumber(response.StatusCode or response.Status) or 0
	local source = response.Body
	if statusCode ~= 200 then
		local parsed, info = pcall(function() return HttpService:JSONDecode(source or "") end)
		local reason = parsed and type(info) == "table" and (info.message or info.error)
		return false, tostring(reason or ("ERRO HTTP " .. statusCode))
	end
	if type(source) ~= "string" or #source < 100 then
		return false, "HUB VAZIO OU RESPOSTA INVÁLIDA"
	end
	if type(loadstring) ~= "function" then
		return false, "LOADSTRING INDISPONÍVEL NESTE EXECUTOR"
	end
	local fn, compileError = loadstring(source)
	if type(fn) ~= "function" then
		return false, tostring(compileError or "ERRO AO COMPILAR O HUB")
	end
	local executed, executionError = pcall(fn)
	if not executed then
		warn("[PABLOX DONO LOADER]", executionError)
		return false, "ERRO AO INICIAR O HUB"
	end
	return true
end

--------------------------------------------------------
-- Interface (preto AMOLED + grafite, pensada para toque)
--------------------------------------------------------
local BLACK = Color3.fromRGB(0, 0, 0)
local ROW = Color3.fromRGB(18, 18, 20)
local GRAPHITE = Color3.fromRGB(62, 65, 71)
local GRAPHITE_L = Color3.fromRGB(150, 154, 162)
local MUTED = Color3.fromRGB(150, 150, 160)

local function Corner(parent, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function CreateGui(name)
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 999
	gui.Parent = GuiParent()
	return gui
end

local function Notify(title, message, duration)
	duration = duration or 3
	for _, root in ipairs({PlayerGui, GuiParent()}) do
		local old = root:FindFirstChild("PABLOX_DONO_KEY_NOTIFICATION")
		if old then old:Destroy() end
	end

	local gui = CreateGui("PABLOX_DONO_KEY_NOTIFICATION")
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromOffset(270, 66)
	frame.AnchorPoint = Vector2.new(1, 0)
	frame.Position = UDim2.new(1, 290, 0, 24)
	frame.BackgroundColor3 = BLACK
	frame.BorderSizePixel = 0
	frame.ClipsDescendants = true
	frame.Parent = gui
	Corner(frame, 12)
	local stroke = Instance.new("UIStroke")
	stroke.Color = GRAPHITE_L
	stroke.Thickness = 1.5
	stroke.Parent = frame

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.new(1, -20, 0, 24)
	titleLabel.Position = UDim2.fromOffset(12, 8)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Text = title
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextSize = 14
	titleLabel.TextColor3 = Color3.new(1, 1, 1)
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.Parent = frame

	local messageLabel = Instance.new("TextLabel")
	messageLabel.Size = UDim2.new(1, -20, 0, 22)
	messageLabel.Position = UDim2.fromOffset(12, 33)
	messageLabel.BackgroundTransparency = 1
	messageLabel.Text = message
	messageLabel.Font = Enum.Font.GothamMedium
	messageLabel.TextSize = 12
	messageLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
	messageLabel.TextXAlignment = Enum.TextXAlignment.Left
	messageLabel.TextTruncate = Enum.TextTruncate.AtEnd
	messageLabel.Parent = frame

	TweenService:Create(frame, TweenInfo.new(0.3, Enum.EasingStyle.Quad), {
		Position = UDim2.new(1, -14, 0, 24),
	}):Play()

	task.delay(duration, function()
		if not frame.Parent then return end
		local tweenOut = TweenService:Create(frame, TweenInfo.new(0.3, Enum.EasingStyle.Quad), {
			Position = UDim2.new(1, 290, 0, 24),
		})
		tweenOut:Play()
		tweenOut.Completed:Wait()
		if gui.Parent then gui:Destroy() end
	end)
end

-- Encerra o hub quando o Worker manda parar (manutenção, ban, Key cancelada...).
local function StopHub(reason)
	Monitor.running = false
	warn("[PABLOX DONO CONTROL]", reason)
	local cleanup = Env.PABLOX_DONO_CLEANUP
	if type(cleanup) == "function" then
		pcall(cleanup)
	end
	Notify("Pablox • dono", reason, 8)
end

local function StartControl(key)
	if Monitor.running then return end
	Monitor.running = true
	local mine = Monitor
	task.spawn(function()
		while mine.running do
			local data = SendHeartbeat(key)
			if data and (data.maintenance or data.banned or data.disabled or data.invalidKey or data.accountBlocked or data.ok == false) then
				StopHub(ControlMessage(data))
				break
			end
			task.wait(5)
		end
	end)
end

local Gui = CreateGui("PABLOX_DONO_KEY_SYSTEM")

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.fromOffset(330, 200)
Main.AnchorPoint = Vector2.new(0.5, 0.5)
Main.Position = UDim2.fromScale(0.5, 0.5)
Main.BackgroundColor3 = BLACK
Main.BorderSizePixel = 0
Main.Active = true
Main.ClipsDescendants = true
Main.Parent = Gui
Corner(Main, 14)
do
	local stroke = Instance.new("UIStroke")
	stroke.Color = GRAPHITE_L
	stroke.Thickness = 1.5
	stroke.Parent = Main
	-- cabe em telas baixas (celular na horizontal)
	local cam = workspace.CurrentCamera
	if cam and cam.ViewportSize.Y < 260 then
		Main.Size = UDim2.fromOffset(330, math.max(170, cam.ViewportSize.Y - 24))
	end
end

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -70, 0, 34)
Title.Position = UDim2.fromOffset(14, 6)
Title.BackgroundTransparency = 1
Title.Text = "Pablox • dono"
Title.TextColor3 = Color3.new(1, 1, 1)
Title.Font = Enum.Font.GothamBlack
Title.TextSize = 18
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Active = true
Title.Parent = Main
do
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0.0, Color3.fromRGB(70, 73, 79)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(190, 194, 202)),
		ColorSequenceKeypoint.new(1.0, Color3.fromRGB(70, 73, 79)),
	})
	grad.Parent = Title
end

local Close = Instance.new("TextButton")
Close.Size = UDim2.fromOffset(40, 36)
Close.Position = UDim2.new(1, -50, 0, 6)
Close.BackgroundColor3 = ROW
Close.BorderSizePixel = 0
Close.AutoButtonColor = false
Close.Text = "−"
Close.TextColor3 = Color3.new(1, 1, 1)
Close.Font = Enum.Font.GothamBold
Close.TextSize = 22
Close.Parent = Main
Corner(Close, 10)

local Input = Instance.new("TextBox")
Input.Size = UDim2.new(1, -30, 0, 42)
Input.Position = UDim2.fromOffset(15, 50)
Input.BackgroundColor3 = ROW
Input.BorderSizePixel = 0
Input.PlaceholderText = "INSIRA SUA KEY"
Input.PlaceholderColor3 = Color3.fromRGB(150, 150, 160)
Input.Text = ""
Input.TextColor3 = Color3.new(1, 1, 1)
Input.Font = Enum.Font.GothamMedium
Input.TextSize = 14
Input.ClearTextOnFocus = false
Input.Parent = Main
Corner(Input, 10)

local Verify = Instance.new("TextButton")
Verify.Size = UDim2.new(1, -30, 0, 42)
Verify.Position = UDim2.fromOffset(15, 100)
Verify.BackgroundColor3 = GRAPHITE
Verify.BorderSizePixel = 0
Verify.AutoButtonColor = false
Verify.Text = "VERIFICAR KEY"
Verify.TextColor3 = Color3.new(1, 1, 1)
Verify.Font = Enum.Font.GothamBold
Verify.TextSize = 14
Verify.Parent = Main
Corner(Verify, 10)

local Status = Instance.new("TextLabel")
Status.Size = UDim2.new(1, -30, 0, 44)
Status.Position = UDim2.fromOffset(15, 148)
Status.BackgroundTransparency = 1
Status.Text = "AGUARDANDO KEY"
Status.TextColor3 = MUTED
Status.Font = Enum.Font.GothamMedium
Status.TextSize = 12
Status.TextWrapped = true
Status.Parent = Main

-- Bolinha preta para reabrir a janela depois de minimizar (arrastável com o dedo).
local Open = Instance.new("TextButton")
Open.Size = UDim2.fromOffset(54, 54)
Open.AnchorPoint = Vector2.new(0.5, 0.5)
Open.Position = UDim2.new(0, 40, 0.5, 0)
Open.BackgroundColor3 = BLACK
Open.BorderSizePixel = 0
Open.AutoButtonColor = false
Open.Text = "PX"
Open.TextColor3 = Color3.new(1, 1, 1)
Open.Font = Enum.Font.GothamBlack
Open.TextSize = 16
Open.Visible = false
Open.Active = true
Open.Parent = Gui
Corner(Open, 27)
do
	local stroke = Instance.new("UIStroke")
	stroke.Color = GRAPHITE_L
	stroke.Thickness = 1.5
	stroke.Parent = Open
end

-- Arrasto por toque. Toque curto (sem mover) chama OnClick.
local function MakeDraggable(handle, object, onClick)
	local current, startPoint, startPos, moved
	handle.InputBegan:Connect(function(input)
		if current then return end
		if input.UserInputType ~= Enum.UserInputType.Touch
			and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		current, moved = input, false
		startPoint = Vector2.new(input.Position.X, input.Position.Y)
		startPos = object.Position
	end)
	UIS.InputChanged:Connect(function(input)
		if not current then return end
		local valid = (current.UserInputType == Enum.UserInputType.Touch and input == current)
			or (current.UserInputType == Enum.UserInputType.MouseButton1
				and input.UserInputType == Enum.UserInputType.MouseMovement)
		if not valid then return end
		local delta = Vector2.new(input.Position.X, input.Position.Y) - startPoint
		if not moved and delta.Magnitude < 8 then return end
		moved = true
		object.Position = UDim2.new(
			startPos.X.Scale, startPos.X.Offset + delta.X,
			startPos.Y.Scale, startPos.Y.Offset + delta.Y
		)
	end)
	UIS.InputEnded:Connect(function(input)
		if not current then return end
		local done = input == current
			or (current.UserInputType == Enum.UserInputType.MouseButton1
				and input.UserInputType == Enum.UserInputType.MouseButton1)
		if not done then return end
		local wasMoved = moved
		current, moved = nil, false
		if not wasMoved and onClick then onClick() end
	end)
end

MakeDraggable(Title, Main)
MakeDraggable(Open, Open, function()
	Open.Visible = false
	Main.Visible = true
end)

Close.Activated:Connect(function()
	Main.Visible = false
	Open.Visible = true
end)

--------------------------------------------------------
-- Login
--------------------------------------------------------
local Busy = false

local function ShowError(text)
	Main.Visible = true
	Open.Visible = false
	Status.Text = string.upper(tostring(text))
end

local function Login(key, automatic)
	if Busy then return end
	Busy = true

	if automatic then
		Main.Visible = false
		Open.Visible = false
	else
		Verify.Text = "VERIFICANDO..."
		Status.Text = "VALIDANDO KEY..."
	end

	local valid, message, resultType = ValidateKey(key)

	if valid then
		local control, controlError = CheckControl()
		if not control or control.error then
			ShowError(controlError or (control and control.error) or "SERVIDOR INDISPONÍVEL")
		elseif control.maintenance then
			ShowError(ControlMessage(control))
		else
			local published, hubVersion = CheckPublished()
			if published == false then
				ShowError("O HUB AINDA NÃO FOI PUBLICADO NO PAINEL")
			else
				local heartbeat, heartbeatError = SendHeartbeat(key)
				if not heartbeat or heartbeat.ok ~= true then
					ShowError(heartbeat and ControlMessage(heartbeat)
						or heartbeatError or "ERRO NO CONTROLE ONLINE")
				else
					SaveKey(key)
					local loaded, loadError = LoadHub(key)
					if loaded then
						Notify("Pablox • dono",
							(hubVersion ~= "" and ("v" .. hubVersion .. " • ") or "") .. "toque no botão PX para abrir/fechar", 4)
						StartControl(key)
						Gui:Destroy()
						Busy = false
						return
					end
					ShowError(loadError or "ERRO AO CARREGAR O HUB")
				end
			end
		end
	else
		if resultType == "invalid" then DeleteKey() end
		Input.Text = key
		ShowError(message or "KEY INVÁLIDA")
	end

	Verify.Text = "VERIFICAR KEY"
	Busy = false
end

Verify.Activated:Connect(function()
	local key = Input.Text:match("^%s*(.-)%s*$")
	if key == "" then
		Status.Text = "DIGITE SUA KEY"
		return
	end
	task.spawn(function() Login(key, false) end)
end)

task.spawn(function()
	local savedKey = LoadKey()
	if savedKey then Login(savedKey, true) end
end)

print("[PABLOX DONO LOADER] Carregado.")

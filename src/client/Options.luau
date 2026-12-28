--!strict
-- Opções deste jogador no CLIENTE (menu Settings): lê o salvo (atributo "Settings"), aplica gráficos e manda
-- salvar. Quem usa pergunta na hora (Options.get) ou escuta (Options.onChanged). Não depende de nenhuma UI.

local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Settings = require(Shared.Logic.Settings)
local Remotes = require(Shared.Remotes)
local QualityTier = require(script.Parent.City.QualityTier)
local QualityConfig = require(Shared.Config.QualityConfig)

local localPlayer = Players.LocalPlayer
local SAVE_DELAY = 1.5 -- junta várias mudanças (arrastar o volume) num save só

local Options = {}

Options.Capturing = false -- esperando uma tecla nova: os atalhos não disparam

local data = Settings.default()
local listeners: { () -> () } = {}
local DEFAULTS = Settings.default() :: any -- volume() roda todo frame: sem criar tabela a cada chamada
local changed = false -- o jogador já mexeu: o save que chegar depois não passa por cima
local saveToken = 0
local shadows: boolean? = nil -- valor do mapa, para devolver quando ligar de novo

function Options.get(): Settings.Data
	return data
end

function Options.onChanged(callback: () -> ())
	table.insert(listeners, callback)
end

local function applyShadows()
	if shadows == nil then
		shadows = Lighting.GlobalShadows
	end
	-- tier Low (celular) nunca desenha sombra; nos outros vale o botão SHADOWS
	Lighting.GlobalShadows = data.Shadows and shadows == true and QualityTier.current().Shadows
end

local function apply()
	localPlayer:SetAttribute("QualityChoice", if data.Quality == "Auto" then nil else data.Quality)
	applyShadows()
	for _, callback in listeners do
		task.spawn(callback)
	end
end

local function save()
	changed = true
	saveToken += 1
	local token = saveToken
	task.delay(SAVE_DELAY, function()
		if saveToken == token then
			Remotes.event(Remotes.Names.Events.SaveSettings):FireServer(data)
		end
	end)
end

function Options.set(key: string, value: any)
	local anyData = data :: any
	if anyData[key] ~= value then
		anyData[key] = value
		apply()
		save()
	end
end

function Options.bind(action: string, key: string): boolean
	if not Settings.bind(data, action, key) then
		return false
	end
	apply()
	save()
	return true
end

function Options.resetKeys()
	data.Keys = table.clone(Settings.DefaultKeys)
	apply()
	save()
end

-- A entrada é a tecla (ou botão do mouse) desta ação?
function Options.matches(action: string, input: InputObject): boolean
	if Options.Capturing then
		return false
	end
	local key = data.Keys[action]
	return input.KeyCode.Name == key
		or input.UserInputType.Name == key
		or input.KeyCode.Name == (Settings.GamepadKeys :: any)[action]
end

local SHORT = {
	MouseButton1 = "M1",
	MouseButton2 = "M2",
	MouseButton3 = "M3",
	LeftShift = "SHIFT",
	RightShift = "SHIFT",
	LeftControl = "CTRL",
	RightControl = "CTRL",
	LeftAlt = "ALT",
	Space = "SPC",
	Zero = "0",
	One = "1",
	Two = "2",
	Three = "3",
	Four = "4",
	Five = "5",
	Six = "6",
	Seven = "7",
	Eight = "8",
	Nine = "9",
	ButtonX = "X",
	ButtonY = "Y",
	ButtonR2 = "RT",
	ButtonL2 = "LT",
}

function Options.gamepad(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end

-- Nome curto para as teclinhas do HUD: a tecla do aparelho em uso agora.
function Options.keyText(action: string): string
	local key = (if Options.gamepad() then (Settings.GamepadKeys :: any)[action] else nil) or data.Keys[action]
	return (SHORT :: any)[key] or string.upper(string.sub(key, 1, 5))
end

-- Nível atual permite sombra? (Low não: o botão SHADOWS aparece travado em OFF)
function Options.shadowsAllowed(): boolean
	return QualityTier.current().Shadows
end

-- Multiplicador das partículas: nível de gráfico x slider EFFECTS (Low 50% x 100% = 0.5).
function Options.fxScale(): number
	return QualityTier.current().Particles * (data.Effects / 100)
end

-- Trilhas (Trail) só somem quando o jogador baixa o slider EFFECTS bem (o desenho da skill depende delas) ou no nível Low (celular).
function Options.trails(): boolean
	return data.Effects >= QualityConfig.TrailMinEffects and QualityTier.current().Name ~= "Low"
end

-- Multiplicador de volume (1 = o padrão do jogo).
function Options.volume(kind: "Sfx" | "Wind" | "Music"): number
	if data.Muted then
		return 0
	end
	local default = DEFAULTS
	return (data.Master / default.Master) * ((data :: any)[kind] / default[kind])
end

local function load(): boolean
	local text = localPlayer:GetAttribute("Settings")
	if type(text) ~= "string" then
		return false
	end
	if not changed then
		local ok, saved = pcall(function()
			return HttpService:JSONDecode(text)
		end)
		if ok then
			data = Settings.sanitize(saved)
			apply()
		end
	end
	return true
end

function Options.init()
	-- o Auto pode mudar de nível depois de medir o FPS: refaz sombras e avisa o menu (sem regravar QualityChoice,
	-- que apagava uma escolha feita por fora)
	QualityTier.onChanged(function()
		applyShadows()
		for _, callback in listeners do
			task.spawn(callback)
		end
	end)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		for _, callback in listeners do -- trocou de teclado para controle: as teclinhas do HUD mudam
			task.spawn(callback)
		end
	end)
	if load() then
		return
	end
	local connection: RBXScriptConnection
	connection = localPlayer:GetAttributeChangedSignal("Settings"):Connect(function()
		if load() then
			connection:Disconnect()
		end
	end)
end

return Options

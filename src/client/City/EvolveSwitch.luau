--!strict
-- AUTO EVOLVE e FAST EVOLVE à vista, do lado da barra de XP. PC: dois interruptores à esquerda da barra.
-- Celular: um quadrado "AUTO ON/OFF" ao lado do TOP, que abre uma janela com os mesmos interruptores.
-- AUTO é a mesma opção do SETTINGS (Options.AutoEvolve). FAST é o passe: sem ele, mostra o preço e o clique abre a oferta;
-- com ele, o clique liga e desliga (Options.FastEvolve). FAST só existe com o AUTO ligado (Settings.fast).
-- Quem dá o lugar é o TornadoClient (placeSkip).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local RewardsConfig = require(Shared.Config.RewardsConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Prices = require(Shared.Logic.Prices)
local Settings = require(Shared.Logic.Settings)

local Options = require(script.Parent.Parent.Options)
local Ui = script.Parent.Parent.Ui
local Hud = require(Ui.HudStyle)
local HudFx = require(Ui.HudFx)
local Menu = require(Ui.Menu)
local PassModal = require(Ui.PassModal)
local PassSwitch = require(Ui.PassSwitch)
local Style = require(Ui.Style)

local C = UiConfig.EvolveSwitch
local KEY = "FastEvolve"
local localPlayer = Players.LocalPlayer

local EvolveSwitch = {}

local function owned(): boolean
	local text = localPlayer:GetAttribute("Passes")
	if type(text) ~= "string" then
		return false
	end
	local ok, value = pcall(function()
		return HttpService:JSONDecode(text)
	end)
	return ok and type(value) == "table" and value[KEY] == true
end

local function price(): string
	for _, pass in MonetizationConfig.Passes do
		if pass.Key == KEY then
			return if pass.PassId == 0
				then "SOON"
				else `{Style.Robux} {Prices.label(ReplicatedStorage:GetAttribute(Prices.attr(KEY)), pass.Price)}`
		end
	end
	return "SOON"
end

-- Os interruptores, um embaixo do outro. Devolve a função que redesenha.
local function rows(parent: Instance, step: number): () -> ()
	local auto = PassSwitch.new(parent, "AUTO EVOLVE", 3)
	auto.Root.Name = "Auto"
	auto.Root.Size = UDim2.fromOffset(C.W, C.H)
	-- a oferta: dourada, com o ícone saindo da borda, brilho e batida; o AUTO fica quieto do lado
	local fast = PassSwitch.new(parent, "FAST EVOLVE", 3, "gold")
	fast.Root.Name = "Fast"
	fast.Root.Size = UDim2.fromOffset(C.W, C.H)
	fast.Root.Position = UDim2.fromOffset(0, step)
	HudFx.sheen(fast.Root, 12, 5)
	local icon = Menu.icon(fast.Root, C.FastIcon, C.IconX, C.H / 2 - 4, C.IconSize)
	icon.Rotation = -8
	icon.ZIndex = 7
	HudFx.enter(icon)
	HudFx.idle(icon)
	local title = fast.Root:FindFirstChild("Title") :: TextLabel
	title.Position += UDim2.fromOffset(C.TitleShift, 0)
	title.Size = UDim2.new(1, -(C.TitleShift + C.PriceW + 22), 1, -18) -- acaba antes do selo do preço
	local track = fast.Root:FindFirstChild("Track") :: Frame
	local pill = Hud.block(fast.Root, "Price", "robux", C.W - C.PriceW - 8, C.H / 2 - 16, C.PriceW, 26, -1, 6)
	local cost = Menu.label(pill, C.PriceW / 2, 12, "", 15)
	Menu.fitText(cost, C.PriceW - 4)
	cost.ZIndex = 7
	auto.Hit.Activated:Connect(function()
		Options.set("AutoEvolve", not Options.get().AutoEvolve)
	end)
	fast.Hit.Activated:Connect(function()
		if owned() then
			local on = not Settings.fast(Options.get())
			Options.set(KEY, on)
			if on then
				Options.set("AutoEvolve", true)
			end
		else
			PassModal.offer(KEY)
		end
	end)
	return function()
		auto.Set(Options.get().AutoEvolve, "")
		local have = owned()
		fast.Set(have and Settings.fast(Options.get()), "")
		fast.Root:SetAttribute("Still", if have then true else nil) -- só a oferta se mexe
		track.Visible, pill.Visible = have, not have
		cost.Text = price()
	end
end

-- Cria a peça dentro de `gui`. `Size` = medidas de desenho, antes da escala que quem posiciona escolhe.
function EvolveSwitch.new(gui: ScreenGui): { Root: Frame, Scale: UIScale, Size: Vector2 }
	local touch = UserInputService.TouchEnabled
	local cell = UiConfig.LowPoly.Cell
	local size = if touch then Vector2.new(cell, cell) else Vector2.new(C.W, C.H * 2 + C.Gap)
	local root = Menu.frame(gui, 0, 0, size.X, size.Y)
	root.Name = "EvolveSwitch"
	local scale = Instance.new("UIScale")
	scale.Parent = root

	local draw: () -> ()
	if touch then
		local window = Menu.window("AUTO", C.Icon, {}, C.Window.W, C.Window.H)
		local body = Menu.frame(window.Root, C.Window.Pad, C.Window.Top, C.W, C.Window.Step * 2)
		local grow = Instance.new("UIScale")
		grow.Scale = (C.Window.W - C.Window.Pad * 2) / C.W
		grow.Parent = body
		local drawRows = rows(body, C.Window.Step)
		for i, text in { "Evolve when the XP bar is full", "Skip the evolve animation" } do
			local note = Menu.label(body, C.W / 2, (i - 1) * C.Window.Step + C.H + 9, text, 10)
			note.ZIndex = 4
		end
		local faces = {}
		for state, theme in { [true] = "ready", [false] = "settings" } do
			local face = Hud.button(root, theme, 0, 0, cell, UiConfig.LowPoly.Radius, window.Open)
			face.Name = if state then "On" else "Off"
			Hud.shortcut(face, C.Icon, if state then "AUTO ON" else "AUTO OFF")
			faces[state] = face
		end
		draw = function()
			drawRows()
			local on = Options.get().AutoEvolve == true
			faces[true].Visible, faces[false].Visible = on, not on
		end
	else
		draw = rows(root, C.H + C.Gap)
	end

	local function sync()
		root.Visible = localPlayer:GetAttribute("TutorialDone") == true
			and localPlayer:GetAttribute(RewardsConfig.TutorialFlag) ~= true
		draw()
	end
	Options.onChanged(sync)
	local had = if localPlayer:GetAttribute("Passes") == nil then nil else owned()
	localPlayer:GetAttributeChangedSignal("Passes"):Connect(function()
		if had == false and owned() then -- acabou de comprar o FAST: com o AUTO desligado ele não faria nada
			Options.set("AutoEvolve", true)
		end
		had = owned()
	end)
	for _, name in { "Passes", "TutorialDone", RewardsConfig.TutorialFlag } do
		localPlayer:GetAttributeChangedSignal(name):Connect(sync)
	end
	ReplicatedStorage:GetAttributeChangedSignal(Prices.attr(KEY)):Connect(sync)
	sync()
	return { Root = root, Scale = scale, Size = size }
end

return EvolveSwitch

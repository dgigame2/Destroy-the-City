--!strict
-- INDEX > COSMETICS > TITLES: os títulos (name tags) do jogo, como ganhar, e EQUIP / UNEQUIP.
-- O servidor confere a posse (PerkService + Logic/Titles); aqui só se escolhe (Options.Title, salvo com as opções).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Monetization = require(Shared.Config.MonetizationConfig)
local IndexConfig = require(Shared.Config.IndexConfig)
local IndexLayout = require(Shared.Logic.IndexLayout)
local Titles = require(Shared.Logic.Titles)
local Menu = require(script.Parent.Menu)
local WindowFx = require(script.Parent.WindowFx)
local Options = require(script.Parent.Parent.Options)

local TitlesMenu = {}
local player = Players.LocalPlayer
local look = IndexConfig.Titles
local YELLOW = Color3.fromRGB(255, 228, 90)

local function decode(name: string): { [string]: any }
	local raw = player:GetAttribute(name)
	if type(raw) == "string" then
		local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
		if ok and type(data) == "table" then
			return data
		end
	end
	return {}
end

-- parent: área inteira da aba; width: largura útil. Devolve o refresh (chamar ao mostrar a área).
function TitlesMenu.build(parent: Frame, width: number, active: () -> boolean): () -> ()
	local base = Titles.list(Monetization, {}, {})
	local scroll = Menu.scrollList(parent, 6, width, look.ActionH + look.StateH + 6)
	local cells, listH = IndexLayout.grid(width - IndexConfig.Skins.ScrollBar, #base, look.Cols, look.CellH, look.Gap)
	scroll.CanvasSize = UDim2.fromOffset(0, listH + 4) -- cresce com a quantidade de títulos
	local selected = ""
	local cards: { TextButton } = {}
	local names: { TextLabel } = {}
	local hows: { TextLabel } = {}
	local refresh: () -> ()
	for i, title in base do
		local c = cells[i]
		local card = Menu.button(scroll, "windowIndexTile", c.X, c.Y, c.W, c.H, 12, function()
			selected = title.Key
			refresh()
		end)
		local name = Menu.label(card, c.W / 2, 17, title.Label, look.NameSize)
		Menu.fitText(name, c.W - 16)
		local how = Menu.label(card, c.W / 2, c.H - 17, "", look.HowSize)
		Menu.fitText(how, c.W - 16)
		WindowFx.card(card, i)
		cards[i], names[i], hows[i] = card, name, how
	end
	local state = Menu.label(parent, 6 + width / 2, 0, "", 11)
	state.Position = UDim2.new(0, 6 + width / 2, 1, -look.ActionH - look.StateH / 2)
	Menu.fitText(state, width)
	local action = Menu.button(parent, "purple", 0, 0, width, look.ActionH, 10, function()
		local list = Titles.list(Monetization, decode("Perks"), decode("Passes"))
		for _, title in list do
			if title.Key == selected and title.Owned then
				local chosen = Options.get().Title
				Options.set("Title", if chosen == selected then "" else selected)
				refresh()
				WindowFx.burst(parent)
				return
			end
		end
	end)
	action.Position = UDim2.new(0, 6 + width / 2, 1, -look.ActionH / 2)
	local actionText = Menu.label(action, width / 2, Menu.mid(look.ActionH), "", 15)
	Menu.fitText(actionText, width)

	refresh = function()
		if not active() then
			return
		end
		local list = Titles.list(Monetization, decode("Perks"), decode("Passes"))
		local chosen = Options.get().Title
		local shown = player:GetAttribute("NameTag") -- o que o servidor está mostrando de fato
		local current: Titles.Title? = nil
		for i, title in list do
			if title.Key == selected then
				current = title
			end
			names[i].TextColor3 = if title.Owned then Color3.new(1, 1, 1) else Color3.fromRGB(150, 160, 175)
			local equipped = title.Owned and title.Label == shown
			hows[i].Text = if equipped then "EQUIPPED" elseif title.Owned then "OWNED" else "LOCKED"
			hows[i].TextColor3 = if equipped then YELLOW else Color3.fromRGB(190, 205, 225)
			Menu.repaint(cards[i], if title.Key == selected then "purple" else "windowIndexTile", 12)
		end
		if current == nil then
			current = list[1]
			selected = list[1].Key
			Menu.repaint(cards[1], "purple", 12)
		end
		local pick = current :: Titles.Title
		if pick.Owned then
			local isChosen = chosen == pick.Key
			actionText.Text = if isChosen then "UNEQUIP" else "EQUIP"
			state.Text = if isChosen then "EQUIPPED - SHOWN OVER YOUR TORNADO" else "YOU OWN THIS TITLE"
		else
			actionText.Text = "LOCKED"
			state.Text = "GET IT WITH: " .. pick.How
		end
		action.Active = pick.Owned
		action.AutoButtonColor = false
		actionText.TextTransparency = if pick.Owned then 0 else 0.45
	end
	for _, signal in { "Perks", "Passes", "NameTag" } do
		player:GetAttributeChangedSignal(signal):Connect(refresh)
	end
	Options.onChanged(refresh)
	return refresh
end

return TitlesMenu

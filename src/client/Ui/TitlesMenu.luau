--!strict
-- INDEX > COSMETICS > TITLES: os títulos (name tags) do jogo, como ganhar, e EQUIP / UNEQUIP.
-- O servidor confere a posse (PerkService + Logic/Titles); aqui só se escolhe (Options.Title, salvo com as opções).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Monetization = require(Shared.Config.MonetizationConfig)
local IndexConfig = require(Shared.Config.IndexConfig)
local Titles = require(Shared.Logic.Titles)
local Menu = require(script.Parent.Menu)
local WindowFx = require(script.Parent.WindowFx)
local Options = require(script.Parent.Parent.Options)

local TitlesMenu = {}
local player = Players.LocalPlayer
local look = IndexConfig.Cosmetics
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

-- parent: área inteira da aba (largura = parent.Size.X.Offset). Devolve o refresh (chamar ao mostrar a área).
function TitlesMenu.build(parent: Frame, active: () -> boolean): () -> ()
	local base = Titles.list(Monetization, {}, {})
	local width = look.Detail
	local listW = parent.Size.X.Offset - width - look.Gap
	local detail = Menu.block(parent, "windowIndexTile", 6, 0, width, 0, 18, true)
	detail.Size = UDim2.new(0, width, 1, -look.ActionH - 4)
	WindowFx.card(detail, 0)
	local function line(y: UDim, height: number, color: Color3?): TextLabel
		local label = Menu.label(detail, 0, 0, "", 12, nil, color)
		label.Position = UDim2.new(UDim.new(0.5, 0), y)
		Menu.scaleText(label, width - 20, height)
		return label
	end
	local badge = Menu.icon(detail, Monetization.Icons.NameTag, 0, 0, 36)
	badge.Position = UDim2.new(0.5, 0, 0, 27)
	local heading = line(UDim.new(0.5, 0), 25)
	local hintTop = line(UDim.new(1, -37), 14)
	local hint = line(UDim.new(1, -20), 17, YELLOW)

	local scroll = Menu.scrollList(parent, 6 + width + look.Gap, listW, 0)
	local cardW = (listW - look.ScrollBar - 2 * look.Pad - look.CardGap * (look.Cols - 1)) / look.Cols
	local selected = ""
	local cards: { TextButton } = {}
	local names: { TextLabel } = {}
	local marks: { ImageLabel } = {}
	local refresh: () -> ()
	for i, title in base do
		local card = Menu.button(scroll, "windowIndexTile", 0, 0, cardW, cardW, 12, function()
			selected = title.Key
			refresh()
		end)
		local name = Menu.label(card, 0, 0, title.Label, 14)
		name.Position = UDim2.new(0.5, 0, 0.5, 6)
		Menu.scaleText(name, cardW - 14, 16)
		local mark = Menu.icon(card, "", 0, 0, 16) -- cadeado ou crachá: o estado sem texto miúdo
		mark.Position = UDim2.new(0.5, 0, 0.5, -11)
		WindowFx.card(card, i)
		cards[i], names[i], marks[i] = card, name, mark
	end
	Menu.cardGrid(scroll, cards, look, look.TitleRows, look.TitleMaxH)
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
	WindowFx.card(action, 2)
	local actionText = Menu.label(action, width / 2, Menu.mid(look.ActionH), "", 15)
	Menu.scaleText(actionText, width - 24, 22)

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
			local equipped = title.Owned and title.Label == shown
			names[i].TextColor3 = if equipped
				then YELLOW
				elseif title.Owned then Color3.new(1, 1, 1)
				else Color3.fromRGB(205, 212, 228)
			marks[i].Image = if title.Owned then Monetization.Icons.NameTag else Monetization.Icons.Lock
			Menu.repaint(cards[i], if title.Key == selected then "purple" else "windowIndexTile", 12)
		end
		if current == nil then
			current = list[1]
			selected = list[1].Key
			Menu.repaint(cards[1], "purple", 12)
		end
		local pick = current :: Titles.Title
		local isChosen = pick.Owned and chosen == pick.Key
		heading.Text = pick.Label
		if pick.Owned then
			actionText.Text = if isChosen then "UNEQUIP" else "EQUIP"
			hintTop.Text = if isChosen then "EQUIPPED" else "YOU OWN THIS TITLE"
			hint.Text = if isChosen then "SHOWN OVER YOUR TORNADO" else pick.How
		else
			actionText.Text = "LOCKED"
			hintTop.Text = "GET IT WITH"
			hint.Text = pick.How
		end
		badge.Image = if pick.Owned then Monetization.Icons.NameTag else Monetization.Icons.Lock
		Menu.repaint(action, if not pick.Owned then "gray" elseif isChosen then "orange" else "cyan", 10)
		action.Active = pick.Owned
		action.AutoButtonColor = false
	end
	for _, signal in { "Perks", "Passes", "NameTag" } do
		player:GetAttributeChangedSignal(signal):Connect(refresh)
	end
	Options.onChanged(refresh)
	return refresh
end

return TitlesMenu

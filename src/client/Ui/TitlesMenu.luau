--!strict
-- INDEX > TITLES: os títulos (name tags) do jogo, como ganhar, e EQUIP / UNEQUIP.
-- O servidor confere a posse (PerkService + Logic/Titles); aqui só se escolhe (Options.Title, salvo com as opções).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Monetization = require(Shared.Config.MonetizationConfig)
local Titles = require(Shared.Logic.Titles)
local IndexShelf = require(script.Parent.IndexShelf)
local Menu = require(script.Parent.Menu)
local WindowFx = require(script.Parent.WindowFx)
local Options = require(script.Parent.Parent.Options)

local TitlesMenu = {}
local player = Players.LocalPlayer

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

-- Devolve o refresh (chamar ao mostrar a aba).
function TitlesMenu.build(parent: Frame, active: () -> boolean): () -> ()
	local base = Titles.list(Monetization, {}, {})
	local names = {}
	for i, title in base do
		names[i] = title.Label
	end
	local selected = 1
	local refresh: () -> ()
	local shelf: IndexShelf.Shelf
	shelf = IndexShelf.build(parent, names, function(i)
		selected = i
		refresh()
	end, function()
		local title = Titles.list(Monetization, decode("Perks"), decode("Passes"))[selected]
		if title.Owned then
			Options.set("Title", if Options.get().Title == title.Key then "" else title.Key)
			refresh()
			WindowFx.burst(shelf.Action)
		end
	end)
	local marks: { { Badge: ImageLabel, Lock: ImageLabel } } = {}
	for i, cell in shelf.Cells do
		local badge = Menu.icon(cell.Stage, Monetization.Icons.NameTag, 0, 0, 72)
		badge.Position = UDim2.fromScale(0.5, 0.5)
		local lock = Menu.icon(cell.Stage, Monetization.Icons.Lock, 0, 0, 26)
		lock.Position = UDim2.new(1, -16, 1, -16)
		lock.ZIndex = 4
		marks[i] = { Badge = badge, Lock = lock }
	end

	refresh = function()
		if not active() then
			return
		end
		local list = Titles.list(Monetization, decode("Perks"), decode("Passes"))
		local chosen = Options.get().Title
		local shown = player:GetAttribute("NameTag") -- o que o servidor está mostrando de fato
		for i, title in list do
			local on = title.Owned and title.Label == shown
			shelf.Mark(i, if on then "EQUIPPED" elseif title.Owned then "OWNED" else "LOCKED", on)
			marks[i].Lock.Visible = not title.Owned
			marks[i].Badge.ImageTransparency = if title.Owned then 0 else 0.4
		end
		local pick = list[selected]
		local isChosen = pick.Owned and chosen == pick.Key
		shelf.Show(
			selected,
			pick.Label,
			if not pick.Owned then `GET IT WITH: {pick.How}` elseif isChosen then "SHOWN OVER YOUR TORNADO" else pick.How,
			if not pick.Owned then "LOCKED" elseif isChosen then "UNEQUIP" else "EQUIP",
			if not pick.Owned then "gray" elseif isChosen then "orange" else "cyan"
		)
		shelf.Action.Active = pick.Owned
	end
	for _, signal in { "Perks", "Passes", "NameTag" } do
		player:GetAttributeChangedSignal(signal):Connect(refresh)
	end
	Options.onChanged(refresh)
	return refresh
end

return TitlesMenu

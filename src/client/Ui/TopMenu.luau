--!strict
-- Janela TOP 10: as mesmas listas das placas da SAFE ZONE (server/Leaderboards) e a linha YOU com o número do jogador.
-- O servidor só lê os 10 primeiros: quem está fora da lista vê o próprio número, sem posição.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LeaderboardConfig = require(Shared.Config.LeaderboardConfig)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local UiConfig = require(Shared.Config.UiConfig)
local LeaderboardMath = require(Shared.Logic.LeaderboardMath)
local Menu = require(script.Parent.Menu)

local look = UiConfig.TopMenu
local localPlayer = Players.LocalPlayer
local GOLD = Color3.fromRGB(255, 214, 64)
local WHITE = Color3.new(1, 1, 1)
local MEDALS = { "topFirst", "topSecond", "topThird" }
local X, Y, BOTTOM = 32, 96, 28 -- área útil da janela (Menu.window sem abas)

type Row = { Root: Frame, Rank: TextLabel, Avatar: ImageLabel, Name: TextLabel, Value: TextLabel }

local TopMenu = {}

local function makeRow(parent: Instance, theme: string, w: number): Row
	local root = Menu.block(parent, theme, 0, 0, w, look.Row, 12)
	local mid = Menu.mid(look.Row)
	local rank = Menu.label(root, 28, mid, "", 14)
	local avatar = Menu.icon(root, "", 68, mid, look.Avatar)
	avatar.BackgroundTransparency = 0
	avatar.BackgroundColor3 = Color3.fromRGB(143, 180, 232)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = avatar
	local name = Menu.label(root, 96, mid, "", 14, "l")
	name.TextXAlignment = Enum.TextXAlignment.Left
	local value = Menu.label(root, w - 16, mid, "", 14)
	value.AnchorPoint = Vector2.new(1, 0.5)
	value.TextXAlignment = Enum.TextXAlignment.Right
	return { Root = root, Rank = rank, Avatar = avatar, Name = name, Value = value }
end

local function portrait(id: number): string
	return `rbxthumb://type=AvatarHeadShot&id={id}&w=150&h=150`
end

local function attribute(name: string): number?
	local value = localPlayer:GetAttribute(name)
	return if type(value) == "number" then value else nil
end

-- número do jogador na hora; nil = o servidor ainda não disse (kills antigas)
local function mine(stat: string): number?
	if stat == "Xp" then
		return LeaderboardMath.totalXp(
			TornadoConfig :: any,
			attribute("TornadoLevel") or 1,
			attribute("TornadoXp") or 0,
			attribute("Rebirths") or 0
		)
	end
	local saved = attribute(LeaderboardConfig.KillsAttribute)
	return if saved then saved + (attribute("SessionKills") or 0) else nil
end

function TopMenu.build(): Menu.Window
	local side = UserInputService.TouchEnabled
	local h = if side then look.H else look.PcH
	local window = Menu.window("TOP 10", MonetizationConfig.Icons.Crown, {}, look.W, h, "topBlue")
	local root = window.Root
	local inner = look.W - X * 2
	local listX = if side then look.SideTab + 12 else 0
	local listW = inner - listX
	local listY = if side then 0 else look.Tab + 8
	local height = h - Y - BOTTOM

	local body = Menu.frame(root, X, Y, inner, height)
	body.Name = "Body"
	body.ZIndex = 2
	local list = Menu.scrollList(body, listX, listW, 0)
	list.Position = UDim2.fromOffset(listX, listY)
	list.Size = UDim2.fromOffset(listW, height - listY - look.Row - 8)
	local rows: { Row } = {}
	for i = 1, LeaderboardConfig.Top do
		local row = makeRow(list, MEDALS[i] or "windowSettingsTile", listW - 14)
		row.Root.Position = UDim2.fromOffset(0, (i - 1) * (look.Row + look.Gap))
		row.Rank.Text = tostring(i)
		row.Value.TextColor3 = if i <= #MEDALS then WHITE else GOLD
		rows[i] = row
	end
	local empty = Menu.label(body, listX + listW / 2, listY + 60, "NO ONE YET", 18)
	local you = makeRow(body, "topBlue", listW)
	you.Root.Position = UDim2.fromOffset(listX, height - look.Row)
	you.Name.Text = "YOU"
	you.Value.TextColor3 = GOLD
	you.Avatar.Image = portrait(localPlayer.UserId)

	local chosen = 1
	local tabs: { TextButton } = {}
	local function render()
		local stat = LeaderboardConfig.Boards[chosen].Stat
		local raw = ReplicatedStorage:GetAttribute(LeaderboardConfig.Attribute .. stat)
		local ok, data = pcall(function()
			return HttpService:JSONDecode(raw :: string)
		end)
		local entries: { any } = if ok and type(data) == "table" then data else {}
		local place = 0
		for i, row in rows do
			local entry = entries[i]
			row.Root.Visible = entry ~= nil
			if entry then
				row.Name.Text = entry.Name
				row.Value.Text = LeaderboardMath.short(entry.Value)
				row.Avatar.Image = portrait(entry.Id)
				if entry.Id == localPlayer.UserId then
					place = i
				end
			end
		end
		list.CanvasSize = UDim2.fromOffset(0, math.max(0, #entries * (look.Row + look.Gap) - look.Gap))
		empty.Visible = #entries == 0
		local number = mine(stat)
		if place > 0 then
			number = math.max(number or 0, entries[place].Value) -- a placa guarda o recorde: as duas linhas mostram o mesmo
		end
		you.Root.Visible = number ~= nil
		you.Value.Text = LeaderboardMath.short(number or 0)
		you.Rank.Text = if place > 0 then tostring(place) else ""
	end
	local function choose(index: number)
		chosen = index
		for i, tab in tabs do
			Menu.repaint(tab, if i == index then "topBlue" else "windowSettingsTile", 13)
		end
		list.CanvasPosition = Vector2.zero
		render()
	end
	for i, board in LeaderboardConfig.Boards do
		local w = if side then look.SideTab else (inner - 10) / 2
		local tab = Menu.button(
			body,
			"windowSettingsTile",
			if side then 0 else (i - 1) * (w + 10),
			if side then (i - 1) * (look.Tab + 10) else 0,
			w,
			look.Tab,
			13,
			function()
				choose(i)
			end
		)
		tab.Name = board.Stat
		Menu.label(tab, w / 2, Menu.mid(look.Tab), if side then string.upper(board.Stat) else board.Title, 14)
		tabs[i] = tab
		ReplicatedStorage:GetAttributeChangedSignal(LeaderboardConfig.Attribute .. board.Stat):Connect(function()
			if window.IsOpen() then
				render()
			end
		end)
	end
	choose(1)
	window.OnOpen = render
	return window
end

return TopMenu

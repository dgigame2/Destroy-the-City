--!strict
-- Janela INVITE FRIENDS (botão ao lado do TOP): quanto mais amigos no servidor, mais XP. O INVITE abre o convite do Roblox.
-- O bônus quem dá é o servidor (FriendBoost, atributo FriendXp); aqui só desenha.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TornadoConfig = require(Shared.Config.TornadoConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Tornado = require(Shared.Logic.Tornado)

local Menu = require(script.Parent.Menu)
local WindowFx = require(script.Parent.WindowFx)

local InviteMenu = {}

local ICON = UiConfig.QuestHud.InviteIcon
local YELLOW = Color3.fromHex("#FFD36E")
local W, H = 620, 372
local LEFT, GAP = 32, 14
local MAX = TornadoConfig.Friend.MaxFriends
local TILE_W, TILE_H = (W - LEFT * 2 - GAP * (MAX - 1)) / MAX, 118
local localPlayer = Players.LocalPlayer

local window: Menu.Window? = nil

-- texto que nunca passa da largura dada
local function text(parent: Instance, x: number, y: number, w: number, value: string, size: number, color: Color3?)
	local label = Menu.label(parent, x, y, value, size, "c", color)
	Menu.fitText(label, w + UiConfig.LabelInset * 2)
	return label
end

local function percent(mult: number): string
	return `+{math.round((mult - 1) * 100)}%`
end

local function build(): Menu.Window
	local made = Menu.window("INVITE FRIENDS", ICON, {}, W, H, "purple")
	local root = made.Root
	text(root, W / 2, 108, W - LEFT * 2, "MORE FRIENDS IN YOUR SERVER = MORE XP!", 17, YELLOW)

	local tiles: { Frame } = {}
	for i = 1, MAX do
		local tile = Menu.block(root, "windowRewardsTile", LEFT + (i - 1) * (TILE_W + GAP), 132, TILE_W, TILE_H, 16)
		tile.Name = `Friends{i}`
		local mid = TILE_W / 2
		text(tile, mid, 20, TILE_W - 24, `x{i}`, 17)
		Menu.icon(tile, ICON, mid, 54, 48)
		text(tile, mid, 92, TILE_W - 24, percent(Tornado.friendXp(TornadoConfig :: Tornado.Config, i)), 18)
		tiles[i] = tile
	end

	local now = text(root, 159, 274 + Menu.mid(68), 240, "", 18)
	now.Name = "Now"
	local invite = Menu.button(root, "cyan", 298, 274, 290, 68, 16, function()
		pcall(function()
			SocialService:PromptGameInvite(localPlayer)
		end)
	end)
	invite.Name = "Invite"
	text(invite, 145, Menu.mid(68), 250, "INVITE", 22)
	WindowFx.card(invite, 0)

	-- dourado = já valendo agora
	local function state()
		local mult = (localPlayer:GetAttribute("FriendXp") :: number?) or 1
		now.Text = `YOUR BONUS: {percent(mult)} XP`
		for i, tile in tiles do
			local reached = mult >= Tornado.friendXp(TornadoConfig :: Tornado.Config, i) - 1e-6
			Menu.repaint(tile, if reached then "gold" else "windowRewardsTile", 16)
		end
	end
	localPlayer:GetAttributeChangedSignal("FriendXp"):Connect(state)
	state()
	return made
end

function InviteMenu.open()
	window = window or build();
	(window :: Menu.Window).Open()
end

return InviteMenu

--!strict
-- Pop-up JOIN THE GROUP & LEAVE A LIKE! (exemplo aprovado: docs/exemplos/rewards-e-grupo.html). O TutorialClient chama
-- `tick` e ele abre uma vez por sessão para quem está parado (Logic/GroupPrompt). O XP quem dá é o servidor (GroupBoost).

local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GroupConfig = require(Shared.Config.GroupConfig)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local UiConfig = require(Shared.Config.UiConfig)
local GroupPrompt = require(Shared.Logic.GroupPrompt)
local Remotes = require(Shared.Remotes)

local Menu = require(script.Parent.Menu)
local Track = require(script.Parent.Parent.Track)
local WindowFx = require(script.Parent.WindowFx)

local GroupMenu = {}

local TITLE = "JOIN THE GROUP & LEAVE A LIKE!"
local YELLOW = Color3.fromHex("#FFD36E")
local W, H = 620, 404
local localPlayer = Players.LocalPlayer

local window: Menu.Window? = nil
local shown = false
local lastAct = os.clock()

-- texto que nunca passa da largura dada
local function text(parent: Instance, x: number, y: number, w: number, value: string, size: number, color: Color3?)
	local label = Menu.label(parent, x, y, value, size, "c", color)
	Menu.fitText(label, w + UiConfig.LabelInset * 2)
	return label
end

local function build(): Menu.Window
	local made = Menu.window(TITLE, MonetizationConfig.Icons.Rewards, {}, W, H, "purple")
	local root = made.Root
	local title = made.Header:FindFirstChild("Text") :: TextLabel
	title.TextColor3 = YELLOW
	title.TextXAlignment = Enum.TextXAlignment.Left
	Menu.fitText(title, W - 126 - 76 - 12)

	-- esquerda: o grupo e o pedido de like
	local logo = Menu.icon(root, `rbxthumb://type=GroupIcon&id={GroupConfig.Id}&w=150&h=150`, 161, 158, 104)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 18)
	round.Parent = logo
	local edge = Instance.new("UIStroke")
	edge.Thickness = 4
	edge.Parent = logo
	text(root, 161, 234, 240, GroupConfig.Name, 15)
	Menu.icon(root, MonetizationConfig.Icons.Like, 80, 314, 76)
	text(root, 204, 303, 156, "Leave a LIKE on", 15)
	text(root, 204, 327, 156, "the game page!", 15)

	-- direita: o prêmio e o botão
	local card = Menu.block(root, "windowRewardsTile", 298, 104, 290, 186, 18)
	WindowFx.rays(card, 145, 84, 168, YELLOW)
	Menu.icon(card, UiConfig.BuffHud.Icons.XpLow, 145, 84, 112).ZIndex = 3
	text(card, 145, 151, 250, `{GroupConfig.XpMult}x XP FOREVER`, 19, YELLOW)
	local tag = Menu.block(root, "gold", 338, 90, 210, 40, 12)
	tag.ZIndex = 3
	text(tag, 105, Menu.mid(40), 180, "GROUP REWARD", 14)

	local asking = false
	local join = Menu.button(root, "cyan", 298, 300, 290, 68, 16, function()
		if asking then
			return
		end
		asking = true
		local ok, status = pcall(function()
			return GroupService:PromptJoinAsync(GroupConfig.Id)
		end)
		asking = false
		Track.send("Offer", if ok then `Group {status.Name}` else "Group error")
		if
			ok and (status == Enum.GroupMembershipStatus.Joined or status == Enum.GroupMembershipStatus.AlreadyMember)
		then
			Remotes.event(Remotes.Names.Events.GroupJoined):FireServer()
			made.Close()
		end
	end)
	join.Name = "JoinGroup"
	text(join, 145, Menu.mid(68), 250, "JOIN GROUP", 20)
	WindowFx.card(join, 0)
	return made
end

-- still = segundos sem andar nem ganhar XP; free = jogando, sem tutorial, dica nem janela na frente.
function GroupMenu.tick(still: number, free: boolean)
	if not free then
		lastAct = os.clock()
		return
	end
	local mult = localPlayer:GetAttribute("GroupXp") :: number?
	if GroupPrompt.ready(GroupConfig.IdleSeconds, mult, shown, still, os.clock() - lastAct) then
		shown = true
		window = window or build();
		(window :: Menu.Window).Open()
	end
end

function GroupMenu.init()
	UserInputService.InputBegan:Connect(function(_, processed)
		if not processed then
			lastAct = os.clock()
		end
	end)
	local hp = (localPlayer:GetAttribute("Hp") :: number?) or 0
	localPlayer:GetAttributeChangedSignal("Hp"):Connect(function()
		local new = (localPlayer:GetAttribute("Hp") :: number?) or 0
		if new < hp then
			lastAct = os.clock()
		end
		hp = new
	end)
end

return GroupMenu

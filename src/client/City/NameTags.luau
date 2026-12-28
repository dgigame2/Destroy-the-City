--!strict
-- Name tag comprada (atributo "NameTag", posto pelo PerkService) em cima de cada tornado, e o chat dourado do VIP.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TornadoConfig = require(Shared.Config.TornadoConfig)
local COMBINED_TAG = require(Shared.Config.MonetizationConfig).CombinedBundleTag
local Tornado = require(Shared.Logic.Tornado)

local Style = require(script.Parent.Parent.Ui.Style)
local Options = require(script.Parent.Parent.Options)

local localPlayer = Players.LocalPlayer
local tcfg = TornadoConfig :: Tornado.Config

local COLORS: { [string]: { Color3 } } = {
	ROOKIE = { Color3.fromRGB(190, 255, 120), Color3.fromRGB(40, 190, 70) },
	SWEET = { Color3.fromRGB(255, 190, 230), Color3.fromRGB(80, 220, 255) },
	DRAGON = { Color3.fromRGB(255, 120, 255), Color3.fromRGB(110, 60, 255) },
	[COMBINED_TAG] = { Color3.fromRGB(255, 190, 230), Color3.fromRGB(147, 103, 255) },
	VIP = { Color3.fromRGB(255, 240, 150), Color3.fromRGB(255, 160, 0) },
}

type Tag = { Gui: BillboardGui, Label: TextLabel, Gradient: UIGradient }

local NameTags = {}
local tags: { [Player]: Tag } = {}

local function tagFor(player: Player): Tag
	local tag = tags[player]
	if tag then
		return tag
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "NameTag_" .. player.UserId
	gui.Size = UDim2.fromOffset(140, 22)
	-- o meu encosta no topo do tornado; o dos outros fica acima do nível/vida (PvpClient)
	gui.SizeOffset = Vector2.new(0, if player == localPlayer then 0.6 else 2.2)
	gui.ResetOnSpawn = false
	local label = Style.heavy("Tag", "", 18)
	label.Size = UDim2.fromScale(1, 1)
	label.Parent = gui
	local gradient = Instance.new("UIGradient")
	gradient.Parent = label
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	tag = { Gui = gui, Label = label, Gradient = gradient }
	tags[player] = tag
	return tag
end

local function update()
	local spin = (os.clock() * 0.6) % 1
	local show = Options.get().NameTags
	for _, player in Players:GetPlayers() do
		local text = player:GetAttribute("NameTag")
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if
			type(text) ~= "string"
			or text == ""
			or not show
			or (player == localPlayer and localPlayer:GetAttribute("TutorialHideName") == true)
		then
			local old = tags[player]
			if old then
				old.Gui.Enabled = false
			end
			continue
		end
		local tag = tagFor(player)
		if root == nil or not root:IsA("BasePart") then
			tag.Gui.Enabled = false
			continue
		end
		local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
		local form = tcfg.Forms[Tornado.form(tcfg, level)]
		tag.Gui.Enabled = true
		tag.Gui.Adornee = root
		local eye = (Workspace.CurrentCamera :: Camera).CFrame.Position - root.Position
		tag.Gui.StudsOffsetWorldSpace = Vector3.new(
			0,
			Tornado.tagHeight(
				Tornado.radius(tcfg, level) * form.Height - TornadoConfig.RootToGround,
				(player:GetAttribute("TornadoHalfWidth") :: number?) or 0,
				eye.Y,
				Vector2.new(eye.X, eye.Z).Magnitude
			),
			0
		)
		local colors = COLORS[text] or COLORS.VIP
		if tag.Label.Text ~= text then
			tag.Label.Text = text
			tag.Gui.Size = UDim2.fromOffset(if text == COMBINED_TAG then 190 else 140, 22)
			tag.Gradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, colors[1]),
				ColorSequenceKeypoint.new(0.5, colors[2]),
				ColorSequenceKeypoint.new(1, colors[1]),
			})
		end
		tag.Gradient.Offset = if text == "DRAGON" or text == COMBINED_TAG
			then Vector2.new(spin * 2 - 1, 0)
			else Vector2.zero
	end
end

function NameTags.init()
	Players.PlayerRemoving:Connect(function(player)
		local tag = tags[player]
		if tag then
			tag.Gui:Destroy()
			tags[player] = nil
		end
	end)
	RunService.RenderStepped:Connect(update)
	-- sugestões ao digitar "/": só para quem tem os comandos de teste (os do Roblox, como /e, seguem valendo digitados)
	local function suggest(command: Instance)
		if command:IsA("TextChatCommand") then
			command.AutocompleteVisible = Players.LocalPlayer:GetAttribute("DevCommands") == true
		end
	end
	local function suggestAll()
		for _, command in TextChatService:GetDescendants() do
			suggest(command)
		end
	end
	TextChatService.DescendantAdded:Connect(suggest)
	Players.LocalPlayer:GetAttributeChangedSignal("DevCommands"):Connect(suggestAll)
	suggestAll()
	TextChatService.OnIncomingMessage = function(message: TextChatMessage)
		local source = message.TextSource
		local sender = source and Players:GetPlayerByUserId(source.UserId)
		if sender and sender:GetAttribute("Vip") then
			local properties = Instance.new("TextChatMessageProperties")
			properties.PrefixText = `<font color="#FFC21A">[VIP] {message.PrefixText}</font>`
			return properties
		end
		return nil
	end
end

return NameTags

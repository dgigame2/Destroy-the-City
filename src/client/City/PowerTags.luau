--!strict
-- PODER em cima dos tornados dos OUTROS jogadores (o seu fica no HUD: City/BuffHud, 1ª ficha): espada + dano por segundo (Tornado.dps com nível e
-- rebirths, o mesmo número DAMAGE da tela NEW LEVEL), formatado curto ("1.2K"). Fica logo abaixo da etiqueta
-- "LV n" + vida do PvpClient. Ícone: UiConfig.PowerTag.Icon; vazio = espada desenhada com 3 blocos (placeholder).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TornadoConfig = require(Shared.Config.TornadoConfig)
local UiConfig = require(Shared.Config.UiConfig)
local LevelUp = require(Shared.Logic.LevelUp)
local Tornado = require(Shared.Logic.Tornado)

local Style = require(script.Parent.Parent.Ui.Style)

local look = UiConfig.PowerTag
local tcfg = TornadoConfig :: Tornado.Config
local localPlayer = Players.LocalPlayer
local STEEL = Color3.fromRGB(225, 235, 245)
local GOLD = Color3.fromRGB(255, 200, 60)

type Tag = { Gui: BillboardGui, Label: TextLabel }

local PowerTags = {}
local tags: { [Player]: Tag } = {}

local function block(parent: Instance, w: number, h: number, x: number, y: number, color: Color3)
	local part = Instance.new("Frame")
	part.AnchorPoint = Vector2.new(0.5, 0.5)
	part.Position = UDim2.new(0.5, x, 0.5, y)
	part.Size = UDim2.fromOffset(w, h)
	part.BackgroundColor3 = color
	part.BorderSizePixel = 0
	local line = Instance.new("UIStroke")
	line.Thickness = 1.5
	line.Parent = part
	part.Parent = parent
end

-- espada inclinada (lâmina, guarda, cabo) dentro de um quadrado de `size` px (também usada pelo BuffHud)
function PowerTags.sword(parent: Instance, size: number): GuiObject
	if look.Icon ~= "" then
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Image = look.Icon
		image.ScaleType = Enum.ScaleType.Fit
		image.Size = UDim2.fromOffset(size, size)
		image.Parent = parent
		return image
	end
	local box = Instance.new("Frame")
	box.BackgroundTransparency = 1
	box.Size = UDim2.fromOffset(size, size)
	box.Rotation = 45
	box.Parent = parent
	block(box, 4, size * 0.62, 0, -size * 0.12, STEEL) -- lâmina
	block(box, size * 0.5, 4, 0, size * 0.2, GOLD) -- guarda
	block(box, 4, size * 0.22, 0, size * 0.34, GOLD) -- cabo
	return box
end

local function tagFor(player: Player): Tag
	local tag = tags[player]
	if tag then
		return tag
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "PowerTag_" .. player.UserId
	gui.Size = UDim2.fromOffset(look.W, look.H)
	gui.SizeOffset = Vector2.new(0, -look.Below)
	gui.MaxDistance = look.MaxDistance
	gui.AlwaysOnTop = false
	gui.ResetOnSpawn = false
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromScale(1, 1)
	row.Parent = gui
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, 4)
	list.Parent = row
	PowerTags.sword(row, look.H)
	local label = Style.heavy("Power", "", look.H - 4)
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.fromOffset(0, look.H)
	label.TextColor3 = GOLD
	label.LayoutOrder = 2
	label.Parent = row
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	tag = { Gui = gui, Label = label }
	tags[player] = tag
	return tag
end

-- "1.2K": dano por segundo do jogador (nível + rebirths)
function PowerTags.text(player: Player): string
	local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
	local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
	return LevelUp.format(Tornado.dps(tcfg, level, rebirths))
end

local function update()
	for _, player in Players:GetPlayers() do
		if player == localPlayer then
			continue
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root == nil or not root:IsA("BasePart") then
			local old = tags[player]
			if old then
				old.Gui.Enabled = false
			end
			continue
		end
		local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
		local form = tcfg.Forms[Tornado.form(tcfg, level)]
		local tag = tagFor(player)
		tag.Gui.Enabled = true
		tag.Gui.Adornee = root
		-- mesmo ponto da etiqueta de nível (topo do tornado); SizeOffset joga a ficha para baixo dela
		tag.Gui.StudsOffsetWorldSpace =
			Vector3.new(0, Tornado.radius(tcfg, level) * (form.Height + form.Crown / 2) + TornadoConfig.RootToGround, 0)
		tag.Label.Text = PowerTags.text(player)
	end
end

function PowerTags.init()
	Players.PlayerRemoving:Connect(function(player)
		local tag = tags[player]
		if tag then
			tag.Gui:Destroy()
			tags[player] = nil
		end
	end)
	task.spawn(function()
		while true do
			update()
			task.wait(look.Every)
		end
	end)
end

return PowerTags

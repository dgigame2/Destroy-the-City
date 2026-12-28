--!strict
-- Linha com interruptor de bolinha (mesma ideia do SPRINT): "TÍTULO  texto  (o)". Usada pelo AUTO OPEN das caixas.
-- Set(ligado, texto, destaque): ligado = bloco ciano e bolinha à direita. Clique: Hit.Activated.

local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local cfg = require(ReplicatedStorage:WaitForChild("Shared").Config.CrateStripConfig)

local Style = require(script.Parent.Style)
local Motion = require(script.Parent.Motion)

local PassSwitch = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

export type Switch = { Root: Frame, Hit: TextButton, Set: (on: boolean, text: string, hot: boolean?) -> () }

-- theme: cor da linha nos dois estados (oferta que precisa se destacar); nil = azul escuro/ciano
function PassSwitch.new(parent: Instance, title: string, z: number, theme: string?): Switch
	local a = cfg.Auto
	local root = Instance.new("Frame")
	root.Name = "AutoOpen"
	root.BackgroundTransparency = 1
	root.ZIndex = z
	root.Parent = parent
	local off = Style.block("Off", theme or "windowObjectsTile", UDim2.fromScale(1, 1), z, 12, false)
	off.Parent = root
	local on = Style.block("On", theme or "cyan", UDim2.fromScale(1, 1), z, 12, false)
	on.Parent = root

	local name = Style.heavy("Title", title, a.TextSize)
	name.AnchorPoint = Vector2.new(0, 0.5)
	name.Position = UDim2.new(0, 10, 0.5, -3) -- -3: centro da face (a faixa de baixo tira 5, a borda 7)
	name.Size = UDim2.new(1, -(a.SwitchW + 22), 1, -18) -- só a face -- o rótulo usa tudo até o interruptor: nunca passa por baixo dele
	name.TextScaled = true
	Style.capText(name, a.TextSize, 8)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.ZIndex = z + 2
	name.Parent = root
	local sub = Style.heavy("Sub", "", a.SubSize)
	sub.AnchorPoint = Vector2.new(1, 0.5)
	sub.Position = UDim2.new(1, -(a.SwitchW + 16), 0.5, -3)
	sub.Size = UDim2.new(0.5, -(a.SwitchW + 16), 0, a.SubSize + 4)
	sub.TextXAlignment = Enum.TextXAlignment.Right
	sub.ZIndex = z + 2
	sub.Visible = false -- o estado já aparece na cor da barra e na bolinha; o texto só tomava o lugar do rótulo
	sub.Parent = root

	local track = Instance.new("Frame")
	track.Name = "Track"
	track.AnchorPoint = Vector2.new(1, 0.5)
	track.Position = UDim2.new(1, -8, 0.5, -3)
	track.Size = UDim2.fromOffset(a.SwitchW, a.SwitchH)
	track.ZIndex = z + 2
	track.Parent = root
	local trackCorner = Instance.new("UICorner")
	trackCorner.CornerRadius = UDim.new(0.5, 0)
	trackCorner.Parent = track
	local knob = Instance.new("Frame")
	knob.Name = "Knob"
	knob.AnchorPoint = Vector2.new(0, 0.5)
	knob.BackgroundColor3 = rgb(cfg.Knob)
	knob.Size = UDim2.fromOffset(a.KnobSize, a.KnobSize)
	knob.ZIndex = z + 3
	knob.Parent = track
	local knobCorner = Instance.new("UICorner")
	knobCorner.CornerRadius = UDim.new(0.5, 0)
	knobCorner.Parent = knob
	local inset = (a.SwitchH - a.KnobSize) / 2

	local hit = Instance.new("TextButton")
	hit.Name = "Hit"
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.Size = UDim2.fromScale(1, 1)
	hit.ZIndex = z + 5
	hit.Parent = root
	Motion.button(hit, root)

	local first = true
	local function set(isOn: boolean, text: string, hot: boolean?)
		on.Visible = isOn
		off.Visible = not isOn
		track.BackgroundColor3 = rgb(if isOn then cfg.OnTrack else cfg.OffTrack)
		sub.Text = text
		sub.TextColor3 = if hot then rgb(cfg.Yellow) else Color3.new(1, 1, 1)
		local goal = UDim2.fromOffset(if isOn then a.SwitchW - a.KnobSize - inset else inset, a.SwitchH / 2)
		if first or GuiService.ReducedMotionEnabled then
			knob.Position = goal
		else
			TweenService:Create(knob, TweenInfo.new(0.14, Enum.EasingStyle.Quad), { Position = goal }):Play()
		end
		first = false
	end
	set(false, "", false)
	return { Root = root, Hit = hit, Set = set }
end

return PassSwitch

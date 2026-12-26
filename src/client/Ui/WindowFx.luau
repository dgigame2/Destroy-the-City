--!strict
-- O movimento da SHOP nas outras janelas: abrir/fechar e cabeçalho (ShopFx.stage), cartões em sequência, reflexo
-- recortado, brilhos no cabeçalho e rajada de resgate. Só decoração.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local S = require(Shared.Config.ShopFxConfig)
local C = require(Shared.Config.WindowFxConfig)
local UiMotion = require(Shared.Logic.UiMotion)
local QualityTier = require(script.Parent.Parent.City.QualityTier)
local ShopFx = require(script.Parent.ShopFx)

local WindowFx = {}
local WHITE = Color3.new(1, 1, 1)
local TAG = "FxCard"
local random = Random.new()

type Live = { Target: GuiObject, Tweens: { Tween }, Reset: () -> (), On: boolean, Hidden: GuiObject? }
local lives: { Live } = {}
local polling = false

local function low(): boolean
	return QualityTier.current().Name == "Low"
end

-- visível de verdade: ancestrais ligados e dentro do recorte (rolagem/painel)
-- segundo valor = o ancestral escondido que decidiu (perf: enquanto ele seguir escondido, nem refaz a conta)
local function seen(target: GuiObject): (boolean, GuiObject?)
	local at, size = target.AbsolutePosition, target.AbsoluteSize
	local node: Instance? = target
	while node and node:IsA("GuiObject") do
		if not node.Visible then
			return false, node
		end
		if node ~= target and (node:IsA("ScrollingFrame") or node.ClipsDescendants) then
			local from, span = node.AbsolutePosition, node.AbsoluteSize
			if
				at.Y + size.Y <= from.Y
				or at.Y >= from.Y + span.Y
				or at.X + size.X <= from.X
				or at.X >= from.X + span.X
			then
				return false
			end
		end
		node = node.Parent
	end
	return node ~= nil and node:IsA("ScreenGui") and node.Enabled
end

-- shortcut: um laço que consulta a cada Poll, em vez de sinais por cartão; trocar se passar de centenas de cartões
local function poll()
	while #lives > 0 do
		local still = GuiService.ReducedMotionEnabled or low()
		for i = #lives, 1, -1 do
			local live = lives[i]
			local gone = live.Target.Parent == nil
			local on = false
			local hidden = live.Hidden
			if not gone and not still and not (hidden and hidden.Parent and not hidden.Visible) then
				on, live.Hidden = seen(live.Target)
			end
			if on ~= live.On then
				live.On = on
				for _, tween in live.Tweens do
					if on then
						tween:Play()
					else
						tween:Cancel()
					end
				end
				if not on then
					live.Reset()
				end
			end
			if gone then
				table.remove(lives, i)
			end
		end
		task.wait(C.Poll)
	end
	polling = false
end

local function watch(target: GuiObject, tweens: { Tween }, reset: () -> ())
	table.insert(lives, { Target = target, Tweens = tweens, Reset = reset, On = false })
	if not polling then
		polling = true
		task.defer(poll)
	end
end

local function round(target: GuiObject, radius: UDim)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = target
end

-- Cartão/botão pintado: entra em sequência (WindowFx.enter), ganha reflexo defasado e, com `icon`, balanço do ícone.
function WindowFx.card(card: GuiObject, index: number, icon: GuiObject?)
	card:SetAttribute(TAG, true)
	local size = card.Size
	if card.AnchorPoint == Vector2.zero and size.X.Scale == 0 and size.Y.Scale == 0 then -- escala a partir do meio
		card.AnchorPoint = Vector2.new(0.5, 0.5)
		card.Position += UDim2.fromOffset(size.X.Offset / 2, size.Y.Offset / 2)
	end
	local front = card:FindFirstChild("Face") or card
	local skin = front:FindFirstChild("Skin")
	local corner = skin and skin:FindFirstChildOfClass("UICorner")
	local shine = Instance.new("Frame")
	shine.Name = "Gloss"
	shine.BorderSizePixel = 0
	shine.BackgroundColor3 = WHITE
	shine.Position = UDim2.fromOffset(7, 7) -- a face pintada (contorno + borda e a faixa de profundidade)
	shine.Size = UDim2.new(1, -14, 1, -19)
	shine.ZIndex = 1
	shine.Visible = false
	round(shine, UDim.new(0, math.max((if corner then corner.CornerRadius.Offset else 14) - 7, 2)))
	local band = Instance.new("UIGradient")
	band.Rotation = S.Back.Angle
	local clear = S.Back.GlossClear
	band.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.4, 1),
		NumberSequenceKeypoint.new(0.5, clear),
		NumberSequenceKeypoint.new(0.6, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	band.Offset = Vector2.new(-1, 0)
	band.Parent = shine
	shine.Parent = front
	local rest = S.Back.GlossRest + C.Rest + (index % S.Phase.Steps) * S.Phase.Delay * 3
	local sweep = TweenService:Create(
		band,
		TweenInfo.new(S.Back.Gloss, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, false, rest),
		{ Offset = Vector2.new(1, 0) }
	)
	local tweens = { sweep }
	if icon then
		local time = C.TurnTime * (1 + (index % S.Phase.Steps) * S.Phase.Speed)
		icon.Rotation = -C.Turn
		table.insert(
			tweens,
			TweenService:Create(
				icon,
				TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Rotation = C.Turn }
			)
		)
		icon.Rotation = 0
	end
	-- o reflexo só existe enquanto anda
	sweep:GetPropertyChangedSignal("PlaybackState"):Connect(function()
		shine.Visible = sweep.PlaybackState ~= Enum.PlaybackState.Cancelled
	end)
	watch(card, tweens, function()
		band.Offset = Vector2.new(-1, 0)
		shine.Visible = false
		if icon then
			icon.Rotation = 0
		end
	end)
end

-- Cartões em sequência: só os que estão na tela.
function WindowFx.enter(root: GuiObject, delay: number?)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local list: { GuiObject } = {}
	for _, item in root:GetDescendants() do
		if item:IsA("GuiObject") and item:GetAttribute(TAG) and seen(item) then
			table.insert(list, item)
		end
	end
	table.sort(list, function(a, b)
		local p, q = a.AbsolutePosition, b.AbsolutePosition
		return if p.Y == q.Y then p.X < q.X else p.Y < q.Y
	end)
	for i, item in list do
		local scale = item:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		scale.Parent = item
		scale.Scale = C.From
		local wait = (delay or 0) + UiMotion.delay(i, #list, C.Stagger, C.Cascade)
		TweenService:Create(
			scale,
			TweenInfo.new(S.Panel.PieceTime, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, wait),
			{ Scale = 1 }
		):Play()
	end
end

local function glints(header: GuiObject)
	local clip = Instance.new("Frame")
	clip.Name = "Glints"
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	clip.Position = UDim2.fromOffset(9, 9)
	clip.Size = UDim2.new(1, -18, 1, -23)
	clip.ZIndex = 1
	clip.Parent = header
	local tweens: { Tween } = {}
	local bits: { Frame } = {}
	for i = 1, C.Glints do
		local bit = Instance.new("Frame")
		bit.AnchorPoint = Vector2.new(0.5, 0.5)
		bit.Position = UDim2.fromScale((i - 0.5) / C.Glints, if i % 2 == 0 then 0.28 else 0.72)
		bit.Size = UDim2.new()
		bit.Rotation = 45
		bit.BorderSizePixel = 0
		bit.BackgroundColor3 = WHITE
		bit.Parent = clip
		table.insert(bits, bit)
		table.insert(
			tweens,
			TweenService:Create(
				bit,
				TweenInfo.new(C.GlintTime, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, i * 0.45),
				{ Size = UDim2.fromOffset(C.GlintSize, C.GlintSize) }
			)
		)
	end
	watch(header, tweens, function()
		for _, bit in bits do
			bit.Size = UDim2.new()
		end
	end)
end

export type Parts = {
	Root: GuiObject,
	Header: GuiObject,
	Icon: GuiObject,
	Tabs: { GuiButton },
	Close: GuiObject,
}

-- Como o ShopFx.stage: o look vai no Motion.panel; attach recebe as peças. inset = quanto a moldura fica para dentro.
function WindowFx.stage()
	local look, attachShop = ShopFx.stage()
	local show = look.OnShow
	local window: GuiObject? = nil
	look.OnShow = function(fresh: boolean)
		show(fresh)
		if fresh and window then
			local root = window
			task.defer(WindowFx.enter, root, C.Delay)
		end
	end
	local function attach(parts: Parts, inset: number?)
		local root = parts.Root
		window = root
		local pane = Instance.new("Frame") -- os cartões entram um a um: o painel em si não escala
		pane.Name = "FxPane"
		pane.BackgroundTransparency = 1
		pane.Size = UDim2.new()
		pane.Parent = root
		local parent = root.Parent :: Instance
		local before = parent:GetChildren()
		attachShop({
			Root = root,
			Header = parts.Header,
			Icon = parts.Icon,
			Tabs = parts.Tabs,
			Close = parts.Close,
			Pane = pane,
		})
		for _, child in parent:GetChildren() do
			if child.Name == "ShopDim" and not table.find(before, child) then
				root.AncestryChanged:Connect(function() -- o Menu.focus muda a janela de ScreenGui
					child.Parent = root.Parent
				end)
			end
		end
		local rim = root:FindFirstChild("RimSweep")
		if inset and rim and rim:IsA("GuiObject") then
			rim.Position = UDim2.fromOffset(inset + 3, inset + 3)
			rim.Size = UDim2.new(1, -2 * inset - 6, 1, -2 * inset - 6)
		end
		glints(parts.Header)
	end
	return look, attach
end

-- Raios atrás de um prêmio (centro x, y). Devolve o conjunto, para quem quiser girar.
function WindowFx.rays(parent: Instance, x: number, y: number, reach: number, color: Color3): Frame
	local holder = Instance.new("Frame")
	holder.Name = "Rays"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromOffset(x, y)
	holder.Size = UDim2.fromOffset(reach, reach)
	for i = 0, 5 do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.new(0, 18, 1, 0)
		ray.Rotation = i * 30
		ray.BorderSizePixel = 0
		ray.BackgroundColor3 = color
		local fade = Instance.new("UIGradient")
		fade.Rotation = 90
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.6),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = ray
		ray.Parent = holder
	end
	holder.Parent = parent
	return holder
end

local free: { Frame } = {}

-- Rajada em volta de `target`: só depois de o servidor confirmar (resgate, equipar).
function WindowFx.burst(target: GuiObject)
	local gui = target:FindFirstAncestorWhichIsA("ScreenGui")
	if not gui or GuiService.ReducedMotionEnabled or not seen(target) then
		return
	end
	local N = S.Particles
	local center = target.AbsolutePosition + target.AbsoluteSize / 2 - gui.AbsolutePosition
	local count = if low() then C.Burst // 2 else C.Burst
	for i = 1, count do
		local bit = table.remove(free)
		if not bit or not pcall(function()
			(bit :: Frame).Parent = gui
		end) then -- a ScreenGui antiga levou a peça junto
			bit = Instance.new("Frame")
			bit.BorderSizePixel = 0
			bit.AnchorPoint = Vector2.new(0.5, 0.5)
			round(bit, UDim.new(0, 2))
			bit.ZIndex = 100
			bit.Parent = gui
		end
		local piece = bit :: Frame
		local angle = (i + random:NextNumber(-0.3, 0.3)) / count * math.pi * 2
		local reach = random:NextNumber(N.Near, N.Far)
		local side = N.Glint * random:NextNumber(1.2, 2)
		piece.BackgroundColor3 = if i % 2 == 0 then WHITE else Color3.fromHex(N.Gold)
		piece.Position = UDim2.fromOffset(center.X, center.Y)
		piece.Size = UDim2.fromOffset(side, side)
		piece.Rotation = 45
		piece.Visible = true
		local tween = TweenService:Create(piece, TweenInfo.new(N.BurstLife, Enum.EasingStyle.Quad), {
			Position = UDim2.fromOffset(center.X + math.cos(angle) * reach, center.Y + math.sin(angle) * reach * 0.7),
			Size = UDim2.new(),
			Rotation = 45 + random:NextNumber(-240, 240),
		})
		tween.Completed:Once(function()
			piece.Visible = false
			table.insert(free, piece)
		end)
		tween:Play()
	end
end

return WindowFx

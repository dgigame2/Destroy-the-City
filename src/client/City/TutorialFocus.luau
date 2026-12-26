--!strict
-- FOCO do tutorial: quando pede um clique no HUD, um anel no alvo e uma seta grande que quica apontando para ele, com o
-- texto. Escurece BEM de leve o resto (4 faixas em volta do alvo, sem desfoque). Nada pega toque: clique e analógico funcionam.
-- Nunca prende: some se o alvo sumir, se o TutorialClient mandar nil (menu aberto) ou depois de Focus.Timeout s no
-- mesmo alvo (aí aquela chave não foca mais). Contas em Logic/Tutorial (focusHole, focusArrow).

local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Tutorial = require(Shared.Logic.Tutorial)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local SvgIcons = require(script.Parent.Parent.Ui.SvgIcons)
local OfferFx = require(script.Parent.Parent.Ui.OfferFx)

local TutorialFocus = {}

local F = TutorialConfig.Focus
local GOLD = Color3.fromRGB(F.Color[1], F.Color[2], F.Color[3])
local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)

local function passive(o: GuiObject)
	o.Active = false
	o.Interactable = false
end

-- O alvo está de fato na tela (ScreenGui ligada, ele e todos os pais visíveis, tamanho > 0)?
local function onScreen(target: GuiObject, playerGui: Instance): boolean
	if not target:IsDescendantOf(playerGui) or target.AbsoluteSize.X < 1 or target.AbsoluteSize.Y < 1 then
		return false
	end
	local node: Instance? = target
	while node and node ~= playerGui do
		if node:IsA("GuiObject") and not node.Visible then
			return false
		end
		if node:IsA("ScreenGui") and not node.Enabled then
			return false
		end
		node = node.Parent
	end
	return true
end

-- Devolve update(key, target, text): chamar a cada passo da lógica. key nil (ou alvo nil/escondido) = sem foco.
-- update devolve true se o foco está na tela (o TutorialClient esconde o próprio banner para não repetir o texto).
-- name/order/timeout: outro foco por cima das janelas (RebirthGuide); com timeout, a chave volta a valer quando o
-- jogador passa por outro passo. text "" ou lightweight = só anel e seta, sem escurecer.
function TutorialFocus.new(
	playerGui: Instance,
	name: string?,
	order: number?,
	timeout: number?,
	lightweight: boolean?
): (string?, GuiObject?, string) -> boolean
	local gui = Instance.new("ScreenGui")
	gui.Name = name or "TutorialFocus"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = order or F.DisplayOrder
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.Enabled = false
	gui.Parent = playerGui

	local shades: { Frame } = {}
	for i = 1, 4 do
		local f = Instance.new("Frame")
		f.Name = "Shade" .. i
		f.BorderSizePixel = 0
		f.BackgroundColor3 = Color3.new(0, 0, 0)
		f.BackgroundTransparency = F.Dim
		passive(f)
		f.Parent = gui
		shades[i] = f
	end
	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.BackgroundTransparency = 1
	passive(ring)
	local ringCorner = Instance.new("UICorner")
	ringCorner.CornerRadius = UDim.new(0, 14)
	ringCorner.Parent = ring
	local ringStroke = Instance.new("UIStroke")
	ringStroke.Thickness = 4
	ringStroke.Color = GOLD
	ringStroke.Parent = ring
	ring.Parent = gui

	local arrowGlyph = Instance.new("TextLabel")
	arrowGlyph.Name = "Arrow"
	arrowGlyph.BackgroundTransparency = 1
	arrowGlyph.AnchorPoint = Vector2.new(0.5, 0.5)
	arrowGlyph.Text = "\u{25BC}"
	arrowGlyph.TextScaled = true
	arrowGlyph.TextColor3 = GOLD
	arrowGlyph.FontFace = FONT
	passive(arrowGlyph)
	local arrowStroke = Instance.new("UIStroke")
	arrowStroke.Thickness = 4
	arrowStroke.Parent = arrowGlyph
	local arrow = SvgIcons.arrow(gui, arrowGlyph, 180, nil, "GuideArrow")

	local caption = Instance.new("TextLabel")
	caption.Name = "Caption"
	caption.AnchorPoint = Vector2.new(0.5, 0.5)
	caption.BackgroundColor3 = Color3.fromRGB(20, 22, 40)
	caption.BackgroundTransparency = 0.15
	caption.TextScaled = true
	caption.TextColor3 = GOLD
	caption.FontFace = FONT
	passive(caption)
	local capCorner = Instance.new("UICorner")
	capCorner.CornerRadius = UDim.new(0.5, 0)
	capCorner.Parent = caption
	local capPad = Instance.new("UIPadding")
	capPad.PaddingLeft = UDim.new(0.05, 0)
	capPad.PaddingRight = UDim.new(0.05, 0)
	capPad.PaddingTop = UDim.new(0.12, 0)
	capPad.PaddingBottom = UDim.new(0.12, 0)
	capPad.Parent = caption
	local capStroke = Instance.new("UIStroke")
	capStroke.Thickness = 3
	capStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	capStroke.Parent = caption
	caption.Parent = gui

	local key: string? = nil
	local target: GuiObject? = nil
	local since = 0
	local expired: { [string]: boolean } = {}
	local arrowAt, arrowRot = Vector2.zero, 0

	local function show()
		ring.Visible = true
		arrow.Visible = true
		gui.Enabled = true
	end

	local function hide()
		key, target = nil, nil
		-- A janela pode restaurar Enabled depois de o foco expirar. Nada antigo deve reaparecer.
		gui.Enabled = false
		ring.Visible = false
		arrow.Visible = false
		caption.Visible = false
		for _, f in shades do
			f.Visible = false
		end
	end

	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if key == nil and gui.Enabled then
			gui.Enabled = false
		end
	end)

	local function layout()
		local t = target
		if t == nil then
			return
		end
		local view = gui.AbsoluteSize
		local origin = gui.AbsolutePosition
		local k = math.clamp(view.Y / 720, F.MinScale, F.MaxScale)
		local p = t.AbsolutePosition - origin
		local hole = Tutorial.focusHole(view.X, view.Y, p.X, p.Y, t.AbsoluteSize.X, t.AbsoluteSize.Y, F.Pad)
		ring.Position = UDim2.fromOffset(hole.X, hole.Y)
		ring.Size = UDim2.fromOffset(hole.W, hole.H)
		-- faixas em cima, embaixo, à esquerda e à direita do buraco
		local right, bottom = hole.X + hole.W, hole.Y + hole.H
		local rects = {
			{ 0, 0, view.X, hole.Y },
			{ 0, bottom, view.X, view.Y - bottom },
			{ 0, hole.Y, hole.X, hole.H },
			{ right, hole.Y, view.X - right, hole.H },
		}
		for i, r in rects do
			shades[i].Position = UDim2.fromOffset(r[1], r[2])
			shades[i].Size = UDim2.fromOffset(r[3], r[4])
		end
		local _, breaks = string.gsub(caption.Text, "\n", "")
		local size, capW = F.Arrow * k, math.min(F.CaptionW * k, view.X - F.Gap * 2)
		local capH = F.CaptionH * k * (1 + breaks * F.CaptionLine)
		local ax, ay, rot, cx, cy =
			Tutorial.focusArrow(view.X, view.Y, hole, size, capW, capH, F.Gap, caption.Text == "")
		arrowAt, arrowRot = Vector2.new(ax, ay), rot
		arrow.Size = UDim2.fromOffset(size, size)
		arrow.Rotation = rot
		caption.Position = UDim2.fromOffset(cx, cy)
		caption.Size = UDim2.fromOffset(capW, capH)
	end

	RunService.RenderStepped:Connect(function()
		if target == nil then
			return
		end
		layout()
		-- seta vai e volta na direção para onde aponta (0 = para baixo)
		local bob = if GuiService.ReducedMotionEnabled then 0 else math.abs(math.sin(os.clock() * F.BobSpeed)) * F.Bob
		local a = math.rad(arrowRot)
		local dir = Vector2.new(-math.sin(a), math.cos(a))
		local at = arrowAt - dir * bob
		arrow.Position = UDim2.fromOffset(at.X, at.Y)
	end)

	return function(newKey: string?, newTarget: GuiObject?, text: string): boolean
		if timeout and newKey and not expired[newKey] then
			table.clear(expired)
		end
		if newKey == nil or newTarget == nil or expired[newKey] or not onScreen(newTarget, playerGui) then
			if key then
				hide()
			end
			return false
		end
		if newKey ~= key then
			local was = key
			key, since = newKey, os.clock()
			OfferFx.enter(caption)
			if was == nil then
				show()
			end
		end
		if os.clock() - since > (timeout or F.Timeout) then
			expired[newKey] = true
			hide()
			return false
		end
		target = newTarget
		caption.Text = text
		caption.Visible = text ~= ""
		for _, f in shades do
			f.Visible = not lightweight and text ~= ""
		end
		layout()
		return true
	end
end

return TutorialFocus

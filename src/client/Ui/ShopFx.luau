--!strict
-- Movimento da SHOP: abrir/fechar a janela (stage) e os cartões vivos (card). Só decoração: nada aqui cobra,
-- entrega ou decide compra. Quem liga e desliga o cartão é o ShopMotion (janela visível, cartão na tela, ReducedMotion).
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local UiConfig = require(Shared.Config.UiConfig)
local C = require(Shared.Config.ShopFxConfig)
local QualityTier = require(script.Parent.Parent.City.QualityTier)

local ShopFx = {}
local WHITE = Color3.new(1, 1, 1)
local CENTER = Vector2.new(0.5, 0.5)
local random = Random.new()

export type Buying = "idle" | "prompt" | "paid"
export type Card = {
	Start: () -> (),
	Stop: () -> (),
	Opened: () -> (), -- rajada de abertura (se o cartão estiver na tela)
	SetState: (Buying) -> (),
	Celebrate: () -> (), -- só com a posse confirmada pelo servidor
}

local function round(target: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = target
end

local function cover(parent: GuiObject, name: string, z: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(1, 1)
	frame.ZIndex = z
	frame.Parent = parent
	return frame
end

-- Mesma área da "Face" pintada pelo Style (contorno 4 + borda 3 em volta e a faixa de profundidade embaixo).
local function face(parent: GuiObject, name: string, z: number, radius: number, extra: number): Frame
	local edge = 7 + extra
	local frame = cover(parent, name, z)
	frame.Position = UDim2.fromOffset(edge, edge)
	frame.Size = UDim2.new(1, -edge * 2, 1, -edge * 2 - 5)
	round(frame, radius)
	return frame
end

local function band(clear: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.34, 1),
		NumberSequenceKeypoint.new(0.345, clear),
		NumberSequenceKeypoint.new(0.46, clear),
		NumberSequenceKeypoint.new(0.465, 1),
		NumberSequenceKeypoint.new(0.52, 1),
		NumberSequenceKeypoint.new(0.525, clear),
		NumberSequenceKeypoint.new(0.56, clear),
		NumberSequenceKeypoint.new(0.565, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
end

type Loop = { Tween: Tween, Reset: () -> () }

local function loop(target: Instance, info: TweenInfo, from: { [string]: any }, to: { [string]: any }): Loop
	local function reset()
		for key, value in from do
			(target :: any)[key] = value
		end
	end
	reset()
	return { Tween = TweenService:Create(target, info, to), Reset = reset }
end

local function sweep(target: Instance, time: number, rest: number): Loop
	local info = TweenInfo.new(time, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, false, rest)
	return loop(target, info, { Offset = Vector2.new(-1, 0) }, { Offset = Vector2.new(1, 0) })
end

local function gloss(target: Frame, clear: number, time: number, rest: number): Loop
	target.BackgroundTransparency = 0
	target.BackgroundColor3 = WHITE
	local g = Instance.new("UIGradient")
	g.Rotation = C.Back.Angle
	g.Transparency = band(clear)
	g.Parent = target
	return sweep(g, time, rest)
end

-- As texturas paradas da pintura saem: nunca duas ao mesmo tempo.
local function hideStuds(painted: GuiObject)
	local skin = painted:FindFirstChild("Skin") -- só a pintura deste bloco, não a dos blocos de dentro
	local studs = skin and skin:FindFirstChild("Studs", true)
	if studs and studs:IsA("ImageLabel") then
		studs.ImageTransparency = 1
	end
end

-- O recorte do Roblox é reto; a folga extra mantém a textura dentro dos cantos redondos.
local function window(parent: GuiObject, extra: number): Frame
	local clip = face(parent, "Pattern", 1, 0, extra)
	clip.ClipsDescendants = true
	return clip
end

local function linear(time: number): TweenInfo
	return TweenInfo.new(time, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1)
end

local function breathe(time: number): TweenInfo
	return TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
end

-- ===== janela =====

export type StageParts = {
	Root: GuiObject,
	Header: GuiObject,
	Icon: GuiObject,
	Tabs: { GuiButton },
	Close: GuiObject,
	Pane: GuiObject,
	Plain: boolean?, -- título sem caixa: nada de studs nem brilho nele
}

-- Devolve o que o Motion.panel chama ao abrir/fechar e a função que recebe as peças quando a janela está montada.
function ShopFx.stage()
	local P, H = C.Panel, C.Header
	local onShow: (boolean) -> () = function() end
	local onHide: () -> () = function() end
	local look = {
		Open = P.Open,
		Close = P.Close,
		From = P.From,
		To = P.To,
		OnShow = function(fresh: boolean)
			onShow(fresh)
		end,
		OnHide = function()
			onHide()
		end,
	}

	local function attach(parts: StageParts)
		local root = parts.Root
		local dim = Instance.new("Frame")
		dim.Name = "ShopDim"
		dim.BackgroundColor3 = Color3.new(0, 0, 0)
		dim.BackgroundTransparency = 1
		dim.BorderSizePixel = 0
		dim.Position = UDim2.fromOffset(-200, -200) -- passa da barra do Roblox e das bordas seguras
		dim.Size = UDim2.new(1, 400, 1, 400)
		dim.ZIndex = 0
		dim.Visible = false
		dim.Parent = root.Parent

		local rim = cover(root, "RimSweep", 9)
		rim.Position = UDim2.fromOffset(3, 3)
		rim.Size = UDim2.new(1, -6, 1, -6)
		rim.Visible = false
		round(rim, P.RimRadius)
		local line = Instance.new("UIStroke")
		line.Color = WHITE
		line.Thickness = P.RimWidth
		line.Parent = rim
		local shine = Instance.new("UIGradient")
		shine.Rotation = C.Back.Angle
		shine.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 1),
			NumberSequenceKeypoint.new(0.5, 0.05),
			NumberSequenceKeypoint.new(0.7, 1),
			NumberSequenceKeypoint.new(1, 1),
		})
		shine.Parent = line

		-- os botões já têm a escala do Motion.button: reaproveita, nunca duas no mesmo objeto
		local function scaleOf(target: GuiObject): UIScale
			local found = target:FindFirstChildOfClass("UIScale")
			if found then
				return found
			end
			local scale = Instance.new("UIScale")
			scale.Parent = target
			return scale
		end
		local pane = parts.Pane
		pane.AnchorPoint = CENTER
		pane.Position += UDim2.fromOffset(pane.Size.X.Offset / 2, pane.Size.Y.Offset / 2)
		local paneScale = scaleOf(pane)
		local pieces = { scaleOf(parts.Header) }
		for _, tab in parts.Tabs do
			table.insert(pieces, scaleOf(tab))
		end
		table.insert(pieces, scaleOf(parts.Close))

		-- Um movimento novo cancela os antigos (inclusive os que ainda esperam a vez) e parte do estado atual.
		local moves: { Tween } = {}
		local function clear()
			for _, tween in moves do
				tween:Cancel()
			end
			table.clear(moves)
		end
		local function move(target: Instance, info: TweenInfo, goal: { [string]: any })
			local tween = TweenService:Create(target, info, goal)
			table.insert(moves, tween)
			tween:Play()
		end
		local function settle()
			clear()
			for _, piece in pieces do
				piece.Scale = 1
			end
			paneScale.Scale = 1
			parts.Close.Rotation = 0
			rim.Visible = false
		end
		onShow = function(fresh)
			clear()
			dim.Visible = true
			if GuiService.ReducedMotionEnabled then
				settle()
				dim.BackgroundTransparency = P.Dim
				return
			end
			for i, piece in pieces do
				if fresh then
					piece.Scale = P.PieceFrom
				end
				local wait = if fresh then (i - 1) * P.Stagger else 0
				move(
					piece,
					TweenInfo.new(P.PieceTime, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, wait),
					{ Scale = 1 }
				)
			end
			if fresh then
				paneScale.Scale = P.PaneFrom
			end
			move(
				paneScale,
				TweenInfo.new(
					P.Open - P.PaneDelay,
					Enum.EasingStyle.Back,
					Enum.EasingDirection.Out,
					0,
					false,
					if fresh then P.PaneDelay else 0
				),
				{ Scale = 1 }
			)
			move(parts.Close, TweenInfo.new(P.PieceTime, Enum.EasingStyle.Back), { Rotation = 0 })
			move(dim, TweenInfo.new(P.Open), { BackgroundTransparency = P.Dim })
			shine.Offset = Vector2.new(-1, 0)
			rim.Visible = true
			move(
				shine,
				TweenInfo.new(P.Rim, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, false, P.Open),
				{ Offset = Vector2.new(1, 0) }
			)
		end
		onHide = function()
			clear()
			rim.Visible = false
			if GuiService.ReducedMotionEnabled then
				return
			end
			local info = TweenInfo.new(P.Close, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			move(paneScale, info, { Scale = P.PaneTo })
			move(parts.Close, TweenInfo.new(P.Close / 2), { Rotation = P.CloseTurn })
			move(dim, info, { BackgroundTransparency = 1 })
		end

		-- cabeçalho: studs derivando, brilho diagonal e o ícone que balança
		local header = parts.Header
		local loops: { Loop } = {}
		if not parts.Plain then
			hideStuds(header)
			local tile = Instance.new("ImageLabel")
			tile.Name = "Drift"
			tile.BackgroundTransparency = 1
			tile.Image = UiConfig.Icons.StudTile
			tile.ScaleType = Enum.ScaleType.Tile
			tile.TileSize = UDim2.fromOffset(H.Tile, H.Tile)
			tile.Size = UDim2.new(1, H.Tile, 1, H.Tile)
			tile.Parent = window(header, 2)
			loops = {
				loop(
					tile,
					linear(H.Drift),
					{ Position = UDim2.fromOffset(-H.Tile, -H.Tile) },
					{ Position = UDim2.new() }
				),
				gloss(face(header, "Sheen", 1, 6, 0), C.Back.GlossClear, H.Sheen, H.SheenRest),
			}
		end
		local running, turn = false, 0
		local function sync()
			local active = root.Visible and not GuiService.ReducedMotionEnabled
			if active == running then
				return
			end
			running = active
			turn += 1
			local mine = turn
			for _, item in loops do
				if active then
					item.Tween:Play()
				else
					item.Tween:Cancel()
					item.Reset()
				end
			end
			parts.Icon.Rotation = 0
			if not active then
				return
			end
			task.spawn(function()
				local side = 1
				task.wait(P.Open)
				while turn == mine do
					TweenService:Create(parts.Icon, TweenInfo.new(H.TiltIn), { Rotation = H.Tilt * side }):Play()
					task.wait(H.TiltIn)
					if turn ~= mine then
						return
					end
					TweenService
						:Create(parts.Icon, TweenInfo.new(H.TiltOut, Enum.EasingStyle.Elastic), { Rotation = 0 })
						:Play()
					side = -side
					task.wait(H.TiltEvery)
				end
			end)
		end
		root:GetPropertyChangedSignal("Visible"):Connect(function()
			if not root.Visible then -- fechou ou outra janela tomou o lugar
				settle()
				dim.Visible = false
				dim.BackgroundTransparency = 1
			end
			sync()
		end)
		GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(sync)
	end
	return look, attach
end

-- ===== partículas (reaproveitadas) =====

type Shot = {
	Layer: GuiObject,
	Icon: string?, -- nil = brilho (losango)
	Color: Color3,
	From: Vector2,
	To: Vector2,
	Start: number,
	End: number,
	Life: number,
	Turn: number,
	Round: boolean?,
	Pulse: boolean?, -- cresce e volta
	Slow: boolean?, -- velocidade constante (fio contínuo)
}

local function pool()
	local free: { ImageLabel } = {}
	local busy: { [Tween]: boolean } = {}
	local made = 0
	local function shoot(shot: Shot)
		local p = table.remove(free)
		if not p then
			if made >= C.Particles.Cap then
				return
			end
			made += 1
			local fresh = Instance.new("ImageLabel")
			fresh.Name = "Bit"
			fresh.AnchorPoint = CENTER
			fresh.BorderSizePixel = 0
			fresh.ScaleType = Enum.ScaleType.Fit
			round(fresh, 0)
			p = fresh
		end
		local bit = p :: ImageLabel
		bit.Image = shot.Icon or ""
		bit.BackgroundTransparency = if shot.Icon then 1 else 0
		bit.BackgroundColor3 = shot.Color
		local corner = bit:FindFirstChildOfClass("UICorner")
		if corner then
			corner.CornerRadius = UDim.new(if shot.Round then 0.5 else 0, 0)
		end
		bit.Position = UDim2.fromOffset(shot.From.X, shot.From.Y)
		bit.Size = UDim2.fromOffset(shot.Start, shot.Start)
		bit.Rotation = if shot.Icon then 0 else 45
		bit.ZIndex = shot.Layer.ZIndex
		bit.Visible = true
		bit.Parent = shot.Layer
		local info = TweenInfo.new(
			if shot.Pulse then shot.Life / 2 else shot.Life,
			if shot.Pulse
				then Enum.EasingStyle.Sine
				elseif shot.Slow then Enum.EasingStyle.Linear
				else Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out,
			0,
			shot.Pulse == true
		)
		local tween = TweenService:Create(bit, info, {
			Position = UDim2.fromOffset(shot.To.X, shot.To.Y),
			Size = UDim2.fromOffset(shot.End, shot.End),
			Rotation = bit.Rotation + shot.Turn,
		})
		busy[tween] = true
		tween.Completed:Once(function()
			busy[tween] = nil
			bit.Visible = false
			table.insert(free, bit)
		end)
		tween:Play()
	end
	local function stop()
		for tween in table.clone(busy) do
			tween:Cancel()
		end
	end
	return shoot, stop
end

-- ===== cartão =====

-- O botão do preço com a face separada da área de toque (Menu.button com faced).
function ShopFx.button(button: GuiButton)
	local B = C.Button
	button:SetAttribute("Hover", B.Hover)
	button:SetAttribute("Press", B.Press)
	button:SetAttribute("Lift", B.Lift)
	button:SetAttribute("Release", B.Release)
end

export type CardSpec = {
	Key: string, -- entrada em ShopFxConfig.Cards
	Seed: number, -- posição na página: defasa as repetições
	Icons: { string }, -- partículas do item (vazio = só confete/brilho)
	Button: GuiButton?, -- botão de preço (Menu.button com faced); nil = oferta sem compra
	Label: TextLabel?, -- texto do preço, dentro de Button.Face
	OnSale: boolean,
}

function ShopFx.card(card: Frame, portrait: ImageLabel, spec: CardSpec): Card
	local K, A, B, N = C.Back, C.Art, C.Button, C.Particles
	local w, h = card.Size.X.Offset, card.Size.Y.Offset
	local look = (C.Cards :: any)[spec.Key]
	local tints: { Color3 } = {}
	for _, code in look.Tint do
		table.insert(tints, Color3.fromHex(code))
	end
	local gold = Color3.fromHex(N.Gold)
	local icons = spec.Icons
	local small = w < C.Small.Below
	local step = spec.Seed % C.Phase.Steps
	local pace = 1 + step * C.Phase.Speed
	local cell = if small then C.Small.Cell else K.Cell
	local loops: { Loop } = {}
	local skin = card:FindFirstChild("Skin")
	local corner = skin and skin:FindFirstChildOfClass("UICorner")
	local radius = math.max((if corner then corner.CornerRadius.Offset else 16) - 7, 2) -- canto da face pintada

	-- fundo: xadrez andando na diagonal, brilho de cor que muda e faixas de reflexo
	hideStuds(card)
	local clip = window(card, 4)
	local sheet = cover(clip, "Checker", 1)
	for row = 0, math.ceil(h / cell) do
		for col = row % 2, math.ceil(w / cell), 2 do
			local square = cover(sheet, "Square", 1)
			square.Position = UDim2.fromOffset(col * cell, row * cell)
			square.Size = UDim2.fromOffset(cell, cell)
			square.BackgroundColor3 = WHITE
			square.BackgroundTransparency = K.Checker
		end
	end
	table.insert(
		loops,
		loop(
			sheet,
			linear(K.CheckerTime * pace),
			{ Position = UDim2.fromOffset(-cell, -cell) },
			{ Position = UDim2.new() }
		)
	)
	local glow = face(card, "Glow", 1, radius, 0)
	glow.BackgroundTransparency = 0
	glow.BackgroundColor3 = Color3.fromHex(look.Glow)
	local tint = Instance.new("UIGradient")
	tint.Rotation = -35
	tint.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, K.GlowClear),
		NumberSequenceKeypoint.new(1, 1),
	})
	tint.Parent = glow
	table.insert(
		loops,
		loop(tint, breathe(K.GlowTime * pace), { Offset = Vector2.new(-0.45, 0) }, { Offset = Vector2.new(0.45, 0) })
	)
	table.insert(loops, gloss(face(card, "Gloss", 1, radius, 0), K.GlossClear, K.Gloss * pace, K.GlossRest * pace))

	-- arte: cada tipo tem o próprio jeito; o reflexo é recortado pela própria imagem
	local home, full = portrait.Position, portrait.Size
	local motion = (C.Motions :: any)[look.Motion]
	table.insert(
		loops,
		loop(portrait, breathe(motion.Time * pace), { Position = home, Size = full }, {
			Position = home + UDim2.fromOffset(motion.X, motion.Y),
			Size = UDim2.fromOffset(full.X.Offset * motion.Grow, full.Y.Offset * motion.Grow),
		})
	)
	table.insert(
		loops,
		loop(portrait, breathe(motion.TurnTime * pace), { Rotation = -motion.Turn }, { Rotation = motion.Turn })
	)
	local shade = Color3.fromHex(A.Shade)
	local reflex = Instance.new("UIGradient")
	reflex.Rotation = K.Angle
	reflex.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, shade),
		ColorSequenceKeypoint.new(0.38, shade),
		ColorSequenceKeypoint.new(0.5, WHITE),
		ColorSequenceKeypoint.new(0.62, shade),
		ColorSequenceKeypoint.new(1, shade),
	})
	reflex.Parent = portrait
	table.insert(loops, sweep(reflex, A.Sheen * pace, A.SheenRest * pace))
	local artScale = Instance.new("UIScale")
	artScale.Parent = portrait

	-- botão (oferta já comprada pode não ter)
	local button, label = spec.Button, spec.Label
	local front = button and button:FindFirstChild("Face") :: Frame?
	local veil: Frame? = nil
	local status: TextLabel? = nil
	if front and label then
		if spec.OnSale then
			table.insert(loops, gloss(face(front, "Gloss", 2, 4, 0), B.GlossClear, B.Gloss * pace, B.GlossRest * pace))
		end
		veil = face(front, "Veil", 2, 4, 0)
		local over = label:Clone() -- por cima do preço, que continua sendo atualizado por baixo
		over.Name = "Status"
		over.Visible = false
		over.Parent = front
		status = over
	end

	-- partículas: atrás dos textos no dia a dia; na frente só nas rajadas
	local shoot, stopShots = pool()
	local behind = cover(clip, "Bits", 1)
	behind.Position = UDim2.fromOffset(-11, -11) -- mesma origem do cartão (recuo da face 7 + 4)
	behind.Size = UDim2.fromOffset(w, h)
	local well = portrait.Parent :: GuiObject
	local wellW, wellH = well.Size.X.Offset, well.Size.Y.Offset
	local around = cover(well, "Glints", portrait.ZIndex - 1) -- atrás da arte
	local front2 = cover(card, "Burst", 8)
	local art = Vector2.new(home.X.Offset, home.Y.Offset) -- centro da arte no cartão, por quantos quadros houver no meio
	local node: Instance? = well
	while node and node ~= card and node:IsA("GuiObject") do
		local anchor, size = node.AnchorPoint, node.Size
		art += Vector2.new(
			node.Position.X.Offset - anchor.X * size.X.Offset,
			node.Position.Y.Offset - anchor.Y * size.Y.Offset
		)
		node = node.Parent
	end
	local scale = if small then C.Small.Bit else 1
	-- o recorte do Roblox não é garantido para peças giradas: nenhuma nasce ou termina perto da borda
	local function keep(at: Vector2, width: number, height: number): Vector2
		local edge = N.Edge
		return Vector2.new(math.clamp(at.X, edge, width - edge), math.clamp(at.Y, edge, height - edge - 5))
	end
	local function between(low: number, high: number): number
		return random:NextNumber(low, high)
	end
	local function spin(limit: number): number
		return between(-limit, limit)
	end
	local function glint(layer: GuiObject, wanted: Vector2, width: number, height: number)
		local at = keep(wanted, width, height)
		shoot({
			Layer = layer,
			Color = tints[random:NextInteger(1, #tints)],
			From = at,
			To = at,
			Start = 0,
			End = N.Glint * scale * between(0.8, 1.4),
			Round = look.Round,
			Life = N.GlintLife,
			Turn = 0, -- continua losango
			Pulse = true,
		})
	end
	local function trickle()
		local x = between(20, w - 20)
		local y = between(h * 0.55, h - N.Edge - 5)
		local icon = if #icons == 0 or random:NextInteger(1, 3) == 1 then nil else icons[random:NextInteger(1, #icons)]
		shoot({
			Layer = behind,
			Icon = icon,
			Color = tints[random:NextInteger(1, #tints)],
			Round = look.Round,
			From = Vector2.new(x, y),
			To = keep(Vector2.new(x + spin(25), y - N.Rise * scale * between(0.7, 1.2)), w, h),
			Start = (if icon then N.Size else N.Glint) * scale,
			End = 0,
			Life = N.Life * between(0.8, 1.2),
			Turn = if icon then spin(120) else 0,
			Slow = true,
		})
		local size = full.X.Offset / 2 * (if small then C.Small.Ring else 1)
		local angle = between(0, math.pi * 2)
		local ring = Vector2.new(home.X.Offset + math.cos(angle) * size, home.Y.Offset + math.sin(angle) * size * 0.9)
		glint(around, ring, wellW, wellH)
		if random:NextInteger(1, 2) == 1 then -- faísca junto da borda, por dentro e atrás dos textos
			local top = random:NextInteger(1, 2) == 1
			glint(behind, Vector2.new(between(16, w - 16), if top then 0 else h), w, h)
		end
	end
	local function burst(at: Vector2, wanted: number)
		local count = if small then math.ceil(wanted * C.Small.Count) else wanted
		local low = QualityTier.current().Name == "Low"
		local total = if low then math.ceil(count * N.LowShare) else count
		for i = 1, total do
			local angle = (i + between(-0.3, 0.3)) / total * math.pi * 2
			local reach = between(N.Near, N.Far) * (if small then C.Small.Reach else 1)
			local icon = if i % 3 == 0 and #icons > 0 then icons[i // 3 % #icons + 1] else nil
			shoot({
				Layer = front2,
				Icon = icon,
				Color = if i % 2 == 0 then tints[i // 2 % #tints + 1] else gold,
				Round = look.Round and i % 2 == 0,
				From = at,
				To = keep(at + Vector2.new(math.cos(angle) * reach, math.sin(angle) * reach * 0.6), w, h),
				Start = (if icon then N.Size * 1.8 else N.Glint * 1.7) * scale,
				End = 0,
				Life = N.BurstLife * between(0.75, 1.15),
				Turn = spin(240),
			})
		end
	end

	local running, turn = false, 0
	local function start()
		if running then
			return
		end
		running = true
		turn += 1
		local mine = turn
		task.delay(step * C.Phase.Delay, function()
			if turn ~= mine then
				return
			end
			for _, item in loops do
				item.Reset()
				item.Tween:Play()
			end
			reflex.Enabled = true
			while turn == mine do
				trickle()
				local every = if QualityTier.current().Name == "Low" then N.LowEvery else N.Every
				task.wait(every * (if small then C.Small.Every * between(0.7, 1.3) else 1))
			end
		end)
	end
	local function stop()
		running = false
		turn += 1
		for _, item in loops do
			item.Tween:Cancel()
			item.Reset()
		end
		reflex.Enabled = false -- parada: arte com a cor original e reta
		portrait.Rotation = 0
		artScale.Scale = 1
		stopShots()
	end

	local function squash(amount: number)
		if not front then
			return
		elseif GuiService.ReducedMotionEnabled then
			front.Size = UDim2.fromScale(1, 1)
		else
			local info = TweenInfo.new(B.Release, Enum.EasingStyle.Back)
			TweenService:Create(front, info, { Size = UDim2.fromScale(amount, amount) }):Play()
		end
	end
	local function say(text: string?)
		if status and label then
			status.Text = text or ""
			status.Visible = text ~= nil
			label.Visible = text == nil
		end
	end
	return {
		Start = start,
		Stop = stop,
		Opened = function()
			task.delay(C.Panel.Open, function()
				if running and card.Parent then
					burst(art, N.Open)
				end
			end)
		end,
		SetState = function(state: Buying)
			if not button or not veil then
				return
			end
			local waiting = state ~= "idle"
			button.Interactable = state ~= "paid" -- pago: outro toque cobraria de novo antes da entrega
			veil.BackgroundColor3 = Color3.new(0, 0, 0)
			veil.BackgroundTransparency = if waiting then B.Veil else 1
			say(if state == "prompt" then "WAITING..." elseif state == "paid" then "DELIVERING..." else nil)
			squash(if waiting then B.Squash else 1)
		end,
		Celebrate = function()
			if not button or not veil then
				return
			end
			button.Interactable = false
			say("PURCHASED!")
			veil.BackgroundColor3 = Color3.fromHex(B.Flash)
			veil.BackgroundTransparency = 0.1
			squash(1)
			if not running then -- movimento reduzido: só a cor e o texto
				return
			end
			TweenService:Create(
				veil,
				TweenInfo.new(B.FlashTime / 4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 3, true),
				{ BackgroundTransparency = 0.6 }
			):Play()
			artScale.Scale = A.Pop
			TweenService:Create(artScale, TweenInfo.new(A.PopTime, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			stopShots() -- libera as peças para a rajada
			burst(art, math.ceil(N.Bought * 0.6))
			burst(Vector2.new(button.Position.X.Offset, button.Position.Y.Offset), math.floor(N.Bought * 0.4))
		end,
	}
end

return ShopFx

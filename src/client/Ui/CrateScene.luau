--!strict
-- Abertura de caixa em 3D: a caixa surge, gira para os lados, treme, abre a tampa e o objeto sai girando em cima dela.
-- Só desenho: o servidor já sorteou e entregou. A pose vem de Logic/CrateOpening; aqui ela vira peças e brilhos.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateOpenConfig = require(Shared.Config.CrateOpenConfig)
local CrateOpening = require(Shared.Logic.CrateOpening)
local QualityTier = require(script.Parent.Parent.City.QualityTier)
local Feedback = require(script.Parent.Parent.Feedback)
local Style = require(script.Parent.Style)

local CrateScene = {}
local WHITE = Color3.new(1, 1, 1)
local CENTER = Vector2.new(0.5, 0.5)

export type Result = { Id: string, Name: string, Text: string, Color: Color3, Tint: Color3, Tier: number }
export type Options = {
	Crate: string,
	Tint: Color3,
	Results: { Result },
	Rate: number,
	Reserve: number,
	Model: (id: string) -> PVInstance,
	Burst: (at: UDim2, color: Color3, amount: number, reach: number) -> (),
	Bare: boolean?, -- sem janela atrás: sem o clarão, que mostraria o retângulo dela
}
export type Scene = { Run: (alive: () -> boolean) -> (), Finish: () -> (), Destroy: () -> () }

type Piece = { Part: BasePart, Group: string, At: CFrame, Size: Vector3 }
type Spinner = { Model: PVInstance, Center: Vector3, Unit: number, Scale: number }

local function template(id: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("SkillAssets")
	local found = assets and assets:FindFirstChild(CrateOpenConfig.Prefix .. id)
	if not (found and found:IsA("Model") and found:GetAttribute("Hinge") ~= nil) then
		return nil
	end
	for _, part in found:GetChildren() do
		if part:IsA("MeshPart") and part.MeshSize.Magnitude == 0 then
			return nil -- o Rojo ao vivo apaga malhas: sem isto a caixa vira blocos brancos
		end
	end
	return found
end

local function frame(parent: Instance, name: string, color: Color3, z: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = CENTER
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = z
	f.Parent = parent
	return f
end

local function round(target: Frame)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = target
end

local function fade(target: Frame, rotation: number, points: { { number } }): UIGradient
	local keys = {}
	for _, p in points do
		table.insert(keys, NumberSequenceKeypoint.new(p[1], p[2]))
	end
	local g = Instance.new("UIGradient")
	g.Rotation = rotation
	g.Transparency = NumberSequence.new(keys)
	g.Parent = target
	return g
end

-- nil = esta caixa ainda não tem modelo: quem chamou usa a abertura antiga.
function CrateScene.new(overlay: Frame, options: Options): Scene?
	local source = template(options.Crate)
	if not source then
		return nil
	end
	local count = #options.Results
	local C = CrateOpening.config(CrateOpenConfig, options.Crate, count)
	local still = GuiService.ReducedMotionEnabled
	local low = QualityTier.current().Name == "Low"
	local many = count > 3 -- BUY 10: fileira em cima e dos dois lados da caixa
	local tint = options.Tint
	local accent = if C.Accent then Color3.fromRGB(C.Accent[1], C.Accent[2], C.Accent[3]) else tint

	local dark = frame(overlay, "Dark", Color3.new(0, 0, 0), 41) -- criado antes da cena: fica atrás dela
	dark.Position = UDim2.fromScale(0.5, 0.5)
	dark.Size = UDim2.fromScale(1, 1)
	dark.BackgroundTransparency = 1
	local stage = Instance.new("Frame")
	stage.Name = "CrateScene"
	stage.BackgroundTransparency = 1
	stage.AnchorPoint = Vector2.new(0.5, 0)
	stage.Position = UDim2.fromScale(0.5, 0)
	stage.Size = UDim2.new(1, 0, 1, -options.Reserve)
	stage.ZIndex = 41
	-- quadrado: a câmera do ViewportFrame tem o mesmo campo nos dois eixos, e o 2D acompanha o 3D
	local square = Instance.new("UIAspectRatioConstraint")
	square.Parent = stage
	stage.Parent = overlay

	-- ===== atrás da caixa: sunburst em duas camadas e halo =====
	local halos: { Frame } = {}
	for i = 1, 4 do -- discos fracos empilhados: brilho que apaga para fora, sem borda dura
		local halo = frame(stage, "Halo", tint, 41)
		halo.BackgroundTransparency = 0.91
		round(halo)
		halos[i] = halo
	end
	local wheels: { Frame } = {}
	local bars = if low then C.Rays.BarsLow else C.Rays.Bars
	for layer = 1, 2 do
		local wheel = frame(stage, "Rays", tint, 41)
		wheel.BackgroundTransparency = 1
		for i = 1, bars do
			local bar = frame(
				wheel,
				"Ray",
				if layer == 1 then tint:Lerp(WHITE, 0.25) else accent:Lerp(WHITE, if C.Accent then 0.25 else 0.65),
				41
			)
			bar.Position = UDim2.fromScale(0.5, 0.5)
			bar.Size = UDim2.fromScale(1, if layer == 1 then 0.085 else 0.035)
			bar.Rotation = (i - 1) * 180 / bars
			local core = if layer == 1 then 0.5 else 0.35
			fade(bar, 0, { { 0, 1 }, { 0.2, 0.92 }, { 0.5, core }, { 0.8, 0.92 }, { 1, 1 } })
		end
		wheels[layer] = wheel
	end

	-- ===== a caixa e os objetos em 3D =====
	local view = Instance.new("ViewportFrame")
	view.Name = "Crate"
	view.BackgroundTransparency = 1
	view.AnchorPoint = CENTER
	view.Position = UDim2.fromScale(0.5, 0.5)
	view.Size = UDim2.fromScale(1, 1)
	view.Ambient = Color3.fromRGB(178, 180, 196)
	view.LightColor = Color3.fromRGB(255, 250, 240)
	view.LightDirection = Vector3.new(0.45, -1, -0.7)
	view.ZIndex = 42
	view.Parent = stage
	local camera = Instance.new("Camera")
	camera.FieldOfView = C.Camera.Fov
	camera.Parent = view
	view.CurrentCamera = camera

	local hinge = source:GetAttribute("Hinge") :: Vector3
	local flagAt = (source:GetAttribute("Flag") :: Vector3?) or Vector3.zero
	local origin = source:GetPivot()
	local rig = source:Clone()
	local pieces: { Piece } = {}
	for _, part in rig:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(pieces, {
				Part = part,
				Group = string.match(part.Name, "^(%a+)_") or "Body",
				At = origin:ToObjectSpace(part.CFrame),
				Size = part.Size,
			})
		end
	end
	rig.Parent = view

	local spinners: { Spinner } = {}
	for i, result in options.Results do
		local model = options.Model(result.Id)
		local center, unit = Vector3.zero, 1
		if model:IsA("Model") then
			center = model:GetPivot():PointToObjectSpace(model:GetBoundingBox().Position) / model:GetScale()
			unit = (model:GetAttribute("UnitScale") :: number?) or 1
		end
		spinners[i] = { Model = model, Center = center, Unit = unit, Scale = 0 }
	end

	-- ===== na frente: feixes que saem da caixa, poeira de luz, anel e clarão =====
	local beams: { Frame } = {}
	for i = 1, 3 do
		local beam = frame(stage, "Beam", tint:Lerp(WHITE, 0.6), 43)
		beam.BackgroundTransparency = 1
		fade(beam, 90, { { 0, 1 }, { 0.55, 0.7 }, { 0.85, 0.5 }, { 1, 1 } })
		beams[i] = beam
	end
	local dust: { Frame } = {}
	for i = 1, if low then C.Dust.Low else C.Dust.Count do
		local bit = frame(stage, "Dust", if i % 2 == 0 then WHITE else accent:Lerp(WHITE, 0.45), 43)
		bit.Rotation = 45
		dust[i] = bit
	end
	local rings: { { Root: Frame, Line: UIStroke } } = {}
	for i = 1, if C.Accent then 2 else 1 do
		local ring = frame(stage, "Ring", WHITE, 43)
		ring.BackgroundTransparency = 1
		round(ring)
		local line = Instance.new("UIStroke")
		line.Color = (if i == 1 then tint else accent):Lerp(WHITE, if i == 1 then 0.55 else 0.15)
		line.Parent = ring
		rings[i] = { Root = ring, Line = line }
	end
	local flash = frame(overlay, "Flash", tint:Lerp(WHITE, 0.7), 45)
	flash.Position = UDim2.fromScale(0.5, 0.5)
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundTransparency = 1
	flash.Visible = not options.Bare

	local plates: { { Root: Frame, Scale: UIScale } } = {}
	for i, result in options.Results do
		local root = frame(stage, "Plate", WHITE, 44)
		root.BackgroundTransparency = 1
		root.AnchorPoint = Vector2.new(0.5, if many then 0 else 1)
		root.Size = UDim2.new(if count > 1 then 0.32 else 0.9, 0, 0, 66)
		local scale = Instance.new("UIScale")
		scale.Parent = root
		local function line(text: string, size: number, y: number, h: number, color: Color3)
			local label = Style.heavy("Line", text, size)
			label.TextColor3 = color
			label.Position = UDim2.fromOffset(0, y)
			label.Size = UDim2.new(1, 0, 0, h)
			label.TextScaled = true
			local limit = label:FindFirstChildOfClass("UITextSizeConstraint")
			if limit then
				limit.MaxTextSize = size
				if many then
					limit.MinTextSize = 9 -- "MINI BLACK HOLE" numa linha só no celular
				end
			end
			label.ZIndex = 44
			label.Parent = root
		end
		if many then
			line(string.upper(result.Name), 18, 0, 20, WHITE)
			line(result.Text, 17, 19, 19, result.Color)
		else
			line(string.upper(result.Name), if count > 1 then 22 else 32, 0, 38, WHITE) -- duas linhas no tamanho mínimo (14)
			line(result.Text, if count > 1 then 20 else 26, 37, 29, result.Color)
		end
		plates[i] = { Root = root, Scale = scale }
	end

	-- ponto 3D -> fração do quadrado; o segundo valor é quanto 1 stud mede ali
	local function project(at: Vector3): (UDim2, number)
		local p = camera.CFrame:PointToObjectSpace(at)
		local unit = 0.5 / (math.tan(math.rad(C.Camera.Fov / 2)) * math.max(-p.Z, 0.1))
		return UDim2.fromScale(0.5 + p.X * unit, 0.5 - p.Y * unit), unit
	end

	-- a cena é um quadrado; com muitos objetos só a vista 3D alarga até a borda da janela (a altura, e o campo, não mudam)
	local slots: { CrateOpening.Slot } = {}
	local wideNow = -1
	local function arrange()
		local wide = if many then math.max(overlay.AbsoluteSize.X / math.max(stage.AbsoluteSize.X, 1), 1) else 1
		if wide == wideNow then
			return
		end
		wideNow = wide
		view.Size = UDim2.fromScale(wide, 1)
		local opened = C.Camera.Opened
		local near = opened.Distance - C.Prize.Forward -- os objetos ficam à frente da caixa
		slots = CrateOpening.slots(C, count, wide * 2 * near * math.tan(math.rad(C.Camera.Fov / 2)) * 0.9) -- 0.9: a fileira de cima fica mais perto da câmera
	end

	local function draw(t: number)
		arrange()
		local pose = CrateOpening.pose(C, t, count)
		local closed, opened = C.Camera.Closed, C.Camera.Opened
		local focus = Vector3.yAxis * (closed.Focus + (opened.Focus - closed.Focus) * pose.Zoom)
		local distance = closed.Distance + (opened.Distance - closed.Distance) * pose.Zoom
		local pitch = math.rad(closed.Pitch + (opened.Pitch - closed.Pitch) * pose.Zoom)
		camera.CFrame = CFrame.lookAt(focus + Vector3.new(0, math.sin(pitch), math.cos(pitch)) * distance, focus)

		local wide = CrateOpening.width(pose.Squash) * pose.Scale
		local size = Vector3.new(wide, pose.Squash * pose.Scale, wide)
		local idle = if still or t < C.Open then 0 else math.sin((t - C.Open) * 1.6) * 4
		local base = CFrame.new(0, pose.Lift, 0) * CFrame.Angles(0, math.rad(pose.Yaw + idle), math.rad(pose.Roll))
		local lid = CFrame.new(hinge * size) * CFrame.Angles(-math.rad(pose.Lid), 0, 0) * CFrame.new(-hinge * size)
		local flag = lid
			* CFrame.new(flagAt * size)
			* CFrame.Angles(-math.rad(pose.Flag), 0, 0)
			* CFrame.new(-flagAt * size)
		for _, piece in pieces do
			local group = if piece.Group == "Lid" then lid elseif piece.Group == "Flag" then flag else CFrame.identity
			piece.Part.Size = piece.Size * size
			piece.Part.CFrame = base * group * CFrame.new(piece.At.Position * size) * piece.At.Rotation
		end

		local P = C.Prize
		for i, spinner in spinners do
			local prize = pose.Prizes[i]
			local model = spinner.Model
			model.Parent = if prize.Shown then view else nil
			if not prize.Shown then
				continue
			end
			local slot = slots[i]
			local bob = if still then 0 else math.sin(t * 2.4 + i) * 0.12 * math.min(prize.Rise, 1)
			local at = Vector3.new(
				slot.X * math.min(prize.Rise, 1),
				P.From + (slot.Y - P.From) * prize.Rise + bob,
				P.Forward * prize.Rise
			)
			local scale = slot.Size * prize.Size
			if math.abs(scale - spinner.Scale) > 0.01 then
				spinner.Scale = scale
				if model:IsA("Model") then
					model:ScaleTo(spinner.Unit * scale)
				elseif model:IsA("BasePart") then
					model.Size = Vector3.one * scale
				end
			end
			local spin = CFrame.new(at)
				* CFrame.Angles(math.rad(8), 0, 0)
				* CFrame.Angles(0, math.rad(prize.Spin + 25), 0)
			local grown = if model:IsA("Model") then model:GetScale() else 1
			model:PivotTo(spin * CFrame.new(-spinner.Center * grown))
		end

		-- brilhos presos nos pontos 3D
		local grow = math.min(pose.Scale, 1.15)
		local behind = project(Vector3.new(0, focus.Y + pose.Zoom * 0.9, 0))
		local spinT = if still then 0 else t
		for layer, wheel in wheels do
			local reach = C.Rays.Reach * grow * (1 + 0.12 * pose.Light) * (1 - 0.6 * pose.Suck)
			wheel.Position = behind
			wheel.Size = UDim2.fromScale(reach, reach)
			wheel.Rotation = spinT * C.Rays.Spin * (if layer == 1 then 1 else -1.5)
		end
		for i, halo in halos do
			local side = (0.4 + i * 0.13) * grow * (1 - 0.45 * pose.Suck)
			halo.Position = behind
			halo.Size = UDim2.fromScale(side, side)
		end

		local mouth, unit = project(Vector3.new(0, hinge.Y * 0.92, 0))
		local since = t - C.Open
		for i, beam in beams do
			local sway = if still then 0 else math.sin(t * 1.7 + i * 2) * 3
			local angle = math.rad((i - 2) * 24 + sway)
			local length = 7.5 * unit * pose.Light
			beam.Visible = since > 0
			beam.Rotation = math.deg(angle)
			beam.BackgroundTransparency = math.clamp(0.15 + (1 - pose.Light) * 1.7, 0, 1) -- forte ao abrir, fraco depois
			beam.Size = UDim2.fromScale((if i == 2 then 1.7 else 1.1) * unit, length)
			beam.Position = mouth + UDim2.fromScale(math.sin(angle) * length / 2, -math.cos(angle) * length / 2)
		end
		dark.BackgroundTransparency = 1 - pose.Dark
		for i, bit in dust do
			if pose.Suck > 0 and not still then -- espiral para dentro da caixa
				local left = 1 - ((t - C.Rattle) * 1.5 + i * 0.755) % 1
				local angle = i * 2.4 - left * 3.2
				local far = left * 7.5 * unit
				bit.Visible = true
				bit.Position = mouth + UDim2.fromScale(math.cos(angle) * far, math.sin(angle) * far * 0.75)
				local px = C.Dust.Size * pose.Suck * (0.5 + left)
				bit.Size = UDim2.fromOffset(px, px)
				continue
			end
			local life = (since * 0.55 + i * 0.618) % 1
			local side = math.sin(i * 12.9898) -- espalha sem sorteio
			bit.Visible = since > 0.05 and not still
			bit.Position = mouth + UDim2.fromScale(side * (1 + life * 1.6) * unit, -life * 5.6 * unit)
			local px = C.Dust.Size * math.sin(life * math.pi) * (0.6 + (i % 3) * 0.3)
			bit.Size = UDim2.fromOffset(px, px)
		end
		for i, ring in rings do
			local wave = math.clamp((since - (i - 1) * 0.13) / 0.45, 0, 1)
			if pose.Suck > 0 then -- na sucção os anéis fecham em vez de abrir
				wave = 1 - ((t - C.Rattle) * 2.4 + i * 0.5) % 1
			end
			ring.Root.Visible = wave > 0 and wave < 1 and not still
			ring.Root.Position = mouth
			ring.Root.Size = UDim2.fromScale((2 + 10 * wave) * unit, (2 + 10 * wave) * unit)
			ring.Line.Thickness = 9 * (1 - wave) + 1
			ring.Line.Transparency = wave * wave
		end
		flash.BackgroundTransparency = if since < 0 or still then 1 else 0.35 + 0.65 * math.min(since / 0.28, 1)

		for i, plate in plates do
			local slot = slots[i]
			local spot, scaleAt =
				project(Vector3.new(slot.X, slot.Y - (if many then slot.Size * 0.62 else 0), P.Forward))
			plate.Root.Position = if many then spot else UDim2.new(spot.X.Scale, 0, 1, 4)
			if many then
				plate.Root.Size = UDim2.new(slot.Column * scaleAt * 0.96, 0, 0, 38)
			end
			plate.Root.Visible = pose.Label > 0.05
			plate.Scale.Scale = math.max(pose.Label, 0.05)
		end
	end

	-- ===== relógio, sons e batidas =====
	local clock, last = if still then C.End else 0, os.clock()
	local loop: RBXScriptConnection? = nil
	local destroyed = false
	local function destroy()
		if destroyed then
			return
		end
		destroyed = true
		if loop then
			loop:Disconnect()
		end
		for _, spinner in spinners do
			spinner.Model:Destroy()
		end
		flash:Destroy()
		dark:Destroy()
		stage:Destroy()
	end
	local top = 0
	for _, result in options.Results do
		top = math.max(top, result.Tier)
	end
	local function tick(pitch: number): () -> ()
		return function()
			Feedback.play("CrateTick", { NoNumber = true, Pitch = pitch })
		end
	end
	-- UDim2 do overlay (o confete mora nele) a partir de um ponto do quadrado
	local function onOverlay(spot: UDim2): UDim2
		local box, area = stage.AbsoluteSize, overlay.AbsoluteSize
		local from = stage.AbsolutePosition - overlay.AbsolutePosition
		return UDim2.fromScale(
			(from.X + spot.X.Scale * box.X) / math.max(area.X, 1),
			(from.Y + spot.Y.Scale * box.Y) / math.max(area.Y, 1)
		)
	end
	local beats: { { At: number, Do: () -> () } } = {
		{
			At = C.Land,
			Do = function()
				tick(0.7)()
				Feedback.shake(0.25, 0.15)
			end,
		},
		{ At = C.Rattle + 0.08, Do = tick(1.2) },
		{ At = C.Rattle + 0.2, Do = tick(1.35) },
		{ At = C.Rattle + 0.31, Do = tick(1.5) },
		{
			At = C.Open,
			Do = function()
				Feedback.shake(0.5, 0.3)
				Feedback.play(if top >= 3 then "CrateRare" else "CrateReveal", { NoNumber = true })
				local mouth = onOverlay((project(Vector3.new(0, hinge.Y, 0))))
				options.Burst(mouth, tint, if low then 10 else 20, 230)
				if C.Accent then
					options.Burst(mouth, accent, if low then 8 else 24, 320)
				end
			end,
		},
		{
			At = C.Labels,
			Do = function()
				for i, result in options.Results do
					local spot = project(Vector3.new(slots[i].X, slots[i].Y, C.Prize.Forward))
					local amount = if many then C.Many.Burst else 4 + result.Tier * 4
					options.Burst(onOverlay(spot), result.Tint, amount, 110 + result.Tier * 20)
				end
			end,
		},
	}
	if #C.Bites == 0 then
		table.insert(beats, { At = C.Turns[3][1], Do = tick(0.95) })
		table.insert(beats, { At = C.Turns[4][1], Do = tick(1.05) })
	end
	for i, bite in C.Bites do
		table.insert(beats, {
			At = bite[1] + C.BiteTime,
			Do = function()
				tick(0.5 + i * 0.08)()
				Feedback.shake(0.2 + i * 0.1, 0.14)
			end,
		})
	end
	table.sort(beats, function(a, b)
		return a.At < b.At
	end)
	local nextBeat = 1
	draw(clock)
	loop = RunService.RenderStepped:Connect(function()
		if not overlay.Visible or not stage:IsDescendantOf(game) then
			destroy()
			return
		end
		local now = os.clock()
		clock += (now - last) * (if clock < C.End then options.Rate else 1)
		last = now
		while nextBeat <= #beats and clock >= beats[nextBeat].At do
			if not still then
				beats[nextBeat].Do()
			end
			nextBeat += 1
		end
		draw(clock)
	end)

	return {
		Run = function(alive: () -> boolean)
			while alive() and not destroyed and clock < C.End do
				RunService.Heartbeat:Wait()
			end
		end,
		Finish = function() -- fim ou PULAR: caixa aberta, objeto em cima girando
			if clock < C.End then
				clock = C.End
				nextBeat = #beats + 1
			end
		end,
		Destroy = destroy,
	}
end

return CrateScene

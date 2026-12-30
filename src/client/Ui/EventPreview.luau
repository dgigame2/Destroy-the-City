--!strict
-- Prévia em movimento dentro de um cartão da SHOP: o boneco do jogo (vaca, tubarão, meteoro, Baby Dragon) derruba uma
-- casa, em loop. ViewportFrame não desenha partículas: a explosão, o fogo e a poeira são as mesmas imagens em quadros do
-- jogo (ObjectFxConfig), postas por cima no ponto certo da cena. Só decoração.
-- Cada cena é uma função do tempo (0 a Seconds); Start e Stop vêm do ShopMotion (só roda com o cartão à vista).

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Builder = require(Shared.City.Builder)
local Templates = require(Shared.Buildings.Templates)
local CityWorld = require(Shared.City.CityWorld)
local DragonMotion = require(Shared.Config.DragonMotion)
local ObjectFxConfig = require(Shared.Config.ObjectFxConfig)
local BoneClip = require(Shared.Logic.BoneClip)
local DragonPose = require(script.Parent.Parent.City.DragonPose)
local Kit = require(script.Parent.Parent.City.ObjectFxKit)

local EventPreview = {}

export type Preview = { Frame: ViewportFrame, Start: () -> (), Stop: () -> () }

local FOV = 35
local WIDE, TALL = 40, 20 -- studs que a câmera mostra
local HIDDEN = CFrame.new(0, -500, 0)
local HOUSE_X, HOUSE_H = 8, 15
local WALL, ROOF, WOOD = Color3.fromHex("ececf0"), Color3.fromHex("c45c3c"), Color3.fromHex("96623a")
local WATER, FOAM = Color3.fromHex("39c8ff"), Color3.fromHex("ffffff")
local FLAME = { Color3.fromHex("fff2a8"), Color3.fromHex("ff9a2a"), Color3.fromHex("e2342c") }

-- imagens em quadros: textura, quadros por lado, lado da imagem em px
local EXPLOSION = { ObjectFxConfig.Explosion.Texture, ObjectFxConfig.Explosion.Grid, 1024 }
local FIRE = { ObjectFxConfig.Puffs.Fire, 4, 512 }
local DUST = { ObjectFxConfig.Puffs.Dust, 2, 512 }

type Sheet = { any }
type Sprite = (at: Vector3?, size: number, frame: number, clear: number, turn: number?) -> () -- at nil = some
type World = {
	Block: (Vector3, Color3, Enum.PartType?) -> Part,
	House: (t: number, hit: number, seconds: number) -> (), -- de pé, some no golpe e volta a subir
	Burst: (count: number, colors: { Color3 }, at: Vector3, ball: boolean?) -> (age: number) -> (),
	Actor: (string, number) -> Kit.Actor?,
	Sprite: (Sheet, Color3?) -> Sprite, -- frame de 0 a 1 = do primeiro ao último quadro
	Ring: (Color3) -> (Vector3?, number, number) -> (), -- disco no chão: centro, diâmetro, transparência
	Impact: (at: Vector3, radius: number, colors: { Color3 }, blast: boolean) -> (age: number) -> (),
	Shake: (number) -> (),
}
type Scene = (World) -> (number, ((t: number) -> ())?) -- duração e o passo; passo nil = modelo não chegou

local function ease(u: number): number
	return 1 - (1 - u) * (1 - u)
end

-- a vaca despenca, bate com onda e poeira, quica duas vezes e fica ali (como no COW PARTY)
local function cow(w: World): (number, ((number) -> ())?)
	local scale = 1.65
	local actor = w.Actor("Cow", scale)
	local seconds, hit, half = 3.6, 0.8, 3.6 * scale
	if not actor then
		return seconds, nil
	end
	local impact = w.Impact(Vector3.zero, 9, { WALL, ROOF, WOOD }, false)
	return seconds,
		function(t)
			w.House(t, hit, seconds)
			local age = t - hit
			impact(age)
			w.Shake(if age > 0 then 0.7 * (1 - age / 0.4) else 0)
			local y, wide, turn = half, 1, 0
			if age < 0 then
				y = half + 45 * (1 - (t / hit) ^ 2)
				turn = age * 2.5
			elseif t > seconds - 0.7 then
				y = half + 90 * (t - seconds + 0.7) ^ 2 -- sai de cena antes da casa voltar
			else
				wide = 1 + 0.3 * math.max(1 - age / 0.22, 0)
				local hop = math.clamp(age / 0.8, 0, 1)
				y = half / wide + math.abs(math.sin(hop * math.pi * 2)) * (1 - hop) * 9
			end
			actor.Place(
				CFrame.new(0, y, 0) * CFrame.Angles(0, math.rad(-35), turn),
				Vector3.new(wide, 1 / wide, wide) * scale
			)
		end
end

-- a zona pisca, o meteoro desce em diagonal pegando fogo e explode na casa (como no METEOR STORM)
local function meteor(w: World): (number, ((number) -> ())?)
	local scale = 0.72
	local actor = w.Actor("Meteor", scale)
	local seconds, start, hit = 4, 0.35, 1.25
	if not actor then
		return seconds, nil
	end
	local from, to = Vector3.new(-34, 40, 4), Vector3.new(0, 4, 2)
	local function at(t: number): Vector3
		return from:Lerp(to, math.clamp((t - start) / (hit - start), 0, 1) ^ 1.25)
	end
	local zone = w.Ring(Color3.fromHex("ff3b30"))
	local ember, crater = w.Ring(Color3.fromHex("ff6a12")), w.Ring(Color3.fromHex("2b2130"))
	local impact = w.Impact(Vector3.zero, 10, { WALL, ROOF, WOOD, Color3.fromHex("4a3f52") }, true)
	local smoke: { Sprite }, fire: { Sprite } = {}, {}
	for i = 1, 8 do
		smoke[i] = w.Sprite(DUST, Color3.fromHex("6a5b78"))
	end
	for i = 1, 16 do
		fire[i] = w.Sprite(FIRE)
	end
	return seconds,
		function(t)
			w.House(t, hit, seconds)
			local age = t - hit
			impact(age)
			w.Shake(if age > 0 then 1.4 * (1 - age / 0.55) else 0)
			zone(if age < 0 then Vector3.zero else nil, 24, 0.25 + 0.35 * math.abs(math.sin(t * 9)))
			local hot = math.clamp(age * 12, 0, 1) * math.clamp((seconds - 0.7 - t) / 0.5, 0, 1)
			crater(if hot > 0 then Vector3.new(0, 0.05, 0) else nil, 20 * hot, 0)
			ember(if hot > 0 then Vector3.new(0, 0.12, 0) else nil, 14 * hot, 0)
			if age < 0 then
				actor.Place(CFrame.new(at(t)) * CFrame.Angles(t * 5, t * 7, 0), Vector3.one * scale)
			else
				actor.Place(HIDDEN)
			end
			-- rastro: cada chama nasce onde o meteoro estava e fica para trás; na cratera o fogo continua subindo
			for i, puff in fire do
				local p = (t * 2.4 + i / #fire) % 1
				local born = t - p / 2.4
				if born >= start and born < hit then
					puff(at(born) + Vector3.new(-0.5, 0.8, 0.5), 9 + 3 * p, p, 0.1 + 0.4 * p, i * 40)
				elseif born >= hit + 0.5 and born < seconds - 1.6 and i % 2 == 0 then
					local x = math.sin(i * 2.4) * 6
					puff(Vector3.new(x, 1.5 + 5 * p, 3), 5, p, 0.15 + 0.5 * p, i * 40)
				else
					puff(nil, 0, 0, 1)
				end
			end
			for i, puff in smoke do
				local p = (t * 1.3 + i / #smoke) % 1
				local born = t - p / 1.3
				local on = born >= start and born < hit
				puff(
					if on then at(born) + Vector3.new(0, 2, -1) else nil,
					7 + 6 * p,
					i / 4 % 1,
					0.35 + 0.65 * p,
					i * 70
				)
			end
		end
end

-- salta da poça, morde a casa no alto do arco e mergulha
local function shark(w: World): (number, ((number) -> ())?)
	local actor = w.Actor("Shark", 1.45)
	local seconds, leap, air = 3.4, 0.35, 1.3
	if not actor then
		return seconds, nil
	end
	local hit = leap + air * 0.62
	for i, ring in { { 18, FOAM }, { 15, WATER } } :: { any } do
		local pool = w.Block(Vector3.new(0.2, ring[1], ring[1]), ring[2], Enum.PartType.Cylinder)
		pool.CFrame = CFrame.new(-12, i * 0.12, 0) * CFrame.Angles(0, 0, math.pi / 2)
	end
	local pieces = w.Burst(12, { WALL, ROOF, WOOD }, Vector3.new(HOUSE_X, 5, 0))
	local drops = w.Burst(10, { WATER, FOAM }, Vector3.new(-12, 1, 0), true)
	local dive = w.Burst(8, { WATER, FOAM }, Vector3.new(20, 1, 0), true)
	local spray: { Sprite } = {}
	for i = 1, 6 do
		spray[i] = w.Sprite(DUST, if i % 2 == 0 then FOAM else Color3.fromHex("9fe6ff"))
	end
	local ripple = w.Ring(FOAM)
	local crash = w.Impact(Vector3.new(HOUSE_X, 0, 0), 6, { WALL, ROOF, WOOD }, false)
	local function bend(name: string, x: number, y: number, z: number)
		local bone = actor.Bones[name]
		if bone then
			bone.Transform = CFrame.Angles(0, 0, math.rad(z))
				* CFrame.Angles(0, math.rad(y), 0)
				* CFrame.Angles(math.rad(x), 0, 0)
		end
	end
	return seconds,
		function(t)
			w.House(t, hit, seconds)
			pieces(t - hit)
			drops(t - leap)
			dive(t - leap - air)
			crash(t - hit)
			-- jato de água na saída da poça
			local wet = (t - leap) / 0.8
			for i, puff in spray do
				local on = wet > 0 and wet < 1
				local side = (i - 3.5) * 1.6
				puff(
					if on
						then Vector3.new(-12 + side * (0.6 + wet), 1 + 12 * wet * (1 - wet) * (1 + i % 3 * 0.4), 2)
						else nil,
					5 + 5 * wet,
					i / 4 % 1,
					0.15 + 0.85 * wet,
					i * 60
				)
			end
			local wave = (t * 0.9) % 1
			ripple(Vector3.new(-12, 0.3, 0), 6 + 13 * wave, 0.35 + 0.65 * wave)
			local u = (t - leap) / air
			if u < 0 or u > 1 then
				actor.Place(HIDDEN)
				return
			end
			local slope = 88 * (1 - 2 * u) / 36
			actor.Place(
				CFrame.new(-14 + 36 * u, -10 + 88 * u * (1 - u), 0)
					* CFrame.Angles(0, math.rad(-12), 0)
					* CFrame.Angles(0, 0, math.atan(slope))
			)
			local open = math.clamp((t - hit + 0.4) / 0.25, 0, 1) * math.clamp((hit + 0.06 - t) / 0.08, 0, 1)
			local swim = t * 12
			bend("Body", 0, 0, 4 * math.sin(swim))
			bend("Head", 0, -17 * open, -8 * math.sin(swim + 0.5))
			bend("Jaw", 0, 44 * open, 0)
			bend("Tail1", 0, 0, 16 * math.sin(swim - 0.9))
			bend("Tail2", 0, 0, 27 * math.sin(swim - 1.9))
		end
end

-- paira, puxa o ar e sopra fogo na casa
local function dragon(w: World): (number, ((number) -> ())?)
	local scale = 1.15
	local actor = w.Actor("BabyDragon", scale)
	local seconds, start, stop, hit = 4, 0.9, 2.3, 1.9
	if not actor then
		return seconds, nil
	end
	local bones = DragonPose.bones(actor.Parts[1])
	local pieces = w.Burst(12, { WALL, ROOF, WOOD, FLAME[2] }, Vector3.new(HOUSE_X, 5, 0))
	local flames: { Sprite } = {}
	for i = 1, 22 do
		flames[i] = w.Sprite(FIRE)
	end
	local blast = w.Impact(Vector3.new(HOUSE_X, 0, 0), 8, { WALL, ROOF, WOOD }, true)
	local target = Vector3.new(HOUSE_X, 5, 0)
	return seconds,
		function(t)
			w.House(t, hit, seconds)
			pieces(t - hit)
			blast(t - hit)
			w.Shake(if t > hit then 0.8 * (1 - (t - hit) / 0.4) else 0)
			local breath = math.clamp((t - start + 0.45) / 0.14, 0, 1) * math.clamp((stop + 0.5 - t) / 0.2, 0, 1)
			local bob = math.sin(t / seconds * math.pi * 4) * 0.6
			local frame = CFrame.new(-13, 14 + bob, 0)
				* CFrame.Angles(0, math.rad(-18), 0)
				* CFrame.Angles(0, 0, math.rad(-14 * breath))
			actor.Place(frame)
			if bones then
				DragonPose.apply(bones, scale, t, breath, BoneClip.breath(DragonMotion.Breath, start, stop, t))
			end
			local mouth = (frame * CFrame.new(Vector3.new(5.6, 0.4, 0) * scale)).Position
			for i, flame in flames do
				local p = (t * 1.7 + i / #flames) % 1
				local born = t - p / 1.7
				local on = born >= start and born <= stop
				local sway = Vector3.new(0, math.sin(i * 2.4), math.cos(i * 2.4)) * 2 * p
				flame(if on then mouth:Lerp(target, p) + sway else nil, 3 + 8 * p, p, 0.05 + 0.4 * p * p, i * 50)
			end
		end
end

local SCENES: { [string]: Scene } = {
	Cow = cow,
	Meteor = meteor,
	Shark = shark,
	BabyDragon = dragon,
}

local STILL: { [string]: number } = { Cow = 0.7, Meteor = 1.45, Shark = 1.1, BabyDragon = 1.7 }

-- layer = onde ficam as imagens em quadros; ratio = largura / altura da prévia
local function world(root: Instance, houseX: number, layer: Frame, camera: Camera, ratio: number): World
	local eye = camera.CFrame
	local reach = 2 * math.tan(math.rad(FOV / 2))
	local function block(size: Vector3, color: Color3, shape: Enum.PartType?): Part
		local part = Instance.new("Part")
		part.Anchored = true
		part.Material = Enum.Material.SmoothPlastic
		part.Shape = shape or Enum.PartType.Block
		part.Size, part.Color, part.CFrame = size, color, HIDDEN
		part.Parent = root
		return part
	end
	-- a casa do jogo, com as cores do mapa
	local id = ReplicatedStorage:GetAttribute("MatchMap") :: string?
	local map = if id then CityWorld.map(id) else nil
	local house: Model? = nil
	if map then
		house = Builder.build((Templates :: any).House, map.Palette, 1, CFrame.identity)
		assert(house).Parent = root
	end
	local function sprite(sheet: Sheet, color: Color3?): Sprite
		local grid, cell = sheet[2], sheet[3] / sheet[2]
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Image = sheet[1]
		image.ImageRectSize = Vector2.new(cell, cell)
		image.ImageColor3 = color or Color3.new(1, 1, 1)
		image.AnchorPoint = Vector2.new(0.5, 0.5)
		image.Visible = false
		image.Parent = layer
		return function(at, size, frame, clear, turn)
			image.Visible = at ~= nil and clear < 1
			if at == nil then
				return
			end
			local spot = eye:PointToObjectSpace(at)
			local tall = -spot.Z * reach -- studs que cabem na altura, naquela distância
			image.Position = UDim2.fromScale(0.5 + spot.X / (tall * ratio), 0.5 - spot.Y / tall)
			image.Size = UDim2.fromScale(size / (tall * ratio), size / tall)
			local index = math.clamp(math.floor(frame * grid * grid), 0, grid * grid - 1)
			image.ImageRectOffset = Vector2.new(index % grid, index // grid) * cell
			image.ImageTransparency = clear
			image.Rotation = turn or 0
		end
	end
	local function ring(color: Color3)
		local disc = block(Vector3.one, color, Enum.PartType.Cylinder)
		disc.Material = Enum.Material.Neon
		return function(at: Vector3?, wide: number, clear: number)
			disc.Size = Vector3.new(0.2, math.max(wide, 0.1), math.max(wide, 0.1))
			disc.Transparency = clear
			disc.CFrame = if at then CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2) else HIDDEN
		end
	end
	local function burst(count: number, colors: { Color3 }, at: Vector3, ball: boolean?): (number) -> ()
		local list: { Part } = {}
		for i = 1, count do
			local size = 1.4 + i % 3 * 0.7
			list[i] = block(
				if ball then Vector3.one * size else Vector3.new(size, size * 0.6, size * 1.3),
				colors[i % #colors + 1],
				if ball then Enum.PartType.Ball else nil
			)
		end
		return function(age)
			for i, part in list do
				local angle = i * 2.4
				local reached = 9 + i % 4 * 4
				local y = at.Y + (18 + i % 3 * 7) * age - 32 * age * age
				part.CFrame = if age > 0
						and age < 1.6
						and y > -3
					then CFrame.new(at.X + math.cos(angle) * reached * age, y, at.Z + math.sin(angle) * reached * age)
						* CFrame.Angles(age * 7 + i, age * 5, 0)
					else HIDDEN
			end
		end
	end
	return {
		Block = block,
		Sprite = sprite,
		Ring = ring,
		Burst = burst,
		Shake = function(power)
			local k = math.max(power, 0)
			local now = os.clock() * 60
			camera.CFrame = eye * CFrame.new(math.sin(now) * k, math.cos(now * 1.3) * k, 0)
		end,
		-- pancada no chão: onda, poeira para os lados, pedaços e (blast) a explosão do jogo
		Impact = function(at, radius, colors, blast)
			local pieces = burst(12, colors, at + Vector3.new(0, 4, 0))
			local waves = { ring(Color3.fromHex("fff4dc")), ring(Color3.fromHex("ffb347")) }
			local dust: { Sprite } = {}
			for i = 1, 8 do
				dust[i] = sprite(DUST, Color3.fromHex("cdbba4"))
			end
			local fire = if blast then sprite(EXPLOSION) else nil
			return function(age)
				pieces(age)
				for i, wave in waves do
					local u = (age - (i - 1) * 0.1) / 0.6
					local on = u > 0 and u < 1
					wave(
						if on then at + Vector3.new(0, 0.1 + i * 0.05, 0) else nil,
						radius * 3.4 * (1 - (1 - u) ^ 2.6),
						0.15 + 0.85 * math.clamp(u, 0, 1)
					)
				end
				local u = age / 1.1
				for i, puff in dust do
					local angle = i / #dust * math.pi * 2
					local out = radius * (0.5 + 1.1 * ease(math.clamp(u, 0, 1)))
					puff(
						if u > 0 and u < 1
							then at + Vector3.new(math.cos(angle) * out, 1.5 + 2 * u, math.sin(angle) * out * 0.5)
							else nil,
						radius * (0.5 + 0.5 * u),
						i / 4 % 1,
						0.1 + 0.9 * u,
						i * 47
					)
				end
				if fire then
					local e = ObjectFxConfig.Explosion
					local p = age / e.Seconds
					fire(
						if p > 0 and p < 1 then at + Vector3.new(0, radius * e.Lift, 1) else nil,
						radius * e.Size,
						p,
						0
					)
				end
			end
		end,
		House = function(t, hit, seconds)
			if house then
				local rise = math.clamp((t - seconds + 0.6) / 0.5, 0, 1)
				local y = if t < hit then 0 elseif rise > 0 then -HOUSE_H * (1 - ease(rise)) else -500
				house:PivotTo(CFrame.new(houseX, y, 0) * CFrame.Angles(0, math.rad(150), 0)) -- frente (-Z) para a câmera
			end
		end,
		Actor = function(name, scale)
			return Kit.actor(name, root, scale)
		end,
	}
end

function EventPreview.has(id: string): boolean
	return SCENES[id] ~= nil
end

-- ids: uma cena, ou várias em sequência (SHARK & COW). fallback: arte que fica no lugar até o 3D começar (e se faltar modelo). As peças só são criadas quando o cartão aparece pela 1ª vez.
function EventPreview.new(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	ids: { string },
	fallback: ImageLabel?
): Preview
	local view = Instance.new("ViewportFrame")
	view.Name = "Preview"
	view.BackgroundColor3 = Color3.fromHex("8fd3ff") -- céu
	view.BorderSizePixel = 0
	view.Position = UDim2.fromOffset(x, y)
	view.Size = UDim2.fromOffset(w, h)
	view.Ambient = Color3.fromRGB(175, 178, 195)
	view.LightColor = Color3.fromRGB(255, 245, 235)
	view.LightDirection = Vector3.new(-0.4, -0.8, -0.6)
	view.ZIndex = 3
	view.ClipsDescendants = true
	view.Visible = false
	view.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 9)
	corner.Parent = view

	local reel: { { Root: WorldModel, Layer: Frame, Seconds: number, Step: (number) -> () } } = {}
	local built = false
	local function build()
		built = true
		local camera = Instance.new("Camera")
		camera.FieldOfView = FOV
		local far = math.max(TALL, WIDE * h / w) / (2 * math.tan(math.rad(FOV / 2)))
		camera.CFrame = CFrame.lookAt(Vector3.new(0, 7.5 + far * 0.22, far), Vector3.new(0, 7.5, 0))
		camera.Parent = view
		view.CurrentCamera = camera
		for _, id in ids do
			local root = Instance.new("WorldModel")
			local layer = Instance.new("Frame")
			layer.Name = "Sprites"
			layer.BackgroundTransparency = 1
			layer.Size = UDim2.fromScale(1, 1)
			layer.Visible = false
			layer.Parent = view
			local set = world(root, if id == "Shark" or id == "BabyDragon" then HOUSE_X else 0, layer, camera, w / h)
			-- chão: esconde quem sai da poça e a casa que volta a subir
			set.Block(Vector3.new(90, 40, 40), Color3.fromHex("6fc24f")).CFrame = CFrame.new(0, -20, 0)
			local seconds, step = SCENES[id](set)
			if step then
				table.insert(reel, { Root = root, Layer = layer, Seconds = seconds, Step = step })
			else
				root:Destroy()
				layer:Destroy()
			end
		end
	end

	local loop: RBXScriptConnection? = nil
	local clock = 0
	local shown: { Root: WorldModel, Layer: Frame }? = nil
	local function stop()
		if loop then
			loop:Disconnect()
			loop = nil
		end
	end
	view.Destroying:Once(stop)
	return {
		Frame = view,
		Start = function()
			if loop then
				return
			end
			if not built then
				build()
			end
			local total = 0
			for _, scene in reel do
				total += scene.Seconds
			end
			if total == 0 then -- malhas ainda não chegaram: fica a arte e tenta na próxima vez
				built = false
				view:ClearAllChildren()
				corner = Instance.new("UICorner")
				corner.CornerRadius = UDim.new(0, 9)
				corner.Parent = view
				return
			end
			view.Visible = true
			if fallback then
				fallback.Visible = false
			end
			if GuiService.ReducedMotionEnabled then -- menos movimento: uma foto do ataque
				reel[1].Root.Parent = view
				reel[1].Layer.Visible = true
				reel[1].Step(STILL[ids[1]])
				return
			end
			loop = RunService.RenderStepped:Connect(function(dt)
				clock = (clock + dt) % total
				local t = clock
				for _, scene in reel do
					if t < scene.Seconds then
						if shown ~= scene then
							if shown then
								shown.Root.Parent = nil
								shown.Layer.Visible = false
							end
							shown = scene
							scene.Root.Parent = view
							scene.Layer.Visible = true
						end
						scene.Step(t)
						return
					end
					t -= scene.Seconds
				end
			end)
		end,
		Stop = stop,
	}
end

return EventPreview

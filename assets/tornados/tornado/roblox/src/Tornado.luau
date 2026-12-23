--!strict
-- Tornado (tempestade) novo. Protótipo (não é código do jogo).
-- O corpo é só vento pintado (src/corpo.py): camadas de pinceladas transparentes, uma dentro da outra, cada vez mais ralas para fora.
-- Todas usam a mesma hélice e a mesma espinha de ossos; muda só o raio e a velocidade, então nada se atravessa.
local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local concept = require(script.Parent.Conceito) :: any
local data = require(script.Parent.Dados) :: any
local wind = require(script.Parent.Vento) :: any -- pinceladas com fundo transparente (src/vento.py)
local shape = require(script.Parent.Corpo) :: any -- corpo e fios de vento (src/corpo.py)

local ASPECT = concept.forma.raio_boca
local K = 2 * math.pi * concept.forma.voltas -- giro das faixas do pé à boca (rad)
local sign = concept.assinatura
local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end
local LOOP = 8
-- raio (em bocas) em cada altura
local function profile(s: number): number
	local list = concept.perfil
	for i = 2, #list do
		local a, b = list[i - 1], list[i]
		if s <= b[1] then
			return a[2] + (b[2] - a[2]) * (s - a[1]) / (b[1] - a[1])
		end
	end
	return list[#list][2] * s ^ 0.9
end
local CUT = 0.02 -- com Transparency 0 o Roblox ignora o recorte da textura; com 0,02 ele respeita
local SKIRT = 6
local LEAVES, LITE_LEAVES = sign.soltas, math.ceil(sign.soltas / 3) -- tábuas e pedras; no tornado leve
local SPINS = { 0.65, 1, 0.85 } -- voltas/s de cada camada: faixas, riscos, véu
local BONES = 10 -- ossos do pé à boca: a curva é dividida entre eles
local BACK_AWAY = 0.3 -- quanto o fundo escuro fica atrás do vento claro, em alturas
-- casca = trecho do funil com a textura de poeira recortada
local SHELL = 0.52
local WHITE, LIGHT = rgb(concept.rastros.claro), rgb(concept.rastros.medio)
local CLODS, LITE_CLODS, PILE = 18, 6, 0.5 -- torrões de areia: PILE = parte que fica amontoada no pé; o resto salta e cai
-- jatos: pontos que rodam e soltam partícula para trás, na direção do giro
local PUFF = "rbxassetid://70620148242875" -- fumaça já publicada do jogo (Ashfall)
local JETS = 3 -- pontos no pé que rodam e soltam poeira
-- Sopro: o que SAI do tornado. Pontos que rodam no funil e soltam névoa macia para fora; ela fica no ar, não gira junto.
--   S = altura; R = raio em bocas; Up/Out = quanto sobe/abre em relação ao giro; Size e Speed em alturas; Alpha = transparência mais forte
type Spout = { S: number, R: number, Count: number, Turns: number, Up: number, Out: number, Rate: number, Life: number, Speed: number, Size: { number }, Alpha: number, Squash: number, Rise: number, Dust: boolean, Cloud: boolean? }
local breath: { Spout } = {
	{ S = 1.07, R = 1.28, Count = 8, Turns = 0.22, Up = 0.1, Out = 0.6, Rate = 10, Life = 1.7, Speed = 0.16, Size = { 0.13, 0.27, 0.22 }, Alpha = 0.42, Squash = 0, Rise = 0.02, Dust = false, Cloud = true }, -- nuvem de tempestade em volta da boca
	{ S = 1.03, R = 1.25, Count = 4, Turns = 0.75, Up = 1.3, Out = 0.95, Rate = 13, Life = 0.95, Speed = 0.62, Size = { 0.09, 0.31, 0.14 }, Alpha = 0.42, Squash = 1.1, Rise = 0.1, Dust = false }, -- boca
	-- poeira que nasce dentro das faixas e se solta: tapa a linha entre o corpo e o ar
	{ S = 0.84, R = 0.98, Count = 3, Turns = 0.9, Up = 0.25, Out = 0.3, Rate = 16, Life = 0.7, Speed = 0.4, Size = { 0.1, 0.22, 0.1 }, Alpha = 0.55, Squash = 0.8, Rise = 0.03, Dust = false },
	{ S = 0.6, R = 1, Count = 3, Turns = 0.95, Up = 0.3, Out = 0.35, Rate = 15, Life = 0.65, Speed = 0.32, Size = { 0.08, 0.18, 0.08 }, Alpha = 0.55, Squash = 0.8, Rise = 0.03, Dust = false },
	{ S = 0.34, R = 1.05, Count = 2, Turns = 1, Up = 0.35, Out = 0.35, Rate = 13, Life = 0.6, Speed = 0.22, Size = { 0.05, 0.12, 0.05 }, Alpha = 0.55, Squash = 0.7, Rise = 0.03, Dust = true },
	{ S = 0.03, R = 0.75, Count = 4, Turns = 0.8, Up = 0.35, Out = 0.9, Rate = 12, Life = 1.7, Speed = 0.42, Size = { 0.06, 0.14, 0.2 }, Alpha = 0.32, Squash = 0, Rise = 0.035, Dust = true }, -- nuvem do pé
}
local BOLT, BOLT_EVERY, BOLT_LIFE = rgb(concept.raio), 1.1, 0.26 -- raios: cada um pisca a cada tantos segundos, em outro lado do corpo
local FLINGS, LITE_FLINGS, FLING_TIME = 6, 2, 1.8 -- fitas que escapam da boca, já do lado de fora dela e se desfazem no ar
local blow = concept.sopro
local NODES = { 0, 0.2, 0.4, 0.6, 0.8, 1 }

-- Instabilidade do corpo. Tudo gira em volta do pé, que fica preso; frações da altura H.
--   Orbit: quanto o topo sai do eixo. Curve: >1 dobra só no alto. Twist: atraso do topo em relação ao pé (rad): 0 = pião, 4 = saca-rolha.
--   Rate: voltas/s do corpo. Rim: inclinação da boca (rad), que roda como prato bambo a RimRate voltas/s. Gust: 0 = constante, 1 = vem em trancos.
--   Up: 0..1, quanto a boca fica reta e perto do eixo mesmo com o corpo serpenteando.
export type Style = { Orbit: number, Curve: number, Twist: number, Rate: number, Rim: number, RimRate: number?, Gust: number, Up: number? }
local Tornado = {}
local templates: { [string]: MeshPart } = {}
local layersOf: { [string]: number } = {}
local boltAt: { [string]: number } = {} -- altura do meio de cada raio

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- faixa do cone de SHELL a 1 com uma volta de textura; flip = virada para dentro
local function shellMesh(name: string, image: EditableImage, flip: boolean)
	local mesh = AssetService:CreateEditableMesh()
	local cols, rows = 28, 4
	local mid = (1 + SHELL) / 2
	local v, u, n = {}, {}, {}
	for j = 0, rows do
		local s = SHELL ^ (1 - j / rows)
		for i = 0, cols do
			local a = 2 * math.pi * i / cols
			local id = j * (cols + 1) + i
			v[id] = mesh:AddVertex(Vector3.new(s ^ 1.5 * math.cos(a), s - mid, -s ^ 1.5 * math.sin(a)))
			u[id] = mesh:AddUV(Vector2.new(i / cols, 1 - j / rows))
			n[id] = mesh:AddNormal(Vector3.new(math.cos(a), 0.6, -math.sin(a)).Unit) -- puxada para cima: luz parecida em volta toda
		end
	end
	for j = 0, rows - 1 do
		for i = 0, cols - 1 do
			local a = j * (cols + 1) + i
			local b, c, d = a + 1, a + cols + 2, a + cols + 1
			for _, t in { { a, b, c }, { a, c, d } } do
				if flip then
					t[2], t[3] = t[3], t[2]
				end
				local f = mesh:AddTriangle(v[t[1]], v[t[2]], v[t[3]])
				mesh:SetFaceNormals(f, { n[t[1]], n[t[2]], n[t[3]] })
				mesh:SetFaceUVs(f, { u[t[1]], u[t[2]], u[t[3]] })
			end
		end
	end
	local fixed = AssetService:CreateEditableMeshAsync(Content.fromObject(mesh), { FixedSize = true })
	mesh:Destroy()
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(fixed), { CollisionFidelity = Enum.CollisionFidelity.Box })
	part.TextureContent = Content.fromObject(image)
	part.Transparency = CUT
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Name = name
	templates[name] = part
	data.Malhas[name] = { Centro = { 0, mid, 0 }, Tamanho = { part.Size.X, part.Size.Y, part.Size.Z } }
end

-- malha com ossos: cada ponto segue os dois ossos vizinhos da sua altura, no jogo de ossos da sua camada
local function boned(name: string, image: EditableImage)
	local m = shape[name]
	local layers = 0
	for _, l in m.L do
		layers = math.max(layers, l + 1)
	end
	layersOf[name] = layers
	local mesh = AssetService:CreateEditableMesh()
	local bones, v, n, u = {}, {}, {}, {}
	local bolt = string.sub(name, 1, 4) == "Raio" -- peça rígida: com ossos nos raios, 16 tornados caíam de 47 para 6 fps
	if bolt then
		layersOf[name], layers = 0, 0
		local sum = 0
		for i = 2, #m.V, 3 do
			sum += m.V[i]
		end
		boltAt[name] = sum / (#m.V / 3)
	end
	for l = 0, layers - 1 do
		for b = 0, BONES do
			bones[l * 100 + b] = mesh:AddBone({ Name = `Osso{l}_{b}`, CFrame = CFrame.new(0, b / BONES - 0.5, 0), Virtual = false })
		end
	end
	for i = 1, #m.V / 3 do
		local j = i * 3 - 2
		local s = m.V[j + 1]
		v[i] = mesh:AddVertex(Vector3.new(m.V[j], s - 0.5, m.V[j + 2]))
		n[i] = mesh:AddNormal(Vector3.new(m.N[j], m.N[j + 1], m.N[j + 2]))
		u[i] = mesh:AddUV(Vector2.new(m.U[i * 2 - 1], m.U[i * 2]))
		if not bolt then
			local f = math.clamp(s, 0, 0.9999) * BONES
			local b = math.floor(f)
			local id = m.L[i] * 100 + b
			mesh:SetVertexBones(v[i], { bones[id], bones[id + 1] })
			mesh:SetVertexBoneWeights(v[i], { 1 - (f - b), f - b })
		end
	end
	for i = 1, #m.T, 3 do
		local a, b, c = m.T[i] + 1, m.T[i + 1] + 1, m.T[i + 2] + 1
		local f = mesh:AddTriangle(v[a], v[b], v[c])
		mesh:SetFaceNormals(f, { n[a], n[b], n[c] })
		mesh:SetFaceUVs(f, { u[a], u[b], u[c] })
	end
	local fixed = AssetService:CreateEditableMeshAsync(Content.fromObject(mesh), { FixedSize = true })
	mesh:Destroy()
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(fixed), { CollisionFidelity = Enum.CollisionFidelity.Box })
	if bolt then
		part.Material, part.Color, part.Transparency = Enum.Material.Neon, BOLT, 0
	else
		part.TextureContent = Content.fromObject(image)
		part.Transparency = CUT
	end
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Name = name
	templates[name] = part
end

function Tornado.load()
	local img = shape.Imagem
	local paint = AssetService:CreateEditableImage({ Size = Vector2.new(img.L, img.A) })
	paint:WritePixelsBuffer(Vector2.zero, paint.Size, EncodingService:Base64Decode(buffer.fromstring(img.Dados)))
	for _, name in shape.Grupos do
		boned(name, paint)
	end
	local images: { [string]: EditableImage } = {}
	for name, t in data.Texturas do
		local image = AssetService:CreateEditableImage({ Size = Vector2.new(t.L, t.A) })
		image:WritePixelsBuffer(Vector2.zero, image.Size, EncodingService:Base64Decode(buffer.fromstring(t.Dados)))
		images[name] = image
	end
	local dust = AssetService:CreateEditableImage({ Size = Vector2.new(wind.L, wind.A) })
	dust:WritePixelsBuffer(Vector2.zero, dust.Size, EncodingService:Base64Decode(buffer.fromstring(wind.Poeira)))
	for name, m in data.Malhas do
		local mesh = AssetService:CreateEditableMesh()
		local v, n, u = {}, {}, {}
		for i = 1, #m.V / 3 do
			local j = i * 3 - 2
			v[i] = mesh:AddVertex(Vector3.new(m.V[j] - m.Centro[1], m.V[j + 1] - m.Centro[2], m.V[j + 2] - m.Centro[3])) -- o MeshPart não recentraliza sozinho
			n[i] = mesh:AddNormal(Vector3.new(m.N[j], m.N[j + 1], m.N[j + 2]))
			u[i] = mesh:AddUV(Vector2.new(m.U[i * 2 - 1], m.U[i * 2]))
		end
		for i = 1, #m.T, 3 do
			local a, b, c = m.T[i] + 1, m.T[i + 1] + 1, m.T[i + 2] + 1
			local f = mesh:AddTriangle(v[a], v[b], v[c])
			mesh:SetFaceNormals(f, { n[a], n[b], n[c] })
			mesh:SetFaceUVs(f, { u[a], u[b], u[c] })
		end
		-- malha dinâmica reserva memória para o tamanho máximo; a cópia fixa ocupa só o que usa
		local fixed = AssetService:CreateEditableMeshAsync(Content.fromObject(mesh), { FixedSize = true })
		mesh:Destroy()
		local part = AssetService:CreateMeshPartAsync(
			Content.fromObject(fixed),
			{ CollisionFidelity = Enum.CollisionFidelity.Box }
		)
		part.TextureContent = Content.fromObject(images[m.Textura])
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.CastShadow = false
		part.Name = name
		templates[name] = part
	end
	shellMesh("CascaPo", dust, true) -- a onda abre rente ao chão: quem olha de cima vê o lado de dentro
end

type Jet = { Part: BasePart, Phase: number, Def: Spout? }
type Fling = { Part: BasePart, Trail: Trail, A: Attachment, B: Attachment, I: number, Lap: number }
type Skin = { Bones: { Bone }, Layer: number }
type Piece = { Part: MeshPart, I: number, N: number, C: number, Mid: Vector3, Ext: Vector3, T: number, Shell: boolean }
export type Estado = {
	Folder: Model,
	Skins: { Skin },
	Skirt: { Piece },
	Births: { Vector3 },
	Leaves: { Piece },
	Clods: { Piece },
	Height: number,
	Pos: Vector3,
	Off: { Vector3 },
	Vel: { Vector3 },
	Resize: boolean,
	Style: Style,
	Parts: { BasePart },
	Frames: { CFrame },
	Jets: { Jet },
	Flings: { Fling },
}

function Tornado.new(height: number, lite: boolean, _seed: number): Estado
	height *= concept.forma.escala -- porte visual acima da altura pedida
	local folder = Instance.new("Model")
	folder.Name = "Tornado"
	local parts: { BasePart } = {}
	local function piece(name: string, i: number, n: number, c: number): Piece
		local part = templates[name]:Clone()
		part.Parent = folder
		table.insert(parts, part)
		local m = data.Malhas[name]
		return {
			Part = part, I = i, N = n, C = c,
			Mid = Vector3.new(m.Centro[1], m.Centro[2], m.Centro[3]), Ext = Vector3.new(m.Tamanho[1], m.Tamanho[2], m.Tamanho[3]), T = 0, Shell = name == "CascaPo",
		}
	end
	-- corpo: uma malha por grupo de desenho; quem se mexe são os ossos
	local skins: { Skin } = {}
	for _, name in shape.Grupos do
		local part = templates[name]:Clone()
		part.Size *= height
		for l = 0, layersOf[name] - 1 do
			local bones = {}
			for b = 0, BONES do
				local bone = Instance.new("Bone")
				bone.Name, bone.CFrame = `Osso{l}_{b}`, CFrame.new(0, (b / BONES - 0.5) * height, 0)
				bone.Parent = part
				bones[b + 1] = bone
			end
			table.insert(skins, { Bones = bones, Layer = l + 1 })
		end
		part.Parent = folder
		table.insert(parts, part)
	end
	local skirt, leaves = {}, {}
	for i = 0, SKIRT - 1 do
		table.insert(skirt, piece("Saia", i, SKIRT, i * 2.39996))
	end
	for i = 0, 3 do
		table.insert(skirt, piece("CascaPo", i, 4, i * 2.39996))
	end
	local loose = if lite then LITE_LEAVES else LEAVES
	for i = 0, loose - 1 do
		table.insert(leaves, piece(if i % 3 == 2 then "Pedra" else "Assinatura", i, loose, i * 0.5698 * 2 * math.pi))
	end
	local clods, clodCount = {}, if lite then LITE_CLODS else CLODS
	for i = 0, clodCount - 1 do
		table.insert(clods, piece("Torrao", i, clodCount, i * 2.39996))
	end
	local function point(): Part
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, false, false, 1
		p.Size = Vector3.one * 0.2
		p.Parent = folder
		return p
	end
	local spouts: { Jet }, flings: { Fling } = {}, {}
	local function streamer(width: number, life: number, color: Color3, clear: number): (Part, Trail)
		local p = point()
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = Vector3.new(0, width * height / 2, 0), Vector3.new(0, -width * height / 2, 0)
		a.Parent, b.Parent = p, p
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a, b
		trail.Color = ColorSequence.new(color)
		trail.Lifetime, trail.MinLength, trail.LightInfluence = life, 0.05, 0.25
		trail.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.25, 1), NumberSequenceKeypoint.new(0.5, 0.7), NumberSequenceKeypoint.new(1, 0),
		})
		trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, clear), NumberSequenceKeypoint.new(0.6, clear + 0.1), NumberSequenceKeypoint.new(1, 1) })
		trail.Parent = p
		return p, trail
	end
	for i = 1, if lite then 1 else JETS do
		local p = point()
		local e = Instance.new("ParticleEmitter")
		e.Texture = PUFF
		e.Color = ColorSequence.new(rgb(concept.jato.nasce), rgb(concept.jato.morre))
		e.Rate, e.Lifetime = 13, NumberRange.new(0.55, 0.95)
		e.Speed, e.Drag = NumberRange.new(height * 0.13, height * 0.22), 1.5
		e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Front, Vector2.new(40, 40)
		e.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.06 * height, 0.02 * height), NumberSequenceKeypoint.new(0.35, 0.16 * height, 0.05 * height), NumberSequenceKeypoint.new(1, 0),
		})
		e.Transparency = NumberSequence.new(0.08) -- some encolhendo, não borrando
		e.LightInfluence, e.Brightness = 0.4, 1.3
		e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(30, 90)
		e.Parent = p
		table.insert(spouts, { Part = p, Phase = 2 * math.pi * i / JETS })
	end
	for i = 0, (if lite then LITE_FLINGS else FLINGS) - 1 do
		local p, trail = streamer(0.026, 0.6, if i % 3 == 2 then LIGHT else WHITE, 0.2)
		table.insert(flings, { Part = p, Trail = trail, A = trail.Attachment0 :: Attachment, B = trail.Attachment1 :: Attachment, I = i, Lap = -1 })
	end
	for _, d in breath do
		for i = 1, if lite then 1 else d.Count do
			local p = point()
			local e = Instance.new("ParticleEmitter")
			e.Texture = PUFF
			e.Color = if d.Cloud then ColorSequence.new(rgb(concept.nuvem.nasce), rgb(concept.nuvem.morre)) elseif d.Dust then ColorSequence.new(rgb(concept.jato.nasce), rgb(concept.jato.morre)) else ColorSequence.new(rgb(blow.nasce), rgb(blow.morre))
			e.Rate, e.Lifetime = d.Rate * (if d.Dust or d.Cloud then blow.poeira else blow.vento), NumberRange.new(d.Life * 0.7, d.Life)
			e.Speed, e.Drag = NumberRange.new(d.Speed * 0.75 * height, d.Speed * height), 1.4
			e.Acceleration = Vector3.new(0, d.Rise * height, 0)
			e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Front, if d.Cloud then Vector2.new(75, 75) else Vector2.new(16, 16) -- a nuvem espalha, senão vira rolinho
			e.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, d.Size[1] * height), NumberSequenceKeypoint.new(0.4, d.Size[2] * height, (if d.Cloud then 0.1 else 0.05) * height), NumberSequenceKeypoint.new(1, d.Size[3] * height),
			})
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.18, d.Alpha), NumberSequenceKeypoint.new(1, 1) })
			e.LightInfluence, e.Brightness = 0.4, 1.3
			if d.Squash > 0 then
				e.Orientation, e.Squash = Enum.ParticleOrientation.VelocityParallel, NumberSequence.new(d.Squash)
			else
				e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(20, 70)
			end
			e.Parent = p
			table.insert(spouts, { Part = p, Phase = 2 * math.pi * i / d.Count + d.S * 5, Def = d })
		end
	end
	-- por último na lista: a ordem das peças é a ordem em que update escreve os CFrames
	for _, f in flings do
		table.insert(parts, f.Part)
	end
	for _, j in spouts do
		table.insert(parts, j.Part)
	end
	folder.Parent = workspace
	local off, vel = {}, {}
	for i in NODES do
		off[i], vel[i] = Vector3.zero, Vector3.zero
	end
	return {
		Folder = folder, Skins = skins, Skirt = skirt, Births = {}, Leaves = leaves, Clods = clods, Height = height, Pos = Vector3.zero,
		Off = off, Vel = vel, Resize = true, Style = concept.estilo, Parts = parts, Frames = table.create(#parts), Jets = spouts, Flings = flings,
	}
end

function Tornado.update(tor: Estado, pos: Vector3, t: number, dt: number)
	local H, R = tor.Height, tor.Height * ASPECT
	-- cada altura atrasa conforme a velocidade, com mola própria: o topo é mais mole e passa do ponto ao frear
	local vel = if dt > 0 then (pos - tor.Pos) / dt else Vector3.zero
	if (pos - tor.Pos).Magnitude > H / 2 then -- teleporte: não estica o corpo nem deixa poeira solta para trás
		vel = Vector3.zero
		table.clear(tor.Births)
	elseif vel.Magnitude > H * 1.2 then
		vel = vel.Unit * H * 1.2
	end
	tor.Pos = pos
	for i, h in NODES do
		if i > 1 then
			local w, goal = 10 / (0.6 + 0.7 * h), vel * -0.34 * h ^ 1.25
			local x, v, left = tor.Off[i], tor.Vel[i], math.min(dt, 0.1)
			while left > 0 do
				local d = math.min(left, 1 / 120)
				v += (w * w * (goal - x) - 2 * 0.32 * w * v) * d
				x += v * d
				left -= d
			end
			tor.Off[i], tor.Vel[i] = x, v
		end
	end
	local k = 2 * math.pi * t / LOOP
	local st = tor.Style
	local swing = 2 * math.pi * st.Rate * t
	-- trancos: duas ondas lentas fora de compasso, para o balanço crescer e acalmar sem ritmo fixo
	local gust = 1 - st.Gust * (0.5 + 0.3 * math.sin(1.9 * t) + 0.2 * math.sin(3.1 * t + 1))
	local up = st.Up or 0
	local function spine(h: number): Vector3
		local calm = 1 - 0.6 * up * smooth(0.5, 1, h) -- o corpo serpenteia no meio; a boca quase não sai do eixo
		local o, w = st.Orbit * H * h ^ st.Curve * gust * calm, swing - st.Twist * h
		local a = 0.042 * H * h ^ 0.8 * (1 - 0.3 * h)
		local f = math.min(h, 0.999) * 5
		local i = math.floor(f)
		return tor.Off[i + 1]:Lerp(tor.Off[i + 2], f - i)
			+ Vector3.new(o * math.cos(w), 0, -o * math.sin(w))
			+ Vector3.new(
				a * (math.sin(3 * k - 4.2 * h) + 0.5 * math.sin(2 * k - 2 * h + 1)),
				0,
				-a * (0.8 * math.cos(3 * k - 4.2 * h) + 0.5 * math.sin(2 * k - 2.4 * h))
			)
	end
	-- tabela da espinha: 11 alturas por quadro, em vez de recalcular por peça
	local line = table.create(11)
	for i = 0, 10 do
		line[i + 1] = spine(i / 10)
	end
	local function at(h: number): (Vector3, CFrame)
		local f = math.clamp(h, 0, 0.999) * 10
		local i = math.floor(f)
		local slope = (line[i + 2] - line[i + 1]) / (H / 10)
		if up > 0 then -- perto da boca, só a inclinação de andar tomba a peça; a curva do balanço não
			local j = math.min(math.floor(f / 2), 4)
			local lean = (tor.Off[j + 2] - tor.Off[j + 1]) / (H / 5)
			slope = lean + (slope - lean) * (1 - up * smooth(0.35, 0.75, h))
		end
		return line[i + 1]:Lerp(line[i + 2], f - i), CFrame.fromRotationBetweenVectors(Vector3.yAxis, (Vector3.yAxis + slope * 0.6).Unit)
	end
	local n = 0
	local function put(p: Piece, hc: number, q: number, h: number, phi: number, roll: CFrame, alpha: number, from: Vector3?)
		local c, tilt = at(hc)
		if st.Rim > 0 then -- o eixo da inclinação roda; perto do pé não inclina nada
			local w = 2 * math.pi * (st.RimRate or st.Rate) * t - st.Twist * 0.8 -- uma fase só: a boca balança inteira, como um prato
			tilt *= CFrame.fromAxisAngle(Vector3.new(math.sin(w), 0, math.cos(w)), st.Rim * hc ^ 2 / 0.6 * gust)
		end
		local pivot = Vector3.new(0, hc * H, 0)
		local scale = Vector3.new(q, h, q)
		n += 1
		tor.Frames[n] = CFrame.new((from or pos) + c + pivot) * tilt * roll * CFrame.new(-pivot) * CFrame.Angles(0, phi, 0) * CFrame.new(p.Mid * scale)
		if tor.Resize then
			p.Part.Size = p.Ext * scale
		end
		local tr = if p.Shell then CUT + (1 - CUT) * (1 - alpha) else 1 - alpha
		if math.abs(tr - p.T) > 0.04 or (tr ~= p.T and (tr == 0 or tr == 1)) then
			p.T = tr
			p.Part.Transparency = tr
		end
	end
	-- osso = altura da espinha + inclinação + giro. O mesmo giro em todos: a hélice nunca torce nem rasga
	local mid = pos + Vector3.new(0, H / 2, 0)
	-- transparentes são desenhados do mais longe para o mais perto, pela geometria já deformada: o fundo escuro recua no rumo da câmera
	local away = (mid - workspace.CurrentCamera.CFrame.Position).Unit * (BACK_AWAY * H)
	local poses = {}
	for l, turns in SPINS do
		local turn = CFrame.Angles(0, 2 * math.pi * turns * t, 0)
		poses[l] = table.create(BONES + 1)
		for b = 1, BONES + 1 do
			local h = (b - 1) / BONES
			local c, tilt = at(h)
			if st.Rim > 0 then -- a boca balança de leve, como um prato
				local w = 2 * math.pi * (st.RimRate or st.Rate) * t - st.Twist * 0.8
				tilt *= CFrame.fromAxisAngle(Vector3.new(math.sin(w), 0, math.cos(w)), st.Rim * h ^ 2 / 0.6 * gust)
			end
			poses[l][b] = CFrame.new(c) * tilt * turn
		end
	end
	for i, name in shape.Grupos do
		n += 1
		local bolt = tonumber(string.match(name, "^Raio(%d)"))
		if not bolt then
			tor.Frames[n] = CFrame.new(if i == 1 then mid + away else mid)
			continue
		end
		-- raio: pisca duas vezes e some; a cada volta sai de outro lado. Apagado, fica debaixo do chão
		local cycle = t / BOLT_EVERY + bolt * 0.37
		local lap = math.floor(cycle)
		local u = (cycle - lap) * BOLT_EVERY / BOLT_LIFE
		if (u < 0.45 or (u > 0.6 and u < 1)) and (lap * 7 + bolt * 3) % 5 ~= 0 then -- às vezes falha: sem ritmo fixo
			local b = math.round(boltAt[name] * BONES)
			local rest = CFrame.new(0, (b / BONES - 0.5) * H, 0)
			local turn = CFrame.Angles(0, lap * 2.4 + bolt * 2.1 - 2 * math.pi * SPINS[2] * t * 0.75, 0) -- quase parado enquanto está aceso
			tor.Frames[n] = CFrame.new(mid) * rest * poses[2][b + 1] * turn * rest:Inverse()
		else
			tor.Frames[n] = CFrame.new(mid - Vector3.new(0, 20 * H, 0))
		end
	end
	for _, skin in tor.Skins do
		local pose = poses[skin.Layer]
		for b, bone in skin.Bones do
			bone.Transform = pose[b]
		end
	end
	for i, p in tor.Skirt do
		local u = (p.I / p.N + t * 0.75) % 1
		if not tor.Births[i] or u < 0.05 then
			tor.Births[i] = pos -- a poeira fica (em parte) onde nasceu
		end
		if p.Part.Name == "CascaPo" then -- onda de poeira: a mesma casca, baixa, abrindo rente ao chão
			put(p, 0, (0.09 + 0.45 * u ^ 0.7) * H, (0.1 + 0.16 * u) * H, p.C + 7 * u ^ 0.8, CFrame.new(0, -0.5 * (0.1 + 0.16 * u) * H, 0),
				smooth(0, 0.12, u) * (1 - smooth(0.55, 1, u)), pos:Lerp(tor.Births[i], 0.55))
			continue
		end
		put(p, 0, (1.2 + 3.9 * u ^ 0.8) * H / 10, (0.8 + 1.5 * math.sin(math.pi * u * 0.62)) * H / 10, p.C + 5.5 * u ^ 0.8, CFrame.identity,
			smooth(0, 0.12, u) * (1 - smooth(0.72, 1, u)), pos:Lerp(tor.Births[i], 0.55))
	end
	for _, p in tor.Leaves do
		n += 1
		local i = p.I
		-- soltas: mais folhas no alto, onde o jogador olha; uma em cada quatro é fio de capim (mesma malha, fina e comprida)
		local u = (i * 0.7549 + t / 4) % 1
		local s = 0.3 + 0.84 * u ^ 0.75
		local far = 1.45 + 0.25 * (i * 0.382 % 1)
		local th = K * s + p.C + 2 * math.pi * 0.7 * t
		local r = (profile(math.min(s, 1)) * far * (1 + 0.5 * math.max(s - 0.95, 0)) + 0.09) * R
		local size = sign.tamanho * (0.044 + 0.028 * (i * 0.73 % 1)) * H * smooth(0, 0.1, u) * (1 - smooth(0.9, 1, u)) + 0.01
		local blade = sign.finas and i % 4 == 3
		tor.Frames[n] = CFrame.new(pos + at(s) + Vector3.new(r * math.cos(th), s * H, -r * math.sin(th)))
			* CFrame.Angles(0, th + math.pi / 2, 0)
			* CFrame.Angles(0.7 * math.sin(2 * (2 + i % 2) * k + i), 0, 0)
			* CFrame.Angles(0, 0, -0.5 * math.sin(4 * k + i * 2))
		if p.Part.Name == "Pedra" then
			size *= 0.62
		end
		p.Part.Size = p.Ext * size * (if blade then Vector3.new(1.5, 1, 0.34) else Vector3.one)
	end
	for i, p in tor.Clods do -- sobem num pulo e caem: areia pesa, não flutua
		n += 1
		if p.I < p.N * PILE then -- amontoado: roda devagar em volta do pé, meio enterrado
			local th, r = p.C + 1.6 * t, (0.08 + 0.12 * (p.I * 0.618 % 1)) * H
			local size = (0.05 + 0.035 * (p.I * 0.382 % 1)) * H
			tor.Frames[n] = CFrame.new(pos + Vector3.new(r * math.cos(th), size * (0.25 + 0.2 * math.sin(5 * t + i)), -r * math.sin(th))) * CFrame.Angles(i, th, i * 2)
			p.Part.Size = p.Ext * size
			continue
		end
		local cycle = p.I / p.N + t / 0.95
		local u = cycle % 1
		local key = 100 + i
		if not tor.Births[key] or u < 0.05 then
			tor.Births[key] = pos
		end
		local lap = math.floor(cycle) -- cada pulo sai de um lado, com outra altura
		local th = p.C + lap * 1.7 + 3.2 * u
		local r = (0.08 + 0.25 * u) * H
		local y = 0.62 * u * (1 - u) * (0.55 + 0.45 * math.abs(math.sin(i * 5 + lap * 2.3))) * H
		local size = (0.032 + 0.028 * (i * 0.73 % 1)) * H * smooth(0, 0.12, u) * (1 - smooth(0.88, 1, u)) + 0.01
		tor.Frames[n] = CFrame.new(pos:Lerp(tor.Births[key], 0.7) + Vector3.new(r * math.cos(th), y + size * 0.5, -r * math.sin(th))) * CFrame.Angles(9 * u + i, th, 4 * u)
		p.Part.Size = p.Ext * size
	end
	-- pontas dos rastros: -Z aponta para onde a ponta anda, Y acompanha a parede do funil e abre na boca
	local function ride(s: number, r: number, th: number, open: number): CFrame
		local c = at(math.min(s, 1.05))
		local out = Vector3.new(math.cos(th), 0, -math.sin(th))
		local ahead = Vector3.new(-math.sin(th), 0, -math.cos(th))
		return CFrame.lookAlong(pos + c + out * r * R + Vector3.new(0, s * H, 0), ahead, Vector3.yAxis + out * open)
	end
	for _, f in tor.Flings do -- soltam da boca, sobem abrindo e param: o rastro termina de sumir antes da próxima
		n += 1
		local cycle = f.I / #tor.Flings + t / FLING_TIME
		local lap = math.floor(cycle)
		if lap ~= f.Lap then
			f.Lap = lap
			f.Trail:Clear() -- sem risco do fim até o começo
		end
		local u = math.min((cycle - lap) / 0.6, 1)
		local go = 1 - (1 - u) ^ 1.2
		local half = Vector3.new(0, 0.013 * H * (1 - smooth(0.45, 1, u)) + 0.001, 0) -- afina até sumir: parar largo deixa um gancho na ponta
		f.A.Position, f.B.Position = half, -half
		tor.Frames[n] = ride(1.02 + (0.2 + 0.14 * (f.I * 0.618 % 1)) * go, 1.15 + 0.6 * go, f.I * 2.39996 + lap * 1.3 + 3.2 * go, 0.9)
	end
	for _, j in tor.Jets do
		n += 1
		local d = j.Def
		if d then
			local th = 2 * math.pi * d.Turns * t + j.Phase
			local out = Vector3.new(math.cos(th), 0, -math.sin(th))
			tor.Frames[n] = CFrame.lookAlong(ride(d.S, d.R, th, 0).Position, Vector3.new(-math.sin(th), d.Up, -math.cos(th)) + out * d.Out)
			continue
		end
		tor.Frames[n] = ride(0.03, 0.31, 1.4 * math.pi * t + j.Phase, 0) * CFrame.Angles(0.5, 0, 0)
	end
	workspace:BulkMoveTo(tor.Parts, tor.Frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function Tornado.destroy(tor: Estado)
	tor.Folder:Destroy()
end

return Tornado

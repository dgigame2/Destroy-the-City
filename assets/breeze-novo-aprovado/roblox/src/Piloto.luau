--!strict
-- Tornado piloto no Roblox: rajadas que sobem pelo funil. Protótipo de estudo (não é código do jogo).
-- O funil é r = R * h^P. Escalar uma peça em volta do pé por (s^P, s, s^P) a mantém encostada no funil, mais alta.
-- Size e CFrame bastam: sem shader, sem bone, sem EditableMesh em tempo de execução.
local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local data = require(game.ReplicatedStorage.Dados) :: any
local wind = require(game.ReplicatedStorage.Vento) :: any -- pinceladas com fundo transparente (src/vento.py)
local colors = require(game.ReplicatedStorage.Cores) :: any -- três cores separadas (src/cores.py)

local P, K, S0, S1, ASPECT = 1.18, 5.2, 0.085, 1.32, 0.39
local LOOP = 8
-- Bottom/Top = altura onde nasce e onde some; Turn = giro da espiral
type Family = { Name: string, Count: number, Life: number, Radius: number, Phase: number, Bottom: number, Top: number, Turn: number }
local families: { Family } = {
	{ Name = "Aro", Count = 6, Life = 8 / 3, Radius = 1.05, Phase = 0.2, Bottom = 0.7, Top = 1.2, Turn = 16 }, -- primeiro: as folhas da ponta usam a pose dele
	{ Name = "Fundo", Count = 4, Life = 8 / 3, Radius = 0.89, Phase = 0.4, Bottom = S0, Top = 0.9, Turn = K },
	{ Name = "Larga", Count = 7, Life = 8 / 3, Radius = 1, Phase = 0, Bottom = S0, Top = S1, Turn = K },
	{ Name = "Media", Count = 6, Life = 8 / 3, Radius = 1, Phase = 1.3, Bottom = S0, Top = S1, Turn = K },
	{ Name = "Coroa", Count = 11, Life = 8 / 3, Radius = 0.98, Phase = 0.9, Bottom = 0.5, Top = 1.22, Turn = K }, -- só no alto: enche o topo
	{ Name = "Gancho", Count = 7, Life = 2, Radius = 1.2, Phase = 2.1, Bottom = S0, Top = S1, Turn = K },
	{ Name = "Dentro", Count = 9, Life = 8 / 3, Radius = 0.73, Phase = 0.7, Bottom = 0.16, Top = 1, Turn = K },
}
local LITE = { Aro = 3, Fundo = 2, Larga = 5, Media = 3, Coroa = 6, Gancho = 2, Dentro = 3 } -- tornado dos outros jogadores
local CUT = 0.02 -- com Transparency 0 o Roblox ignora o recorte da textura; com 0,02 ele respeita
local BANDS, BAND_STEP, SKIRT = 3, 0.55, 6
local LEAVES, TIPS, LITE_LEAVES = 15, 3, 5 -- folhas soltas; folhas presas na ponta do aro; soltas no tornado leve
-- Versão VFX = o modelo inteiro + vento por fora dele: cascas de pincelada, rastros e poeira. Nada do modelo sai.
-- casca = trecho do funil (de SHELL a 1, na escala dela) com a textura recortada; sobe e gira como as lâminas
local SHELL = 0.52
local shells: { Family } = {
	{ Name = "Casca", Count = 2, Life = 2.4, Radius = 1.13, Phase = 0, Bottom = 0.13, Top = 1.1, Turn = K * 1.15 }, -- por fora das lâminas (até 1,1): não atravessa nem cobre
}
local LITE_SHELLS = { Casca = 1 }
-- rastros: Low/High = trecho do funil que a ponta sobe; Radius em bocas; Turns = voltas/s; Width em alturas; Life = quanto dura o rastro
type Ribbon = { Low: number, High: number, Radius: number, Turns: number, Climb: number, Width: number, Life: number, Color: Color3 }
local WHITE, LIGHT, DARK = Color3.fromRGB(240, 246, 248), Color3.fromRGB(118, 163, 197), Color3.fromRGB(30, 62, 88)
local ribbons: { Ribbon } = {}
for i = 0, 9 do
	local low = 0.16 + 0.62 * (i * 0.618 % 1)
	table.insert(ribbons, {
		Low = low, High = math.min(low * 1.6, 0.97), Radius = 1.16 + 0.1 * (i * 0.382 % 1), Turns = 1.25 + 0.4 * (i * 0.27 % 1), Climb = 1.1 + 0.5 * (i * 0.71 % 1),
		Width = (0.03 + 0.05 * low) * (if i % 4 == 0 then 1.25 else 1), Life = 0.3 + 0.12 * (i * 0.53 % 1), Color = ({ WHITE, LIGHT, DARK, WHITE, LIGHT })[i % 5 + 1],
	})
end
for i = 0, 9 do -- riscos: curtos, finos e rápidos
	local low = 0.25 + 0.6 * (i * 0.7549 % 1)
	table.insert(ribbons, {
		Low = low, High = low * 1.2, Radius = 1.2 + 0.2 * (i * 0.382 % 1), Turns = 1.6 + 0.4 * (i * 0.618 % 1), Climb = 0.9 + 0.4 * (i * 0.27 % 1),
		Width = 0.012, Life = 0.13, Color = if i % 3 == 0 then LIGHT else WHITE,
	})
end
for i = 0, 4 do -- rajadas soltas em volta: finas, longas, mais lentas
	table.insert(ribbons, {
		Low = 0.4 + 0.1 * i, High = 0.62 + 0.1 * i, Radius = 1.24 + 0.05 * (i * 2 % 5), Turns = 0.95 + 0.08 * i, Climb = 1.6 + 0.2 * i,
		Width = 0.026, Life = 0.42, Color = if i % 2 == 0 then WHITE else LIGHT,
	})
end
local LITE_RIBBONS = 6
-- jatos: pontos que rodam e soltam partícula para trás, na direção do giro
local PUFF = "rbxassetid://70620148242875" -- fumaça já publicada do jogo (Ashfall)
local JETS = 3 -- pontos no pé que rodam e soltam poeira
local NODES = { 0, 0.2, 0.4, 0.6, 0.8, 1 }

local RIM_TIP = Vector3.new(data.PontaAro[1], data.PontaAro[2], data.PontaAro[3]) -- ponta da malha Aro, em coordenadas normalizadas

-- Instabilidade do corpo. Tudo gira em volta do pé, que fica preso; frações da altura H.
--   Orbit: quanto o topo sai do eixo. Curve: >1 dobra só no alto. Twist: atraso do topo em relação ao pé (rad): 0 = pião, 4 = saca-rolha.
--   Rate: voltas/s do corpo. Rim: inclinação da boca (rad), que roda como prato bambo a RimRate voltas/s. Gust: 0 = constante, 1 = vem em trancos.
--   Up: 0..1, quanto a boca fica reta e perto do eixo mesmo com o corpo serpenteando.
export type Style = { Orbit: number, Curve: number, Twist: number, Rate: number, Rim: number, RimRate: number?, Gust: number, Up: number? }
local Piloto = {}
Piloto.Styles = {
	Atual = { Orbit = 0, Curve = 1, Twist = 0, Rate = 0, Rim = 0, Gust = 0 },
	Piao = { Orbit = 0.13, Curve = 1.2, Twist = 0.3, Rate = 1.1, Rim = 0, Gust = 0 },
	SacaRolha = { Orbit = 0.075, Curve = 0.6, Twist = 4.2, Rate = 1.1, Rim = 0, Gust = 0 },
	BocaBamba = { Orbit = 0.02, Curve = 1.5, Twist = 0, Rate = 1.1, Rim = 0.2, Gust = 0 },
	Juntas = { Orbit = 0.075, Curve = 0.6, Twist = 4.2, Rate = 1.1, Rim = 0.2, Gust = 0 },
	Soltas = { Orbit = 0.075, Curve = 0.6, Twist = 4.2, Rate = 1.1, Rim = 0.2, RimRate = 0.7, Gust = 0 },
	Reta = { Orbit = 0.075, Curve = 0.6, Twist = 4.2, Rate = 1.1, Rim = 0.04, RimRate = 0.7, Gust = 0, Up = 0.85 },
	Mistura = { Orbit = 0.085, Curve = 0.9, Twist = 2.2, Rate = 1.1, Rim = 0.11, Gust = 0.5 },
} :: { [string]: Style }
local templates: { [string]: MeshPart } = {}
local tones: { [string]: Content } = {} -- texturas de cor, criadas uma vez e divididas por todos os tornados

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
			v[id] = mesh:AddVertex(Vector3.new(s ^ P * math.cos(a), s - mid, -s ^ P * math.sin(a)))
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

function Piloto.load()
	local images: { [string]: EditableImage } = {}
	for name, t in data.Texturas do
		local image = AssetService:CreateEditableImage({ Size = Vector2.new(t.L, t.A) })
		image:WritePixelsBuffer(Vector2.zero, image.Size, EncodingService:Base64Decode(buffer.fromstring(t.Dados)))
		images[name] = image
	end
	for name, pixels in colors.Texturas do
		local image = AssetService:CreateEditableImage({ Size = Vector2.new(colors.L, colors.A) })
		image:WritePixelsBuffer(Vector2.zero, image.Size, EncodingService:Base64Decode(buffer.fromstring(pixels)))
		tones[name] = Content.fromObject(image)
	end
	local strokes = {}
	for _, name in { "Vento", "Poeira" } do
		local image = AssetService:CreateEditableImage({ Size = Vector2.new(wind.L, wind.A) })
		image:WritePixelsBuffer(Vector2.zero, image.Size, EncodingService:Base64Decode(buffer.fromstring(wind[name])))
		strokes[name] = image
	end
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
		part.DoubleSided = name == "Nucleo"
		part.Name = name
		templates[name] = part
	end
	shellMesh("Casca", strokes.Vento, false)
	shellMesh("CascaPo", strokes.Poeira, true) -- a onda abre rente ao chão: quem olha de cima vê o lado de dentro
end

type Jet = { Part: BasePart, Phase: number }
type Head = { Part: BasePart, R: Ribbon, Phase: number }
type Piece = { Part: MeshPart, Fam: Family, I: number, N: number, C: number, W: number, J: number, Mid: Vector3, Ext: Vector3, T: number }
export type Tornado = {
	Folder: Model,
	Pieces: { Piece },
	Bands: { Piece },
	Skirt: { Piece },
	Bowl: Piece,
	Births: { Vector3 },
	Leaves: { Piece },
	Dust: Attachment,
	Height: number,
	Pos: Vector3,
	Off: { Vector3 },
	Vel: { Vector3 },
	Resize: boolean,
	Style: Style,
	Parts: { BasePart },
	Frames: { CFrame },
	Heads: { Head },
	Jets: { Jet },
}

function Piloto.new(height: number, lite: boolean, seed: number, vfx: boolean?): Tornado
	local rng = Random.new(seed)
	local folder = Instance.new("Model")
	folder.Name = "TornadoPiloto"
	local parts: { BasePart } = {}
	local function piece(name: string, fam: Family, i: number, n: number, c: number): Piece
		local part = templates[name]:Clone()
		local list = colors.Mapa[name]
		if list then -- uma cor por lâmina: números vizinhos ficam em alturas vizinhas, então as três se misturam
			local tone = list[i % #list + 1]
			part.TextureContent = tones[tone] or Content.none
			if tone == "neon" then
				part.Material, part.Color = Enum.Material.Neon, Color3.fromRGB(231, 240, 237) -- mesmo branco do Core do Breeze
			end
		end
		part.Parent = folder
		table.insert(parts, part)
		local m = data.Malhas[name]
		return {
			Part = part, Fam = fam, I = i, N = n, C = c, W = 1 + 0.04 * (i % 3 - 1), J = rng:NextNumber(-0.25, 0.25),
			Mid = Vector3.new(m.Centro[1], m.Centro[2], m.Centro[3]), Ext = Vector3.new(m.Tamanho[1], m.Tamanho[2], m.Tamanho[3]), T = 0,
		}
	end
	local pieces, bands, skirt, leaves = {}, {}, {}, {}
	local all = table.clone(families)
	if vfx then
		table.move(shells, 1, #shells, #all + 1, all)
	end
	for _, f in all do
		local n = if lite then ((LITE :: any)[f.Name] or (LITE_SHELLS :: any)[f.Name]) else f.Count
		for i = 0, n - 1 do
			table.insert(pieces, piece(f.Name, f, i, n, i * 2.39996 + f.Phase))
		end
	end
	-- vizinhas em ângulo ganham raios diferentes: se dividirem o raio, uma atravessa a outra em serrilhado
	local outer = {}
	for _, p in pieces do
		if p.Fam.Name == "Larga" or p.Fam.Name == "Media" or p.Fam.Name == "Coroa" then
			table.insert(outer, p)
		end
	end
	table.sort(outer, function(a, b)
		return a.C % (2 * math.pi) < b.C % (2 * math.pi)
	end)
	for j, p in outer do
		p.W = (0.94 + 0.055 * ((j - 1) % 5)) / p.Fam.Radius
	end
	for i = 0, BANDS - 1 do
		table.insert(bands, piece("Nucleo", families[1], i, BANDS, 0))
	end
	local bowl = piece("Vaso", families[1], 0, 1, 0)
	for i = 0, SKIRT - 1 do
		table.insert(skirt, piece("Saia", families[1], i, SKIRT, i * 2.39996))
	end
	if vfx then
		for i = 0, 3 do
			table.insert(skirt, piece("CascaPo", shells[1], i, 4, i * 2.39996))
		end
	end
	local loose = if lite then LITE_LEAVES else LEAVES
	for i = 0, loose + (if lite then 1 else TIPS) - 1 do
		table.insert(leaves, piece("Folha", families[1], i, loose, i * 0.5698 * 2 * math.pi))
	end
	local function point(): Part
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, false, false, 1
		p.Size = Vector3.one * 0.2
		p.Parent = folder
		return p
	end
	local heads: { Head }, spouts: { Jet } = {}, {}
	if vfx then
		for i, r in ribbons do
			if lite and i > LITE_RIBBONS then
				break
			end
			local p = point()
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Position, b.Position = Vector3.new(0, r.Width * height / 2, 0), Vector3.new(0, -r.Width * height / 2, 0)
			a.Parent, b.Parent = p, p
			local trail = Instance.new("Trail")
			trail.Attachment0, trail.Attachment1 = a, b
			trail.Color = ColorSequence.new(r.Color)
			trail.Lifetime, trail.MinLength, trail.LightInfluence = r.Life, 0.05, 0.25
			trail.WidthScale = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.25, 1), NumberSequenceKeypoint.new(0.5, 0.7), NumberSequenceKeypoint.new(1, 0),
			})
			trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.6, 0.1), NumberSequenceKeypoint.new(1, 1) })
			trail.Parent = p
			table.insert(heads, { Part = p, R = r, Phase = i * 2.39996 })
		end
		for i = 1, if lite then 1 else JETS do
			local p = point()
			local e = Instance.new("ParticleEmitter")
			e.Texture = PUFF
			e.Color = ColorSequence.new(Color3.fromRGB(226, 208, 172), Color3.fromRGB(176, 154, 116))
			e.Rate, e.Lifetime = 9, NumberRange.new(0.5, 0.8)
			e.Speed, e.Drag = NumberRange.new(height * 0.13, height * 0.22), 1.5
			e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Front, Vector2.new(40, 40)
			e.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.05 * height, 0.02 * height), NumberSequenceKeypoint.new(0.35, 0.13 * height, 0.05 * height), NumberSequenceKeypoint.new(1, 0),
			})
			e.Transparency = NumberSequence.new(0.08) -- some encolhendo, não borrando
			e.LightInfluence, e.Brightness = 0.4, 1.3
			e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(30, 90)
			e.Parent = p
			table.insert(spouts, { Part = p, Phase = 2 * math.pi * i / JETS })
		end
		-- por último na lista: a ordem das peças é a ordem em que update escreve os CFrames
		for _, h in heads do
			table.insert(parts, h.Part)
		end
		for _, j in spouts do
			table.insert(parts, j.Part)
		end
	end
	-- poeira fina: um emissor só; a forma vem das lâminas da saia
	local foot = Instance.new("Part")
	foot.Anchored, foot.CanCollide, foot.CanQuery, foot.CanTouch, foot.Transparency = true, false, false, false, 1
	foot.Size = Vector3.one
	foot.Parent = folder
	local dust = Instance.new("Attachment")
	dust.Parent = foot
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(176, 156, 120), Color3.fromRGB(150, 130, 98))
	e.Rate = if lite then 6 else 14
	e.Lifetime = NumberRange.new(0.6, 1)
	e.Speed = NumberRange.new(height * 0.15, height * 0.36)
	e.SpreadAngle = Vector2.new(70, 70)
	e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(60, 160)
	e.Size = NumberSequence.new(height * 0.07, height * 0.24)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	e.LightInfluence = 1
	e.Enabled = not vfx -- na versão VFX a poeira sai dos jatos
	e.Parent = dust
	folder.Parent = workspace
	local off, vel = {}, {}
	for i in NODES do
		off[i], vel[i] = Vector3.zero, Vector3.zero
	end
	return {
		Folder = folder, Pieces = pieces, Bands = bands, Skirt = skirt, Bowl = bowl, Births = {}, Leaves = leaves, Dust = dust, Height = height, Pos = Vector3.zero,
		Off = off, Vel = vel, Resize = true, Style = Piloto.Styles.Reta, Parts = parts, Frames = table.create(#parts), Heads = heads, Jets = spouts,
	}
end

function Piloto.update(tor: Tornado, pos: Vector3, t: number, dt: number)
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
		local tr = if p.Fam.Name == "Casca" then CUT + (1 - CUT) * (1 - alpha) else 1 - alpha
		if math.abs(tr - p.T) > 0.04 or (tr ~= p.T and (tr == 0 or tr == 1)) then
			p.T = tr
			p.Part.Transparency = tr
		end
	end
	local tips = {}
	for i, p in tor.Pieces do
		local u = ((p.I + p.J) / p.N + t / p.Fam.Life) % 1
		local s = p.Fam.Bottom * (p.Fam.Top / p.Fam.Bottom) ^ (0.3 * u + 0.7 * (1 - (1 - u) ^ 2))
		local h, q = s, s ^ P
		if s > 1 then -- passou da boca: quase não sobe e abre (derrama)
			h, q = 1 + 0.22 * (1 - math.exp(-3 * (s - 1))), s ^ (P - 0.1)
		end
		q *= p.Fam.Radius * p.W * (1 + 0.05 * math.sin(2 * k + 5 * s))
		local roll = CFrame.Angles(0.05 * math.sin(p.C * 3 + 3 * k), 0, 0)
		local phi, alpha = p.Fam.Turn * math.log(s) + p.C, smooth(0, 0.05, u) * (1 - smooth(0.84, 1, u))
		put(p, math.min(s, 1.05) * 0.78, q * R, h * H, phi, roll, alpha)
		if p.Fam.Name == "Aro" and i % 2 == 1 then
			table.insert(tips, { At = tor.Frames[n] * ((RIM_TIP - p.Mid) * Vector3.new(q * R, h * H, q * R)), Phi = phi, Alpha = alpha })
		end
	end
	for i, p in tor.Bands do
		local s = 0.43 * BAND_STEP ^ (i - 1)
		put(p, s * 0.8, s ^ P * R, s * H, 6 * k + i, CFrame.identity, 1)
	end
	-- interior escuro: malha com normais para dentro, então só aparece a parede do outro lado (nunca um cone na frente)
	put(tor.Bowl, 0.75, R, H, 6 * k, CFrame.identity, 1)
	for i, p in tor.Skirt do
		local u = (p.I / p.N + t * 0.75) % 1
		if not tor.Births[i] or u < 0.05 then
			tor.Births[i] = pos -- a poeira fica (em parte) onde nasceu
		end
		if p.Part.Name == "CascaPo" then -- onda de poeira: a mesma casca, baixa, abrindo rente ao chão
			put(p, 0, (0.08 + 0.36 * u ^ 0.7) * H, (0.1 + 0.16 * u) * H, p.C + 7 * u ^ 0.8, CFrame.new(0, -0.5 * (0.1 + 0.16 * u) * H, 0),
				smooth(0, 0.12, u) * (1 - smooth(0.55, 1, u)), pos:Lerp(tor.Births[i], 0.55))
			continue
		end
		put(p, 0, (1.1 + 3.2 * u ^ 0.8) * H / 10, (0.8 + 1.5 * math.sin(math.pi * u * 0.62)) * H / 10, p.C + 5.5 * u ^ 0.8, CFrame.identity,
			smooth(0, 0.12, u) * (1 - smooth(0.72, 1, u)), pos:Lerp(tor.Births[i], 0.55))
	end
	for _, p in tor.Leaves do
		n += 1
		local i = p.I
		if i >= p.N then -- presa na ponta da cauda do aro (assinatura do Breeze): nasce e some junto com ela
			local tip = tips[i - p.N + 1]
			local size = 0.085 * H * tip.Alpha + 0.01
			tor.Frames[n] = CFrame.new(tip.At) * CFrame.Angles(0, tip.Phi + math.pi / 2, 0) * CFrame.Angles(0.5 + 0.35 * math.sin(3 * k + i), 0, 0) * CFrame.new(size * 0.8, 0, 0)
			p.Part.Size = p.Ext * size
			continue
		end
		-- soltas: mais folhas no alto, onde o jogador olha; uma em cada quatro é fio de capim (mesma malha, fina e comprida)
		local u = (i * 0.7549 + t / 4) % 1
		local s = 0.3 + 0.84 * u ^ 0.75
		local far = 1.1 + 0.42 * (i * 0.382 % 1)
		local th = K * 1.05 * math.log(s) + p.C
		local r = (math.min(s, 1) ^ P * far * (1 + 0.5 * math.max(s - 0.95, 0)) + 0.09) * R
		local size = (0.044 + 0.028 * (i * 0.73 % 1)) * H * smooth(0, 0.1, u) * (1 - smooth(0.9, 1, u)) + 0.01
		local blade = i % 4 == 3
		tor.Frames[n] = CFrame.new(pos + at(s) + Vector3.new(r * math.cos(th), s * H, -r * math.sin(th)))
			* CFrame.Angles(0, th + math.pi / 2, 0)
			* CFrame.Angles(0.7 * math.sin(2 * (2 + i % 2) * k + i), 0, 0)
			* CFrame.Angles(0, 0, -0.5 * math.sin(4 * k + i * 2))
		p.Part.Size = p.Ext * size * (if blade then Vector3.new(1.5, 1, 0.34) else Vector3.one)
	end
	-- pontas dos rastros: -Z aponta para onde a ponta anda, Y acompanha a parede do funil e abre na boca
	local function ride(s: number, r: number, th: number, open: number): CFrame
		local c = at(math.min(s, 1.05))
		local out = Vector3.new(math.cos(th), 0, -math.sin(th))
		local ahead = Vector3.new(-math.sin(th), 0, -math.cos(th))
		return CFrame.lookAlong(pos + c + out * r * R + Vector3.new(0, s * H, 0), ahead, Vector3.yAxis + out * open)
	end
	for _, h in tor.Heads do
		n += 1
		local r = h.R
		local u = 0.5 - 0.5 * math.cos(math.pi * t / r.Climb + h.Phase) -- sobe e desce: recomeçar embaixo deixaria a ponta cortada
		local s = r.Low * (r.High / r.Low) ^ u
		tor.Frames[n] = ride(s, math.min(s, 1.02) ^ P * r.Radius * (1 + 0.6 * math.max(s - 0.98, 0)), 2 * math.pi * r.Turns * t + h.Phase, 0.45 + 0.7 * s * s)
	end
	for _, j in tor.Jets do
		n += 1
		tor.Frames[n] = ride(0.03, 0.31, 1.4 * math.pi * t + j.Phase, 0) * CFrame.Angles(0.5, 0, 0)
	end
	workspace:BulkMoveTo(tor.Parts, tor.Frames, Enum.BulkMoveMode.FireCFrameChanged)
	tor.Dust.WorldPosition = pos + Vector3.new(0, 0.5, 0)
end

function Piloto.destroy(tor: Tornado)
	tor.Folder:Destroy()
end

return Piloto

--!strict
-- Chuva do Hurricane / Eye of the Storm (números em Config/RainFxConfig). Uma nuvem 3D (as mesmas malhas do raio nível 12)
-- fica no ar em cima do tornado e SEGUE o tornado com suavização e um balanço lento. Embaixo dela caem CLONES da peça "Rain"
-- do modelo 3D do tornado Hurricane (ReplicatedStorage.SkillAssets.Hurricane.Rain: os riscos de chuva do próprio tornado,
-- mesma malha, textura, material e cor), num pool pequeno reciclado: cada peça cai na vertical da base da nuvem até o chão
-- e volta ao topo. Sem partículas de fumaça/névoa. Sem círculo no chão. Sem as malhas no place: nuvem de bolas simples.
-- Só aparência (Anchored, sem colisão); o dano é do servidor (SkillService). Chamado por SkillFx.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.RainFxConfig)
local CloudConfig = require(Shared.Config.LightningFxConfig).Cloud
local RainCloud = require(Shared.Logic.RainCloud)
local TidalWave = require(Shared.Logic.TidalWave)
local SkillConfig = require(Shared.Config.SkillConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local Tornado = require(Shared.Logic.Tornado)
local LightningConfig = require(Shared.Config.LightningFxConfig)
local Options = require(script.Parent.Parent.Options)
local QualityTier = require(script.Parent.QualityTier)

local RainFx = {}

-- altura da base da nuvem: a MESMA da nuvem do raio do nível 12 (LightningFx.makeCloud: boltHeight x Cloud.Height), lida dos configs
local thunderRadius = SkillConfig[Config.HeightLikeSkill].Burst.Size
	* Tornado.radius(TornadoConfig, Config.HeightLikeLevel)
local CLOUD_HEIGHT = math.max(LightningConfig.Height, thunderRadius * 6) * LightningConfig.Cloud.Height

type Drop = {
	Part: MeshPart,
	Angle: number, -- direção em volta do centro da chuva
	Dist: number, -- 0..1 da distância ao centro (x raio da chuva)
	Phase: number, -- 0..1 onde está na queda
	Yaw: number,
	Spin: number,
}

export type State = {
	Folder: Folder,
	Body: MeshPart?, -- nuvem 3D
	Bolts: MeshPart?, -- raios finos (só High/Medium)
	Balls: { Part }, -- nuvem de reserva
	Light: PointLight,
	BodySize: Vector3,
	BoltsSize: Vector3,
	Drops: { Drop },
	DropHeight: number, -- altura de cada peça de chuva, studs
	X: number?,
	Z: number?,
	Last: number,
	NextBolt: number,
	BoltUntil: number,
}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function cloudMesh(folder: Folder, name: string): MeshPart?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local source = assets and assets:FindFirstChild(name)
	if source == nil or not source:IsA("MeshPart") then
		return nil
	end
	local p = source:Clone()
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = true, false, false, false, false, true
	p.Parent = folder
	return p
end

-- a peça de chuva do modelo do tornado (nil se o modelo não está no place)
local function rainSource(): MeshPart?
	local models = ReplicatedStorage:FindFirstChild("SkillAssets")
	local model = models and models:FindFirstChild(Config.Drops.Model)
	local piece = model and model:FindFirstChild(Config.Drops.Piece)
	if piece and piece:IsA("MeshPart") then
		return piece
	end
	return nil
end

function RainFx.new(parent: Instance): State
	local folder = Instance.new("Folder")
	folder.Name = "Rain"
	folder.Parent = parent

	local body = cloudMesh(folder, CloudConfig.Mesh)
	local bolts: MeshPart? = nil
	local balls: { Part } = {}
	if body then
		body.Material = Enum.Material.SmoothPlastic -- opaca, sem brilho e sem reflexo
		body.Reflectance = 0
		body.Color = rgb(Config.CloudColor) -- azul de chuva
		body.Transparency = 0
		body.TextureID = CloudConfig.Texture
		if QualityTier.current().Name ~= "Low" then
			bolts = cloudMesh(folder, CloudConfig.BoltsMesh)
			if bolts then
				bolts.Material = Enum.Material.Neon
				bolts.Color = rgb(CloudConfig.BoltsColor)
				bolts.TextureID = ""
				bolts.Transparency = 1
			end
		end
	else
		for i = 1, Config.FallbackBalls do
			local b = Instance.new("Part")
			b.Shape = Enum.PartType.Ball
			b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.CastShadow = true, false, false, false, false
			b.Material = Enum.Material.SmoothPlastic
			b.Color = rgb(Config.FallbackColor)
			b.Name = "Ball" .. i
			b.Parent = folder
			table.insert(balls, b)
		end
	end

	local anchor = Instance.new("Part") -- só segura a luz
	anchor.Name = "Anchor"
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.CastShadow =
		true, false, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Parent = folder
	local light = Instance.new("PointLight")
	light.Color = rgb(Config.GlowColor)
	light.Brightness = 0
	light.Range = Config.GlowRange
	light.Shadows = false
	light.Parent = anchor

	-- pool de chuva: clones da peça "Rain" do tornado Hurricane
	local drops: { Drop } = {}
	local dropHeight = 1
	local source = rainSource()
	if source then
		local d = Config.Drops
		local scale = Options.fxScale() * (if GuiService.ReducedMotionEnabled then d.ReducedMotion else 1)
		local count = math.clamp(math.ceil(d.Pieces * scale), 0, d.MaxPieces)
		dropHeight = source.Size.Y * d.Scale
		for i = 1, count do
			local p = source:Clone()
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless =
				true, false, false, false, false, true
			p.Size = source.Size * d.Scale
			p.Transparency = 1
			p.Parent = folder
			table.insert(drops, {
				Part = p,
				Angle = math.random() * math.pi * 2,
				Dist = math.random() ^ d.CenterBias,
				Phase = (i - 1) / count + math.random() * 0.5 / count, -- espalha as alturas (sem todas juntas)
				Yaw = math.random() * math.pi * 2,
				Spin = (math.random() - 0.5) * 2 * d.Spin,
			})
		end
	end

	return {
		Folder = folder,
		Body = body,
		Bolts = bolts,
		Balls = balls,
		Light = light,
		BodySize = if body then body.Size else Vector3.one,
		BoltsSize = if bolts then bolts.Size else Vector3.one,
		Drops = drops,
		DropHeight = dropHeight,
		X = nil,
		Z = nil,
		Last = os.clock(),
		NextBolt = os.clock() + 1,
		BoltUntil = 0,
	}
end

-- center: chão embaixo do tornado (a nuvem anda atrás com suavização). radius: raio da zona. t: segundos da skill.
function RainFx.update(state: State, center: Vector3, radius: number, t: number, duration: number)
	local now = os.clock()
	local dt = math.min(now - state.Last, 0.1)
	state.Last = now
	local reduced = GuiService.ReducedMotionEnabled
	-- a nuvem anda atrás do tornado com suavização leve (a 1ª vez já nasce em cima dele)
	local x = if state.X then RainCloud.follow(state.X, center.X, dt, Config.Follow) else center.X
	local z = if state.Z then RainCloud.follow(state.Z, center.Z, dt, Config.Follow) else center.Z
	state.X, state.Z = x, z

	local grow = TidalWave.scale(
		t,
		duration,
		Config.GrowSeconds,
		Config.ShrinkSeconds,
		if reduced then 1 else Config.StartScale,
		Config.EndScale
	)
	local width = RainCloud.width(radius, Config.CloudFraction, Config.MinWidth, Config.MaxWidth) * grow
	local sway = if reduced then 0 else math.sin(t * math.pi * 2 / Config.SwaySeconds)
	local swayX = sway * Config.SwayStuds
	local tilt = math.rad(sway * Config.SwayTilt)
	local baseY = center.Y + CLOUD_HEIGHT
	local base = Vector3.new(x + swayX, baseY, z)
	local k = width / CloudConfig.MeshWidth
	local frame = CFrame.new(base) * CFrame.Angles(0, sway * 0.12, tilt)

	if state.Body then
		local o = CloudConfig.CloudOffset
		local flat = Vector3.new(1, Config.CloudFlatten, 1)
		state.Body.Size = state.BodySize * k * flat
		state.Body.CFrame = frame * CFrame.new(Vector3.new(o[1], o[2], o[3]) * k * flat)
		local bolts = state.Bolts
		if bolts then
			local bo = CloudConfig.BoltsOffset
			bolts.Size = state.BoltsSize * k * flat
			bolts.CFrame = frame * CFrame.new(Vector3.new(bo[1], bo[2], bo[3]) * k * flat)
			-- pisca de vez em quando
			if now >= state.NextBolt then
				state.BoltUntil = now + Config.BoltsFlash
				local range = Config.BoltsEvery
				state.NextBolt = now + range[1] + math.random() * (range[2] - range[1])
			end
			local on = now < state.BoltUntil
			bolts.Transparency = if on then CloudConfig.BoltsTransparency else 1
			state.Light.Brightness = if on then Config.Glow else 0
		end
	else
		for i, b in state.Balls do
			local a = i * math.pi * 2 / #state.Balls
			local d = width * (0.15 + 0.12 * (i % 3))
			local s = width * (0.34 + 0.06 * (i % 2))
			b.Size = Vector3.new(s, s * 0.5, s)
			b.Position = base + Vector3.new(math.cos(a) * d, s * 0.25 + (i % 2) * s * 0.08, math.sin(a) * d)
		end
	end
	local anchor = state.Light.Parent :: Part
	anchor.Position = base - Vector3.new(0, 2, 0)

	-- chuva: cada peça cai da base da nuvem até o chão e volta ao topo (um loop só, CFrame direto)
	local d = Config.Drops
	local zoneR = math.min(radius, d.MaxRadius) * grow
	local fade = math.clamp(grow * 1.5, 0, 1) -- nasce e some junto com a nuvem
	local fall = if reduced then d.Speed * d.ReducedSpeed else d.Speed
	local travel = math.max(CLOUD_HEIGHT - state.DropHeight, 1) -- o centro da peça vai do topo ao chão
	local cycle = travel / fall
	local tiltRad = math.rad(d.Tilt)
	for _, drop in state.Drops do
		local p = (drop.Phase + now / cycle) % 1
		local y = center.Y + state.DropHeight / 2 + travel * (1 - p)
		local r = drop.Dist * zoneR
		local pos = Vector3.new(x + math.cos(drop.Angle) * r, y, z + math.sin(drop.Angle) * r)
		drop.Part.CFrame = CFrame.new(pos) * CFrame.Angles(tiltRad, drop.Yaw + now * drop.Spin, 0)
		-- aparece e some suave nas pontas da queda
		local edge = math.min(p / 0.12, (1 - p) / 0.15, 1)
		drop.Part.Transparency = 1 - (1 - d.Transparency) * edge * fade
	end
end

function RainFx.destroy(state: State)
	state.Folder:Destroy()
end

return RainFx

--!strict
-- Buraco negro do Black Hole (skill do Void Storm; números em Config/BlackHoleFxConfig): esfera escura, aro Neon
-- virado para a câmera, disco de acreção Neon inclinado e girando, fitas girando em outra velocidade, pedras em
-- órbita, luz roxa e pontinhos (ParticleEmitter). Nasce pequeno, cresce, acompanha a zona e implode no fim.
-- Só aparência, sem física. Sem as malhas no place, new devolve nil e o SkillFx usa o visual antigo (Look "Hole").

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.BlackHoleFxConfig)
local BlackHole = require(Shared.Logic.BlackHole)
local Options = require(script.Parent.Parent.Options)

local BlackHoleFx = {}

type Piece = { Part: MeshPart, Base: Vector3 }
type Rock = { Part: MeshPart, Base: Vector3, Offset: Vector3, Speed: number, Phase: number }

export type State = {
	Folder: Folder,
	Pieces: { [string]: Piece },
	Rocks: { Rock },
	Light: PointLight,
	Angles: { [string]: number },
	RockAngle: number,
	Last: number,
}

local REQUIRED = { "Esfera", "Rim", "Disco", "Fitas" }

local function source(name: string): MeshPart?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local found = assets and assets:FindFirstChild(Config.Prefix .. name)
	if found and found:IsA("MeshPart") then
		return found
	end
	return nil
end

local function prepare(
	src: MeshPart,
	folder: Folder,
	material: Enum.Material,
	color: Color3,
	transparency: number,
	useTexture: boolean
): MeshPart
	local part = src:Clone()
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
	part.Material = material
	part.Transparency = transparency
	if useTexture and Config.Texture ~= "" then
		part.TextureID = Config.Texture
		part.Color = Color3.new(1, 1, 1)
	else
		part.TextureID = "" -- Neon com textura perde o brilho
		part.Color = color
	end
	part.Parent = folder
	return part
end

-- radius: raio inicial da zona (só para o tamanho dos pontinhos)
function BlackHoleFx.new(parent: Instance, radius: number): State?
	for _, name in REQUIRED do
		if source(name) == nil then
			return nil
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "BlackHole"
	local pieces: { [string]: Piece } = {}
	for name, cfg in Config.Pieces do
		local src = source(name) :: MeshPart
		pieces[name] = {
			Part = prepare(src, folder, cfg.Material, cfg.Color, cfg.Transparency, cfg.UseTexture),
			Base = src.Size,
		}
	end
	local rocks: { Rock } = {}
	local rc = Config.Rocks
	for i = 1, rc.Count do
		local src = source(string.format("Pedra_%02d", i))
		if src then
			table.insert(rocks, {
				Part = prepare(src, folder, rc.Material, rc.Color, 0, rc.UseTexture),
				Base = src.Size,
				Offset = rc.Offsets[i],
				Speed = 0.7 + math.random() * 0.6,
				Phase = math.random() * math.pi * 2,
			})
		end
	end

	local light = Instance.new("PointLight")
	light.Color = Config.Light.Color
	light.Brightness = Config.Light.Brightness
	light.Shadows = false
	light.Parent = pieces.Esfera.Part

	local pc = Config.Particles
	local amount = Options.fxScale()
	if amount >= pc.MinScale then
		local size = BlackHole.fit(radius, Config.SpanRadii, Config.BaseWidth, 1) * pc.Size
		local emitter = Instance.new("ParticleEmitter")
		emitter.Color = ColorSequence.new(pc.Color)
		emitter.LightEmission = pc.LightEmission
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, size),
			NumberSequenceKeypoint.new(1, 0),
		})
		emitter.Lifetime = pc.Lifetime
		emitter.Speed = pc.Speed
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Rate = pc.Rate * amount
		emitter.LockedToPart = false
		emitter.Parent = pieces.Disco.Part
	end

	folder.Parent = parent
	return {
		Folder = folder,
		Pieces = pieces,
		Rocks = rocks,
		Light = light,
		Angles = { Esfera = 0, Rim = 0, Disco = 0, Fitas = 0 },
		RockAngle = 0,
		Last = os.clock(),
	}
end

-- center: chão no meio da zona; radius: raio atual da zona; t/duration: tempo da skill
function BlackHoleFx.update(state: State, center: Vector3, radius: number, t: number, duration: number)
	local now = os.clock()
	local dt = math.min(now - state.Last, 0.1)
	state.Last = now
	local reduced = GuiService.ReducedMotionEnabled
	local fraction = BlackHole.scale(
		t,
		duration,
		Config.GrowSeconds,
		Config.ImplodeSeconds,
		if reduced then 1 else Config.StartScale
	)
	local s = math.max(BlackHole.fit(radius, Config.SpanRadii, Config.BaseWidth, fraction), 0.01)
	local speed = if reduced
		then Config.ReducedSpin
		else BlackHole.boost(t, duration, Config.ImplodeSeconds, Config.ImplodeSpin)

	local origin = CFrame.new(center + Vector3.new(0, Config.Height * s, 0))
	local plane = origin * CFrame.Angles(math.rad(Config.TiltDegrees), 0, 0)

	for name, cfg in Config.Pieces do
		local piece = state.Pieces[name]
		piece.Part.Size = piece.Base * s
		if name == "Rim" then
			-- toro no plano XZ: o eixo (Y) aponta para a câmera e ele vira o aro da silhueta de qualquer ângulo
			local camera = Workspace.CurrentCamera
			piece.Part.CFrame = if camera
				then CFrame.lookAt(origin.Position, camera.CFrame.Position) * CFrame.Angles(math.pi / 2, 0, 0)
				else plane
			continue
		end
		local angle = state.Angles[name] + cfg.Spin * speed * dt
		state.Angles[name] = angle
		piece.Part.CFrame = plane * CFrame.Angles(0, angle, 0) * CFrame.new(cfg.Offset * s)
	end

	local rc = Config.Rocks
	state.RockAngle += rc.Orbit * speed * dt
	for _, rock in state.Rocks do
		local a = state.RockAngle * rock.Speed
		local bob = if reduced then 0 else math.sin(t * 2 + rock.Phase) * rc.Bob
		local spin = if reduced then 0 else (t * rc.Tumble + rock.Phase)
		rock.Part.Size = rock.Base * s
		rock.Part.CFrame = plane
			* CFrame.Angles(0, a, 0)
			* CFrame.new((rock.Offset + Vector3.new(0, bob, 0)) * s)
			* CFrame.Angles(spin, spin * 0.7, 0)
	end

	state.Light.Range = math.min(Config.Light.RangeRadii * radius * fraction, 60)
end

function BlackHoleFx.destroy(state: State)
	state.Folder:Destroy()
end

return BlackHoleFx

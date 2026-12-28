--!strict
-- Palco 3D da tela NEW TORNADO: a forma antiga gira cada vez mais rápido, puxa os destroços, encolhe e some no clarão; a
-- nova nasce no lugar, passa um pouco do tamanho e assenta girando. Tempos e tamanhos em Logic/LevelUp.evolve.
-- Usa a skin equipada quando ela existe na forma. Sem o modelo (ou se a malha não baixa), Load/onMissing mandam usar a imagem.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SkinConfig = require(Shared.Config.TornadoSkinConfig)
local SpinModelConfig = require(Shared.Config.SpinModelConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local UiConfig = require(Shared.Config.UiConfig)
local LevelUp = require(Shared.Logic.LevelUp)
local SkinSizing = require(Shared.Logic.SkinSizing)
local TornadoSkins = require(Shared.Logic.TornadoSkins)

local VisualModels = require(script.Parent.VisualModels)

local EvolveStage = {}

local look = UiConfig.LevelUp.Stage
local TAU = 2 * math.pi

type Piece = { Part: BasePart, Size: Vector3, Axis: Vector3, Offset: Vector3, Turn: CFrame, Speed: number }
type Body = { Model: Model, Pieces: { Piece }, Half: number, Unit: number }
export type Stage = {
	Frame: ViewportFrame,
	Load: (from: string, to: string, color: Color3, onMissing: () -> ()) -> boolean,
	Play: (still: boolean) -> (), -- still = movimento reduzido: só a forma nova, parada
	Finish: () -> (), -- pula para a forma nova já assentada
	Clear: () -> (),
}

local function modelOf(form: string): (Model?, string)
	local base = (form:gsub(" ", "_"))
	local skin = Players.LocalPlayer:GetAttribute(SkinConfig.Attribute)
	for _, name in
		{ TornadoSkins.modelName(SkinConfig, form, skin), TornadoSkins.fallbackModelName(SkinConfig, form, skin) }
	do
		if name and VisualModels.hasSkin(name) then
			return VisualModels.cloneSkin(name), base
		end
	end
	return VisualModels.clone(base), base
end

-- Tamanho 1 = maior lado do modelo sem skin da forma: skin com enfeite não encolhe o funil.
local function bodyOf(form: string): Body?
	local model, base = modelOf(form)
	if model == nil then
		return nil
	end
	local box, size = model:GetBoundingBox()
	local origins = SpinModelConfig.Models[base]
	local pivot = model:GetPivot().Position
	local pieces: { Piece } = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			local spec = origins and origins.Pieces[part.Name]
			local o = if spec then spec.Origin else { 0, 0, 0 }
			local axis = pivot + Vector3.new(o[1], 0, o[3])
			part.Anchored = true
			table.insert(pieces, {
				Part = part,
				Size = part.Size,
				Axis = axis - box.Position,
				Offset = part.Position - axis,
				Turn = part.CFrame.Rotation,
				Speed = if spec then spec.Speed else 1,
			})
		elseif part:IsA("ParticleEmitter") or part:IsA("Trail") or part:IsA("Beam") then
			part.Enabled = false -- não desenham no ViewportFrame
		end
	end
	local normal = VisualModels.previewSize(model.Name) or math.max(size.X, size.Y, size.Z)
	return { Model = model, Pieces = pieces, Half = size.Y / 2, Unit = 1 / math.max(normal, 0.1) }
end

-- scale 1 = tamanho final; encolhe com o pé no chão
local function pose(body: Body, scale: number, angle: number)
	local k = body.Unit * scale
	local drop = Vector3.new(0, -body.Half * body.Unit * (1 - scale), 0)
	for _, piece in body.Pieces do
		piece.Part.Size = piece.Size * k
		piece.Part.CFrame = CFrame.new(piece.Axis * k + drop)
			* CFrame.Angles(0, angle * piece.Speed, 0)
			* CFrame.new(piece.Offset * k)
			* piece.Turn
	end
end

function EvolveStage.new(parent: Instance, side: number, z: number): Stage
	local view = Instance.new("ViewportFrame")
	view.Name = "EvolveStage"
	view.BackgroundTransparency = 1
	view.AnchorPoint = Vector2.new(0.5, 0.5)
	view.Position = UDim2.fromScale(0.5, 0.5)
	view.Size = UDim2.fromOffset(side, side)
	view.Ambient = Color3.fromRGB(165, 170, 190)
	view.LightColor = Color3.fromRGB(255, 245, 235)
	view.LightDirection = Vector3.new(-0.4, -0.7, -0.6)
	view.ZIndex = z
	view.Active = false
	view.Parent = parent
	local camera = Instance.new("Camera")
	camera.FieldOfView = 34
	local eye = Vector3.new(0, 0.22, 1).Unit * SkinSizing.previewDistance(1, look.Span, camera.FieldOfView)
	camera.CFrame = CFrame.lookAt(eye, Vector3.zero)
	camera.Parent = view
	view.CurrentCamera = camera

	local chunks: { Part } = {}
	for i = 1, look.Debris do
		local chunk = Instance.new("Part")
		chunk.Anchored = true
		chunk.Material = Enum.Material.SmoothPlastic
		chunk.Size = Vector3.new(1, 0.7, 0.85) * (0.03 + 0.012 * (i % 4))
		chunk.Parent = view
		chunks[i] = chunk
	end

	local before: Body?, after: Body? = nil, nil
	local loop: RBXScriptConnection? = nil
	local clock, angle = 0, 0

	local function draw()
		local p = LevelUp.evolve(clock, look)
		if before then
			before.Model.Parent = if p.Old > 0 then view else nil
			if p.Old > 0 then
				pose(before, p.Old, angle)
			end
		end
		if after then
			after.Model.Parent = if p.New > 0 then view else nil
			if p.New > 0 then
				pose(after, p.New, angle)
			end
		end
		for i, chunk in chunks do
			local share = i / #chunks
			local a = share * TAU * 3 + angle * (0.5 + 0.12 * (i % 3))
			local height = (share - 0.5) * 0.9
			local reach = p.Debris * (0.42 + 0.3 * share) -- funil: mais aberto em cima
			chunk.CFrame = CFrame.new(math.cos(a) * reach, height * math.min(p.Debris, 1), math.sin(a) * reach)
				* CFrame.Angles(a * 1.7, a, a * 0.6)
		end
	end
	local function stop()
		if loop then
			loop:Disconnect()
			loop = nil
		end
	end
	local function clear()
		stop()
		for _, body in { before, after } do
			body.Model:Destroy()
		end
		before, after = nil, nil
	end

	return {
		Frame = view,
		Load = function(from, to, color, onMissing)
			clear()
			before, after = bodyOf(from), bodyOf(to)
			local new = after
			if before == nil or new == nil then
				clear()
				return false
			end
			for i, chunk in chunks do
				chunk.Color = if i % 3 == 0
					then Color3.new(1, 1, 1)
					else color:Lerp(Color3.new(0.2, 0.2, 0.25), (i % 3) * 0.25)
			end
			task.spawn(function() -- malha que não baixa deixaria o palco vazio
				local missing = false
				ContentProvider:PreloadAsync({ new.Model }, function(_, fetched)
					missing = missing or fetched ~= Enum.AssetFetchStatus.Success
				end)
				if missing and after == new then
					onMissing()
				end
			end)
			return true
		end,
		Play = function(still)
			stop()
			local fast = game:GetService("Players").LocalPlayer:GetAttribute("FastEvolve") == true
			clock, angle = if still then look.Charge + look.Grow + look.Settle else 0, 0
			draw()
			if not still then
				loop = RunService.RenderStepped:Connect(function(dt)
					clock += dt / (if fast then TornadoConfig.Evolve.Fast.Scale else 1)
					angle += LevelUp.evolve(clock, look).Spin * dt
					draw()
				end)
			end
		end,
		Finish = function()
			clock = math.max(clock, look.Charge + look.Grow + look.Settle)
		end,
		Clear = clear,
	}
end

return EvolveStage

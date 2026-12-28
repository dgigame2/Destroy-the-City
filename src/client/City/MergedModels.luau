--!strict
-- Props de muitas peças (carro 41, caminhão 61, contêiner 44...) viram UMA peça: as peças do modelo são
-- unidas no cliente (GeometryService:UnionAsync, cores preservadas) uma vez por modelo e variante de cor, e
-- depois só clonadas. Mesmo visual, uma instância só (o custo do Roblox é o número de instâncias).
-- A união é feita em segundo plano, uma por vez; enquanto não fica pronta, get() devolve nil e quem pediu
-- monta o modelo normal. Variante = Variant % Variants (as cores seguem a paleta, só que com menos sorteios).

local GeometryService = game:GetService("GeometryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Builder = require(Shared.City.Builder)
local Templates = require(Shared.Buildings.Templates)
local QualityConfig = require(Shared.Config.QualityConfig)

local MergedModels = {}

type Baked = { Part: BasePart, Local: CFrame }

local cfg = QualityConfig.Merge
local BAKE_AT = CFrame.new(0, -400, 0) -- monta embaixo do chão (ninguém vê) durante a união
local cache: { [string]: Baked | false } = {} -- false = na fila, em andamento ou não vale a pena
local queue: { { Key: string, Name: string, Variant: number } } = {}
local working = false
local palette: any = nil
local folder: Folder? = nil

local function bake(name: string, variant: number): Baked?
	local template = Templates[name]
	if template == nil or palette == nil then
		return nil
	end
	local model = Builder.build(template :: any, palette, variant, BAKE_AT)
	local parts: { BasePart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
		end
	end
	if #parts < cfg.MinParts then
		model:Destroy()
		return nil
	end
	if folder == nil then
		local f = Instance.new("Folder")
		f.Name = "MergeBake"
		f.Parent = Workspace
		folder = f
	end
	model.Parent = folder
	local ok, result = pcall(function()
		return GeometryService:UnionAsync(parts[1], { table.unpack(parts, 2) }, {
			CollisionFidelity = Enum.CollisionFidelity.Box,
			RenderFidelity = Enum.RenderFidelity.Automatic,
			SplitApart = false,
		})
	end)
	local first = parts[1]
	local union = if ok and result then result[1] else nil
	if union == nil then
		model:Destroy()
		return nil
	end
	if union:IsA("UnionOperation") then
		union.UsePartColor = false
	end
	union.Anchored = true
	union.CanCollide = first.CanCollide
	union.CanTouch = first.CanTouch
	union.CanQuery = first.CanQuery
	union.CastShadow = first.CastShadow
	union.Name = name
	model:Destroy()
	return { Part = union, Local = BAKE_AT:Inverse() * union.CFrame }
end

local function work()
	if working then
		return
	end
	working = true
	task.spawn(function()
		while #queue > 0 do
			local job = table.remove(queue, 1) :: { Key: string, Name: string, Variant: number }
			cache[job.Key] = bake(job.Name, job.Variant) or false
		end
		working = false
	end)
end

-- Paleta da cidade (chamar antes de montar).
function MergedModels.init(cityPalette: any)
	palette = cityPalette
end

-- Peça unida pronta para este modelo e variante, ou nil (ainda não ficou pronta / não vale a pena).
function MergedModels.get(name: string, variant: number): Baked?
	local template = Templates[name]
	-- Uma união não pode substituir o prefab aprovado e suas caixas invisíveis.
	if
		template == nil
		or #(template :: any).Boxes < cfg.MinParts
		or Builder.cityVisual(name)
		or Builder.near(Builder.meshName(template :: any))
	then
		return nil
	end
	local k = variant % cfg.Variants + 1
	local key = name .. "#" .. k
	local hit = cache[key]
	if hit == nil then
		cache[key] = false
		table.insert(queue, { Key = key, Name = name, Variant = k })
		work()
		return nil
	end
	return if hit then hit else nil
end

-- Modelo com a peça unida no lugar da construção (mesmos atributos do CityWorld.building).
function MergedModels.model(baked: Baked, cframe: CFrame, id: number, name: string, tier: number): Model
	local model = Instance.new("Model")
	model.Name = name
	local part = baked.Part:Clone()
	part.CFrame = cframe * baked.Local
	part.Parent = model
	model.WorldPivot = cframe
	model:SetAttribute("BuildingId", id)
	model:SetAttribute("Tier", tier)
	model:SetAttribute("Template", name)
	return model
end

return MergedModels

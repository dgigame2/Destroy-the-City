--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local assets = ReplicatedStorage:WaitForChild("SkillAssets")
local shared = ReplicatedStorage:WaitForChild("Shared")
local config = shared.Config
local SkinSizing = require(shared.Logic.SkinSizing)
local SurfaceFallback = require(script.Parent.SurfaceFallback)
local QualityTier = require(script.Parent.QualityTier)
local skinConfig = require(config.TornadoSkinConfig)
local SpinModelConfig = require(config.SpinModelConfig)
local VisualModels = {}
export type SkinAttachment = {
	Part: BasePart,
	Anchor: BasePart?,
	Paired: boolean,
	Relative: CFrame,
}

local function galaxyV3(name: string): boolean
	return string.match(name, "_GalaxyDragonV3$") ~= nil
end

local function paintball(name: string): boolean
	return string.match(name, "_Paintball$") ~= nil
end

local skinBaseNames: { [string]: string } = {}
for _, name in skinConfig.Models do
	skinBaseNames[name] = skinConfig.Form
end
for _, family in skinConfig.FormModels do
	for form, name in family do
		skinBaseNames[name] = (form:gsub(" ", "_"))
	end
end

local skinRevision = 0
local function skinPartChanged(instance: Instance)
	local node: Instance? = instance
	while node and node ~= assets do
		if skinBaseNames[node.Name] then
			skinRevision += 1
			return
		end
		node = node.Parent
	end
end
assets.DescendantAdded:Connect(skinPartChanged)
assets.DescendantRemoving:Connect(skinPartChanged)

function VisualModels.skinRevision(): number
	return skinRevision
end

local function modelTemplate(name: string): Model?
	-- O Rojo pode sincronizar uma cópia vazia ao lado da importação válida.
	for _, template in assets:GetChildren() do
		if template.Name == name and template:IsA("Model") then
			local ready = false
			for _, part in template:GetChildren() do
				if part:IsA("MeshPart") then
					ready = part.MeshId ~= ""
					if not ready then
						break
					end
				end
			end
			if ready then
				return template
			end
		end
	end
	return nil
end

function VisualModels.clone(name: string): Model?
	local template = modelTemplate(name)
	return if template then template:Clone() else nil
end

-- Imported PBR maps can be serialized on a client even when map reads require Plugin capability.
local function hasColorMap(surface: SurfaceAppearance): boolean
	local modernOk, uri = pcall(function()
		return surface.ColorMapContent.Uri
	end)
	if modernOk and uri and uri ~= "" then
		return true
	end
	local legacyOk, assetId = pcall(function()
		return surface.ColorMap
	end)
	if legacyOk and assetId ~= "" then
		return true
	end
	-- If neither API is readable, the SurfaceAppearance itself is the available marker.
	return not modernOk and not legacyOk
end

local function hasTexture(piece: MeshPart): boolean
	if piece.TextureID ~= "" or piece.TextureContent.Uri ~= nil then
		return true
	end
	local surface = piece:FindFirstChildOfClass("SurfaceAppearance")
	return surface ~= nil and hasColorMap(surface)
end

-- Um grupo faltando quebra o movimento em peças; o chamador volta ao Breeze original.
local function skinTemplate(name: string): Model?
	local baseName = skinBaseNames[name]
	local definition = if baseName then SpinModelConfig.Models[baseName] else nil
	if not definition then
		return nil
	end
	for _, template in assets:GetChildren() do
		if template.Name ~= name or not template:IsA("Model") then
			continue
		end
		local ready = true
		for group in definition.Pieces do
			if name == "Breeze_Paintball" and group == "Leaves" then
				continue -- A arte aprovada troca as folhas por pingos, sem alterar os outros grupos.
			end
			local piece = template:FindFirstChild(group)
			if not piece or not piece:IsA("MeshPart") or (piece.MeshId == "" and not piece.MeshContent.Uri) then
				ready = false
				break
			end
			if not hasTexture(piece) then
				ready = false
				break
			end
		end
		if ready and paintball(name) then
			local marks = template:FindFirstChild("FX_PaintRoot")
			ready = marks ~= nil
				and marks:IsA("MeshPart")
				and (marks.MeshId ~= "" or marks.MeshContent.Uri ~= nil)
				and hasTexture(marks)
		end
		if ready and galaxyV3(name) then
			local serpent = template:FindFirstChild("Serpent")
			local outer = template:FindFirstChild("Outer")
			if
				not outer
				or not outer:IsA("MeshPart")
				or not serpent
				or not serpent:IsA("MeshPart")
				or (serpent.MeshId == "" and not serpent.MeshContent.Uri)
			then
				ready = false
			else
				ready = hasTexture(serpent)
			end
		end
		if ready then
			return template
		end
	end
	return nil
end

function VisualModels.hasSkin(name: string): boolean
	return skinTemplate(name) ~= nil
end

local function meanWidth(size: Vector3): number
	return (size.X + size.Z) / 2
end

-- O dragão foi modelado bem mais largo que o tornado. Encolhe só a largura, em torno do eixo em que ele gira
-- (a altura e o funil não mudam), para a skin não passar do tamanho do modelo sem skin.
local function fitSerpent(name: string, model: Model)
	local baseName = skinBaseNames[name]
	local serpent = model:FindFirstChild("Serpent")
	local normal = modelTemplate(baseName)
	if not normal or not serpent or not serpent:IsA("MeshPart") then
		return
	end
	local fit =
		SkinSizing.ornamentFit(meanWidth(serpent.Size), meanWidth(normal:GetExtentsSize()), skinConfig.OrnamentMinFit)
	-- no Twin o dragão envolve os dois funis e gira no centro do modelo (ver skinAttachments)
	local origin = SpinModelConfig.Models[baseName].Pieces.Outer.Origin
	local axis = if baseName == "Twin_Vortex" then Vector3.zero else Vector3.new(origin[1], 0, origin[3])
	local pivot = model:GetPivot()
	local pose = pivot:ToObjectSpace(serpent.CFrame)
	local shrink = Vector3.new(fit, 1, fit)
	serpent.Size *= shrink
	serpent.CFrame = pivot * (CFrame.new(axis + (pose.Position - axis) * shrink) * pose.Rotation)
end

function VisualModels.cloneSkin(name: string): Model?
	local template = skinTemplate(name)
	if not template then
		return nil
	end
	for _, part in template:GetChildren() do
		if part:IsA("MeshPart") and part.MeshSize.Magnitude == 0 then
			warn(`[skins] {name} com MeshSize 0 aparece gigante: rode tools/consertar_malhas_skins.luau no Studio`)
			break
		end
	end
	local model = template:Clone()
	if galaxyV3(name) then
		for _, part in model:GetChildren() do
			SurfaceFallback.watch(part, QualityTier.current().Name == "Low")
		end
	end
	fitSerpent(name, model)
	return model
end

-- Usa os centros das malhas da skin sem deslocar os eixos de giro nem alterar o perfil.
function VisualModels.spinForSkin(name: string, model: Model, base: SpinModelConfig.Model): SpinModelConfig.Model
	if skinBaseNames[name] == skinConfig.Form and not galaxyV3(name) and not paintball(name) then
		return base
	end
	local result = table.clone(base)
	local pieces = table.clone(base.Pieces)
	local pivot = model:GetPivot()
	for group, recipe in base.Pieces do
		local part = model:FindFirstChild(group)
		if part and part:IsA("MeshPart") then
			local center = pivot:PointToObjectSpace(part.Position)
			local adjusted = table.clone(recipe)
			adjusted.Center = { center.X - recipe.Origin[1], center.Y - recipe.Origin[2], center.Z - recipe.Origin[3] }
			pieces[group] = adjusted
		end
	end
	result.Pieces = pieces
	return result
end

-- Guarda offsets em unidades de origem, antes do primeiro ScaleTo.
function VisualModels.skinAttachments(name: string, model: Model): { SkinAttachment }?
	if not galaxyV3(name) and not paintball(name) then
		return nil
	end
	local pivot, scale = model:GetPivot(), model:GetScale()
	local outer = model:FindFirstChild("Outer")
	local attachments: { SkinAttachment } = {}
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and (child.Name == "Serpent" or string.sub(child.Name, 1, 3) == "FX_") then
			-- No Twin, um dragão rígido envolve os dois funis. Usar o eixo de Outer
			-- arrancaria a cauda da segunda coluna durante a volta.
			local paired = child.Name == "Serpent" and skinBaseNames[name] == "Twin_Vortex"
			local anchor = if child.Name == "Serpent"
					and not paired
					and outer
					and outer:IsA("BasePart")
				then outer
				else nil
			local relative = (if anchor then anchor.CFrame else pivot):ToObjectSpace(child.CFrame)
			table.insert(attachments, {
				Part = child,
				Anchor = anchor,
				Paired = paired,
				Relative = CFrame.new(relative.Position / scale) * relative.Rotation,
			})
		end
	end
	return attachments
end

-- Escala por stud de altura da forma e largura / altura do modelo sem skin. Chamar antes de montar o clone.
function VisualModels.tornadoSizing(model: Model, baseName: string): (number, number)
	local normal = modelTemplate(baseName) or model
	local size = normal:GetExtentsSize()
	local funnel, normalFunnel = model:FindFirstChild("Outer"), normal:FindFirstChild("Outer")
	local perHeight = if funnel
			and funnel:IsA("BasePart")
			and normalFunnel
			and normalFunnel:IsA("BasePart")
		then SkinSizing.perHeight(model:GetScale(), funnel.Size.Y, normalFunnel.Size.Y, size.Y)
		else model:GetScale() / model:GetExtentsSize().Y
	return perHeight, math.max(size.X, size.Z) / size.Y
end

-- Fator horizontal para a forma baseName ter a largura vista do modelo shapeName na mesma altura (TornadoConfig.Shape).
function VisualModels.formWidth(baseName: string, shapeName: string?): number
	local own, shape = modelTemplate(baseName), if shapeName then modelTemplate(shapeName) else nil
	if not own or not shape then
		return 1
	end
	local a, b = own:GetExtentsSize(), shape:GetExtentsSize()
	return (math.max(b.X, b.Z) / b.Y) / (math.max(a.X, a.Z) / a.Y)
end

-- Estica só na horizontal as peças em pé (X e Z iguais, então o giro em Y não deforma); o ScaleTo mantém a proporção.
function VisualModels.stretch(model: Model, wide: number)
	if wide == 1 then
		return
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and math.abs(part.CFrame.UpVector.Y) > 0.99 then
			part.Size *= Vector3.new(wide, 1, wide)
		end
	end
end

-- Maior lado do modelo sem skin da mesma forma: enquadra todas as skins igual no preview.
function VisualModels.previewSize(name: string): number?
	local normal = modelTemplate(skinBaseNames[name] or name)
	if not normal then
		return nil
	end
	local size = normal:GetExtentsSize()
	return math.max(size.X, size.Y, size.Z)
end

function VisualModels.fitWidth(model: Model, width: number)
	local size = model:GetExtentsSize()
	model:ScaleTo(model:GetScale() * width / math.max(size.X, size.Z))
end

return VisualModels

--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local assets = ReplicatedStorage:WaitForChild("SkillAssets")
local config = ReplicatedStorage:WaitForChild("Shared").Config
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

function VisualModels.clone(name: string): Model?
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
				return template:Clone()
			end
		end
	end
	return nil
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
		if ready and galaxyV3(name) then
			local serpent = template:FindFirstChild("Serpent")
			local outer = template:FindFirstChild("Outer")
			if not outer or not outer:IsA("MeshPart") or not serpent or not serpent:IsA("MeshPart") then
				ready = false
			elseif serpent.MeshId == "" and not serpent.MeshContent.Uri then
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

function VisualModels.cloneSkin(name: string): Model?
	local template = skinTemplate(name)
	return if template then template:Clone() else nil
end

-- Usa os centros das malhas da skin sem deslocar os eixos de giro nem alterar o perfil.
function VisualModels.spinForSkin(name: string, model: Model, base: SpinModelConfig.Model): SpinModelConfig.Model
	if skinBaseNames[name] == skinConfig.Form and not galaxyV3(name) then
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
	if not galaxyV3(name) then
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

function VisualModels.fitWidth(model: Model, width: number)
	local size = model:GetExtentsSize()
	model:ScaleTo(model:GetScale() * width / math.max(size.X, size.Z))
end

return VisualModels

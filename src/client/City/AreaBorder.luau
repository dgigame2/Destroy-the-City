--!strict
-- Tracejado no chão em volta da área que o jogador consegue destruir (TutorialConfig.Area; contas em Logic/Tutorial.dashes).
-- new(cor) devolve show(rect, y): rect {minX, minZ, maxX, maxZ} em studs, nil esconde. Peças reaproveitadas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Tutorial = require(Shared.Logic.Tutorial)
local A = require(Shared.Config.TutorialConfig).Area

local AreaBorder = {}

function AreaBorder.new(color: Color3): ({ number }?, number?) -> ()
	local folder = Instance.new("Folder")
	folder.Name = "TutorialArea"
	local parts: { Part } = {}
	local shown: { number }? = nil
	return function(rect: { number }?, y: number?)
		if rect == shown then
			return
		end
		shown = rect
		folder.Parent = if rect then Workspace else nil
		if rect == nil then
			return
		end
		local g = A.Gap
		local dashes = Tutorial.dashes({ rect[1] - g, rect[2] - g, rect[3] + g, rect[4] + g }, A.Dash, A.Space, A.Max)
		for i, d in dashes do
			local part = parts[i]
			if part == nil then
				part = Instance.new("Part")
				part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
				part.CastShadow = false
				part.Material = Enum.Material.Neon
				part.Color = color
				part.Parent = folder
				parts[i] = part
			end
			part.Transparency = 0
			part.Size = Vector3.new(if d.AlongX then d.Length else A.Width, 0.5, if d.AlongX then A.Width else d.Length)
			part.Position = Vector3.new(d.X, (y or 0) + 0.3, d.Z)
		end
		for i = #dashes + 1, #parts do
			parts[i].Transparency = 1
		end
	end
end

return AreaBorder

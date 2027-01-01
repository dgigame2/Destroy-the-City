--!strict
-- Eye of the Storm / RainFx architecture: recycle visible native world pieces and place each fall directly by CFrame.
-- The rain appearance is not reused: ash uses short drifting irregular grey flakes and small mineral debris.
-- Never touch Lighting/Atmosphere, and no content/texture permission is required for the primary effect.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.AshfallFallConfig)
local AreaLook = require(Shared.Config.PvpConfig).AreaLook
local Fall = require(Shared.Logic.AshfallFall)
local Options = require(script.Parent.Parent.Options)
local QualityTier = require(script.Parent.QualityTier)
local AreaFill = require(script.Parent.AreaFill)
local SkillRangeOutline = require(script.Parent.SkillRangeOutline)

local AshfallFx = {}

local function gustPart(parent: Instance, i: number): Part
	local p = Instance.new("Part")
	p.Name = "AshfallLowGust"
	p.Shape = Enum.PartType.Ball
	p.Material = Enum.Material.SmoothPlastic
	p.Color = if i % 3 == 0 then Config.GustMid else Config.GustHi
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = true, false, false, false, false, true
	p.Transparency = 1
	p.Parent = parent
	return p
end

local function ashPart(parent: Instance, name: string, i: number): BasePart
	local p: BasePart = if i % 3 == 0 then Instance.new("CornerWedgePart") else Instance.new("WedgePart")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = true, false, false, false, false, true
	p.Material = Enum.Material.SmoothPlastic
	p.Color = Config.Color[1 + i % #Config.Color]
	if name == "AshfallFlake" and i % 4 ~= 0 then
		p.Material = Enum.Material.Neon
	elseif name == "AshfallStone" then
		p.Color = Config.StoneColor
	end
	p.Transparency = 1
	p.Parent = parent
	return p
end

-- Renderer callback contract stays the same as SkillLooks' current Ashfall builder.
function AshfallFx.new(parent: Instance)
	local tier = QualityTier.current().Name
	local reduced = GuiService.ReducedMotionEnabled
	local scheduled = (Config.Count :: any)[tier] or Config.Count.Medium
	local budget = if reduced then math.min(scheduled, Config.ReducedCount) else scheduled
	local folder = Instance.new("Folder")
	folder.Name = "AshfallStorm"
	folder:SetAttribute("VfxRevision", "HurricaneAshFallV4")
	folder.Parent = parent

	local random = Random.new(21522)
	local flakes = {}
	for i = 1, budget do
		local scalar = random:NextNumber()
		local p = ashPart(folder, "AshfallFlake", i)
		table.insert(flakes, {
			Part = p,
			Angle = (i - 1) * 2.39996323,
			Radius = Fall.lane(scalar, i % 3 == 0),
			Phase = (i - 1) / budget,
			Period = random:NextNumber(Config.FallPeriod[1], Config.FallPeriod[2]),
			Height = random:NextNumber(Config.Height[1], Config.Height[2]),
			Size = 0.77 + 0.5 * scalar,
			Rotation = random:NextNumber(-1.1, 1.1),
		})
	end
	local debris = {}
	for i = 1, (if reduced then Config.Debris.Low else (Config.Debris :: any)[tier] or Config.Debris.Medium) do
		table.insert(debris, {
			Part = ashPart(folder, "AshfallStone", i * 3),
			Phase = i * 0.268,
			Angle = i * 2.39996323,
		})
	end
	local gusts = {}
	local gustBudget = if reduced then Config.Gusts.Low else (Config.Gusts :: any)[tier] or Config.Gusts.Medium
	for i = 1, gustBudget do
		table.insert(gusts, gustPart(folder, i))
	end
	local area = AreaFill.new(folder, Config.Range.Color)
	local outline = SkillRangeOutline.new(Config.Range.Color, tier == "Low" or reduced)

	local hidden = false
	local disposed = false
	local function hide()
		if hidden then
			return
		end
		hidden = true
		for _, f in flakes do
			f.Part.Transparency = 1
		end
		for _, f in debris do
			f.Part.Transparency = 1
		end
		for _, p in gusts do
			p.Transparency = 1
		end
		SkillRangeOutline.update(outline, Vector3.zero, 0, 0)
		AreaFill.update(area, Vector3.zero, 0, 0)
	end
	return {
		Update = function(center: Vector3, radius: number, t: number, _zone: any, progress: number)
			if disposed then
				return
			end
			local quality = math.clamp(Options.fxScale(), 0, 1)
			local camera = Workspace.CurrentCamera
			if
				radius <= 0.01
				or quality <= 0.01
				or (
					camera
					and (camera.CFrame.Position - center).Magnitude > math.max(Config.MaxViewDistance, radius * 5)
				)
			then
				hide()
				return
			end
			hidden = false
			local fade = Fall.opacity(t, progress, Config.FadeOut)
			local scale = if reduced then 0.69 else 1
			local upperVisible = math.max(1, math.ceil(budget * (0.58 + 0.42 * quality)))
			SkillRangeOutline.update(outline, center, radius, Config.Range.Opacity * fade, AreaLook.Bold)
			AreaFill.update(area, center, radius, fade)

			-- Ash remains entirely in the indicated skill cylinder, even at full lean, including its half-diagonal.
			for i, f in flakes do
				local p = Fall.phase(f.Phase, t * scale, f.Period)
				local a = f.Angle + (0.29 + 0.63 * p) * scale + t * 0.49 * scale
				local h = math.clamp(radius * 0.043 * f.Size, 0.85, 6.3)
				local w = math.clamp(radius * 0.015 * f.Size, 0.38, 1.78)
				local psize = Vector3.new(w * 0.84, h, w * 0.72)
				local r = Fall.boundRadial(f.Radius + 0.028 * math.sin(p * math.pi), psize.Magnitude * 0.5, radius)
				local y = math.max(h * 0.55, radius * Config.FloorOffset + radius * f.Height * (1 - p))
				local pos = center + Vector3.new(math.cos(a) * r, y, math.sin(a) * r)
				f.Part.Size = psize
				f.Part.CFrame = CFrame.new(pos)
					* CFrame.Angles(Config.Tilt * math.sin(a), f.Rotation + t * 0.8, -Config.Tilt * math.cos(a))
				f.Part.Transparency = if i <= upperVisible
					then 1 - Config.MinOpacity * fade * Fall.edge(p) * (0.82 + 0.18 * quality)
					else 1
			end
			-- Broken, overlapping wisps sweep the outer floor, never a solid wall or over the player.
			for i, part in gusts do
				local phase = Fall.phase((i - 1) / #gusts, t * scale, 1.04 + (i % 4) * 0.12)
				local angle = i * 2.39996323 + t * (if reduced then 0.31 else 1.18) + 0.32 * phase
				local stretch = 0.75 + 0.48 * phase
				local length = math.min(radius * 0.24, 26) * stretch
				local thickness = math.min(radius * (0.024 + 0.006 * (i % 3)), 3.9) * stretch
				local width = math.min(radius * 0.073, 9.6)
				local size = Vector3.new(length, thickness, width)
				local r = Fall.boundRadial(0.70 + 0.12 * phase, size.Magnitude * 0.5, radius)
				local relativeY = radius * (0.038 + 0.045 * math.sin(phase * math.pi)) + thickness * 0.5
				local pos = center + Vector3.new(math.cos(angle) * r, relativeY, math.sin(angle) * r)
				part.Size = size
				part.CFrame = CFrame.new(pos) * CFrame.Angles(0, -angle + math.pi * 0.5, 0.04)
				part.Transparency = 1 - 0.46 * fade * Fall.edge(phase) * (0.7 + 0.3 * quality)
			end
			for i, f in debris do
				local p = Fall.phase(f.Phase, t * scale, 1.37 + (i % 4) * 0.13)
				local a = f.Angle + t * 0.95 * scale
				local side = math.clamp(radius * (0.014 + (i % 3) * 0.003), 0.48, 1.9)
				local ps = Vector3.new(side, side * 0.63, side * 0.7)
				local r = Fall.boundRadial(0.74 + 0.09 * p, ps.Magnitude * 0.5, radius)
				local pos = center
					+ Vector3.new(math.cos(a) * r, radius * (0.067 + 0.21 * math.sin(math.pi * p)), math.sin(a) * r)
				f.Part.Size = ps
				f.Part.CFrame = CFrame.new(pos) * CFrame.Angles(t * 1.27 + i, a, -t * 1.8 - i)
				f.Part.Transparency = 1 - fade * Fall.edge(p) * (0.58 + 0.23 * quality)
			end
		end,
		Destroy = function()
			if disposed then
				return
			end
			disposed = true
			SkillRangeOutline.destroy(outline)
			folder:Destroy()
		end,
	}
end

-- SkillLooks calls finish separately. No global grade or texture-dependent flash.
function AshfallFx.finish(_parent: Instance, _center: Vector3, _radius: number) end

return AshfallFx

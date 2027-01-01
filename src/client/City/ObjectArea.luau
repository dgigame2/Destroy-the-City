--!strict
-- Skill do objeto (G): círculo vermelho no chão em cada ponto onde ele vai bater, do uso até o golpe (sem alvo: onde ele
-- cai vazio). Os pontos são os do servidor (WindFx). Só desenho. Cofre, prédio e meteoro têm o próprio (ObjectFx).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ObjectFxConfig = require(Shared.Config.ObjectFxConfig)
local PvpConfig = require(Shared.Config.PvpConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local AreaFill = require(script.Parent.AreaFill)
local Kit = require(script.Parent.ObjectFxKit)
local SkillRangeOutline = require(script.Parent.SkillRangeOutline)

local ObjectArea = {}

local C = PvpConfig.ObjectArea
local Look = PvpConfig.AreaLook
local COLOR = Color3.fromRGB(table.unpack(C.Color))
local waiting: string? = nil
local waitUntil = 0

-- O jogador usou a skill deste objeto: os golpes dele que chegarem agora ganham o círculo (os automáticos não).
function ObjectArea.expect(id: string)
	waiting, waitUntil = id, os.clock() + C.Wait
end

function ObjectArea.land(id: string, points: { Vector3 }, from: Vector3, tornado: number)
	if id ~= waiting or os.clock() > waitUntil then
		return
	end
	local timing = ObjectFxConfig.Strikes[id]
	local radius = math.max(tornado * C.PerRadius, C.Min)
	for i, point in points do
		local at = Vector3.new(point.X, from.Y - TornadoConfig.RootToGround, point.Z)
		local hit = if timing then timing.Lead + (i - 1) * timing.Gap else ObjectFxConfig.Contact[id] or 0.5
		local fill = AreaFill.new(Workspace, COLOR, nil, C.Slices)
		local line = SkillRangeOutline.new(COLOR, true)
		Kit.run(hit + C.Fade, function(age)
			local shown = math.clamp(math.min(age / Look.FadeIn, (hit + C.Fade - age) / C.Fade), 0, 1)
			AreaFill.update(fill, at, radius, shown)
			SkillRangeOutline.update(line, at, radius, shown, Look.Bold)
		end, function()
			AreaFill.destroy(fill)
			SkillRangeOutline.destroy(line)
		end)
	end
end

return ObjectArea

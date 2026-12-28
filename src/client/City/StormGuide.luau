--!strict
-- Orbs especiais: onde estão e a faixa que leva até elas (remote OrbAlert do Match/OrbService).
-- OrbAlert(x, z) = a STORM ORB nasceu ali; OrbAlert() sem posição = acabou (pega, sumiu ou saiu da partida).
-- OrbAlert(x, z, tipo) = nasceu uma orb rara (paga) do servidor.
-- Sem setas no chão: a faixa (OrbStrip) aponta, e quem fica parado ganha a seta grande do TutorialClient em cima dela.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local OrbConfig = require(Shared.Config.OrbConfig)
local Remotes = require(Shared.Remotes)

local OrbClient = require(script.Parent.OrbClient)
local OrbStrip = require(script.Parent.OrbStrip)

local StormGuide = {}

local storm: Vector3? = nil

-- Lugar da Storm Orb viva (nil = não há).
function StormGuide.where(): Vector3?
	return storm
end

local function buff(tier: number): boolean
	local info = OrbConfig.Tiers[tier]
	return info.Kind ~= nil or info.Storm == true
end

-- A orb de buff mais perto, grátis ou paga: a faixa mostra o preço da paga.
local function pick(x: number, z: number): OrbStrip.Target?
	local at, _, tier = OrbClient.nearest(x, z, buff)
	return if at and tier then { X = at.X, Z = at.Z, Tier = tier } else nil
end

function StormGuide.init()
	Remotes.event(Remotes.Names.Events.OrbAlert).OnClientEvent:Connect(function(x: number?, z: number?, rare: number?)
		if not rare then
			storm = if x and z then Vector3.new(x, 0, z) else nil
		end
	end)
	OrbStrip.init(pick)
end

return StormGuide

--!strict
-- Orbs especiais: onde estão e a faixa que leva até elas (remote OrbAlert do Match/OrbService).
-- OrbAlert(x, z) = a STORM ORB nasceu ali; OrbAlert() sem posição = acabou (pega, sumiu ou saiu da partida).
-- OrbAlert(x, z, tipo) = nasceu uma orb rara (paga) do servidor.
-- Sem setas no chão: a faixa (OrbStrip) aponta, e quem fica parado ganha a seta grande do TutorialClient em cima dela.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local OrbConfig = require(Shared.Config.OrbConfig)
local Remotes = require(Shared.Remotes)

local OrbStrip = require(script.Parent.OrbStrip)

local StormGuide = {}

local player = Players.LocalPlayer
local storm: Vector3? = nil
local stormTarget: OrbStrip.Target? = nil
local rareTarget: OrbStrip.Target? = nil

-- Lugar da Storm Orb viva (nil = não há).
function StormGuide.where(): Vector3?
	return storm
end

-- A rara recém-nascida passa na frente por PaidSeconds; depois volta a Storm, que fica até acabar.
local function pick(): OrbStrip.Target?
	if rareTarget and os.clock() - rareTarget.Since > OrbConfig.Strip.PaidSeconds then
		rareTarget = nil
	end
	return rareTarget or stormTarget
end

function StormGuide.init()
	Remotes.event(Remotes.Names.Events.OrbAlert).OnClientEvent:Connect(function(x: number?, z: number?, rare: number?)
		if rare then
			if x and z and OrbConfig.Tiers[rare] then
				rareTarget = { X = x, Z = z, Tier = rare, Since = os.clock() }
			end
			return
		end
		storm = if x and z then Vector3.new(x, 0, z) else nil
		stormTarget = if x and z then { X = x, Z = z, Tier = OrbConfig.Buff.StormTier, Since = os.clock() } else nil
	end)
	for _, kind in { "Xp", "Build" } do -- comprou (pela faixa ou encostando): a faixa daquela orb já cumpriu
		player:GetAttributeChangedSignal(`Buff{kind}Until`):Connect(function()
			local tier = rareTarget and OrbConfig.Tiers[rareTarget.Tier]
			if tier and tier.Kind == kind and player:GetAttribute("Buff" .. kind) == tier.Mult then
				rareTarget = nil
			end
		end)
	end
	OrbStrip.init(pick)
end

return StormGuide

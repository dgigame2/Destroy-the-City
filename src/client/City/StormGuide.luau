--!strict
-- STORM ORB: aviso de que ela nasceu e onde está (remote OrbAlert do Match/OrbService).
-- OrbAlert(x, z) = nasceu ali; OrbAlert() sem posição = acabou (pega, sumiu ou saiu da partida).
-- Sem setas no chão: quem fica parado ganha a seta grande do TutorialClient em cima dela.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local OrbConfig = require(Shared.Config.OrbConfig)
local Remotes = require(Shared.Remotes)

local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)

local UiConfig = require(game:GetService("ReplicatedStorage").Shared.Config.UiConfig)
local BigNotice = require(script.Parent.BigNotice)

local StormGuide = {}

local TEXT = "STORM ORB NEARBY! Grab it: 2x XP"

local stormTier = OrbConfig.Tiers[OrbConfig.Buff.StormTier]
local stormColor = Color3.fromRGB(stormTier.Color[1], stormTier.Color[2], stormTier.Color[3])

local player = Players.LocalPlayer
local storm: Vector3? = nil

-- Lugar da Storm Orb viva (nil = não há).
function StormGuide.where(): Vector3?
	return storm
end

function StormGuide.init()
	Remotes.event(Remotes.Names.Events.OrbAlert).OnClientEvent:Connect(function(x: number?, z: number?, rare: number?)
		if rare then -- orb rara do servidor: aviso grande (a marca brilhando é da própria orb); não mexe na seta da Storm
			local tier = OrbConfig.Tiers[rare]
			if tier and not player:GetAttribute("TutorialActive") then
				local build = tier.Kind == "Build"
				BigNotice.show(
					if build then UiConfig.BuffHud.Icons.Build else UiConfig.BuffHud.Icons.Xp,
					if build then "2x DAMAGE ORB SPAWNED!" else "3x XP ORB SPAWNED!",
					"Find the glow on the map!",
					if build then OrbConfig.Notice.BuildColor else OrbConfig.Notice.XpColor
				)
			end
			return
		end
		storm = if x and z then Vector3.new(x, 0, z) else nil
		if storm and not player:GetAttribute("TutorialActive") then
			InterfaceController.toast(TEXT, stormColor, true, "StormOrb", "\u{26A1}")
		end
	end)
end

return StormGuide

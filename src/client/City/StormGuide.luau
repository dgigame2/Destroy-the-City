--!strict
-- STORM ORB: aviso + setas no chão do jogador até a Storm Orb (remote OrbAlert do Match/OrbService).
-- OrbAlert(x, z) = nasceu ali; OrbAlert() sem posição = acabou (pega, sumiu ou saiu da partida).
-- Mesmo jeito das setas do FirstGuide (Logic/GuidePath), na cor da Storm Orb.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GuidePath = require(Shared.Logic.GuidePath)
local Tornado = require(Shared.Logic.Tornado)
local OrbConfig = require(Shared.Config.OrbConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local Remotes = require(Shared.Remotes)

local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)
local SvgIcons = require(script.Parent.Parent.Ui.SvgIcons)

local StormGuide = {}

local SPACING = 10 -- studs entre setas (escala com o tamanho do tornado)
local MAX_ARROWS = 7
local SPEED = 16 -- studs/s que as setas andam
local STOP = 12 -- para de desenhar a tão perto da orb (mais o raio do tornado)
local TEXT = "STORM ORB! Follow the arrows: 2x XP"

local stormTier = OrbConfig.Tiers[OrbConfig.Buff.StormTier]
local color = Color3.fromRGB(stormTier.Color[1], stormTier.Color[2], stormTier.Color[3])

function StormGuide.init()
	local player = Players.LocalPlayer
	local folder = Instance.new("Folder")
	folder.Name = "StormGuide"
	folder.Parent = Workspace
	local arrows: { Part } = {}
	local target: Vector3? = nil

	local function arrow(): Part
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Transparency = 1
		part.Size = Vector3.new(4, 0.2, 4)
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Top
		gui.AlwaysOnTop = true
		gui.PixelsPerStud = 40
		gui.Parent = part
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Text = "▲"
		label.TextScaled = true
		label.TextColor3 = color
		label.TextStrokeTransparency = 0
		label.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
		SvgIcons.arrow(gui, label, 0)
		return part
	end

	local function hideAll()
		for _, part in arrows do
			part.Parent = nil
		end
	end

	Remotes.event(Remotes.Names.Events.OrbAlert).OnClientEvent:Connect(function(x: number?, z: number?)
		if x and z then
			target = Vector3.new(x, 0, z)
			if not player:GetAttribute("TutorialActive") then
				InterfaceController.toast(TEXT, color, true, "StormOrb", "\u{26A1}")
			end
		else
			target = nil
			hideAll()
		end
	end)

	RunService.RenderStepped:Connect(function()
		local goal = target
		-- fwjelaa-ignore: findfirstchild-chain (resultado guardado e conferido logo abaixo)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if goal == nil or root == nil or player:GetAttribute("TutorialActive") then
			hideAll()
			return
		end
		local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
		local radius = Tornado.radius(TornadoConfig :: Tornado.Config, level)
		local scale = math.max(1, radius / 8) -- tornado grande: setas maiores e mais espaçadas
		local pos = root.Position
		local list = {}
		if (Vector3.new(pos.X, 0, pos.Z) - goal).Magnitude > radius + STOP then
			local points = { { pos.X, pos.Z }, { goal.X, goal.Z } }
			list = GuidePath.arrows(points, SPACING * scale, os.clock() * SPEED * scale, MAX_ARROWS)
		end
		for i = #arrows + 1, #list do
			arrows[i] = arrow()
		end
		local floorY = pos.Y - 2.5
		for i, part in arrows do
			local a = list[i]
			part.Parent = if a then folder else nil
			if a then
				part.Size = Vector3.new(4 * scale, 0.2, 4 * scale)
				local at = Vector3.new(a.X, floorY, a.Z)
				part.CFrame = CFrame.lookAt(at, at + Vector3.new(a.DirX, 0, a.DirZ))
			end
		end
	end)
end

return StormGuide

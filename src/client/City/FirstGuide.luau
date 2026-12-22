--!strict
-- Guia da 1ª destruição: setas no chão do jogador até a construção mais perto, para destruir algo em menos de 30 s.
-- Só conclui com o progresso do próprio jogador; outro tornado derrubar algo não desliga as setas.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GuidePath = require(Shared.Logic.GuidePath)
local Tutorial = require(Shared.Logic.Tutorial)
local TutorialConfig = require(Shared.Config.TutorialConfig)

local CityClient = require(script.Parent.CityClient)
local SvgIcons = require(script.Parent.Parent.Ui.SvgIcons)

local FirstGuide = {}

local G = TutorialConfig.Guide
local SPACING = G.Spacing -- studs entre setas
local MAX_ARROWS = G.MaxArrows
local SPEED = G.Speed -- studs/s que as setas andam
local COLOR =
	Color3.fromRGB(TutorialConfig.Marker.Color[1], TutorialConfig.Marker.Color[2], TutorialConfig.Marker.Color[3])

function FirstGuide.init()
	local player = Players.LocalPlayer
	local folder = Instance.new("Folder")
	folder.Name = "FirstGuide"
	local arrows: { Part } = {}
	local finished = false

	local connections: { RBXScriptConnection } = {}

	local function finish()
		finished = true
		for _, connection in connections do
			connection:Disconnect()
		end
		for _, part in arrows do
			part:Destroy() -- setas escondidas (Parent = nil) não morrem com a pasta
		end
		folder:Destroy()
	end

	local function arrow(): Part
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Transparency = 1
		part.Size = Vector3.new(G.Size, 0.2, G.Size)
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
		label.TextColor3 = COLOR
		label.TextStrokeTransparency = 0
		label.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
		SvgIcons.arrow(gui, label, 0)
		part.Parent = folder
		return part
	end

	local nextSearch = 0
	local target: Vector3? = nil
	table.insert(
		connections,
		RunService.RenderStepped:Connect(function()
			if finished then
				return
			end
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local level = player:GetAttribute("TornadoLevel") :: number?
			if level == nil then
				return
			end
			if
				not Tutorial.firstGuide(
					player:GetAttribute("TutorialDone") == true,
					player:GetAttribute("TutorialFirstDestroy") == true,
					level,
					(player:GetAttribute("TornadoXp") :: number?) or 0
				)
			then
				finish()
				return
			end
			if
				root == nil
				or player:GetAttribute("InMatch") ~= true
				or not CityClient.isReady()
				or GuiService.MenuIsOpen
			then
				folder.Parent = nil
				return
			end
			folder.Parent = workspace
			if os.clock() >= nextSearch then
				nextSearch = os.clock() + 0.5
				target = CityClient.nearestTarget(root.Position.X, root.Position.Z, level, true)
			end
			local pos = root.Position
			local points = if target then { { pos.X, pos.Z }, { target.X, target.Z } } else {}
			local list = if target
				then GuidePath.arrows(
					points,
					SPACING,
					if GuiService.ReducedMotionEnabled then 0 else os.clock() * SPEED,
					MAX_ARROWS
				)
				else {}
			for i = #arrows + 1, #list do
				arrows[i] = arrow()
			end
			local floorY = pos.Y - 2.5
			for i, part in arrows do
				local a = list[i]
				part.Parent = if a then folder else nil
				if a then
					local at = Vector3.new(a.X, floorY, a.Z)
					part.CFrame = CFrame.lookAt(at, at + Vector3.new(a.DirX, 0, a.DirZ))
				end
			end
		end)
	)
end

return FirstGuide

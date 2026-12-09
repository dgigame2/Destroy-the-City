--!strict
-- Guia da 1ª destruição: setas no chão do jogador até a construção mais perto, para destruir algo em menos de 30 s.
-- Some quando algo cai perto do jogador, ao subir de nível ou depois de MAX_SECONDS (só na sessão: sem salvar).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GuidePath = require(Shared.Logic.GuidePath)

local CityClient = require(script.Parent.CityClient)
local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)

local FirstGuide = {}

local SPACING = 9 -- studs entre setas
local MAX_ARROWS = 8
local SPEED = 14 -- studs/s que as setas andam
local MAX_SECONDS = 120
local DONE_RADIUS = 90 -- queda dentro disso do jogador encerra o guia
local COLOR = Color3.fromRGB(255, 226, 90)

function FirstGuide.init()
	local player = Players.LocalPlayer
	local folder = Instance.new("Folder")
	folder.Name = "FirstGuide"
	local arrows: { Part } = {}
	local finished = false
	local started: number? = nil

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
		label.TextColor3 = COLOR
		label.TextStrokeTransparency = 0
		label.Font = Enum.Font.GothamBlack
		label.Parent = gui
		part.Parent = folder
		return part
	end

	CityClient.onDestroyed(function(_, position)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not finished and root and (root.Position - position).Magnitude < DONE_RADIUS then
			finish()
		end
	end)

	local nextSearch = 0
	local target: Vector3? = nil
	table.insert(
		connections,
		RunService.RenderStepped:Connect(function()
			if finished then
				return
			end
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
			if level > 1 then
				finish()
				return
			end
			if root == nil or player:GetAttribute("InMatch") ~= true or not CityClient.isReady() then
				return
			end
			if started == nil then
				started = os.clock()
				folder.Parent = workspace
				InterfaceController.toast("DESTROY BUILDINGS TO GROW!")
			elseif os.clock() - started > MAX_SECONDS then
				finish()
				return
			end
			if os.clock() >= nextSearch then
				nextSearch = os.clock() + 0.5
				target = CityClient.nearestTarget(root.Position.X, root.Position.Z, level)
			end
			local pos = root.Position
			local points = if target then { { pos.X, pos.Z }, { target.X, target.Z } } else {}
			local list = if target then GuidePath.arrows(points, SPACING, os.clock() * SPEED, MAX_ARROWS) else {}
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

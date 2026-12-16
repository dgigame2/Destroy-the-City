--!strict
-- Desenha os shows dos eventos ADMIN (COW PARTY, SHARK ATTACK, METEOR STORM, SHARK & COW PARTY: o servidor manda "Cow"/"Shark"). Só aparência: o servidor derruba e paga.
-- O servidor manda AdminFx(tipo, x, z, x2, z2, segundos); o raio do aviso vem de MonetizationConfig.Admin.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local Remotes = require(Shared.Remotes)

local AdminFxClient = {}

local DROP_HEIGHT = 160

local radii: { [string]: number } = {}
for _, def in MonetizationConfig.Admin do
	if def.Kind and def.Radius then
		radii[def.Kind] = def.Radius
	end
end

local function part(size: Vector3, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = Workspace
	return p
end

local function groundY(x: number, z: number): number
	local hit = Workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -800, 0))
	return if hit then hit.Position.Y else 0
end

local function tween(instance: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(instance, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad), goal):Play()
end

-- círculo vermelho no chão que marca onde vai cair (some na queda)
local function warning(x: number, y: number, z: number, radius: number, seconds: number)
	local disc = part(Vector3.new(0.3, radius * 2, radius * 2), Color3.fromRGB(255, 60, 40))
	disc.Shape = Enum.PartType.Cylinder
	disc.Transparency = 0.7
	disc.CFrame = CFrame.new(x, y + 0.3, z) * CFrame.Angles(0, 0, math.pi / 2)
	tween(disc, seconds, { Transparency = 0.25 }, Enum.EasingStyle.Linear)
	Debris:AddItem(disc, seconds)
end

local function boom(x: number, y: number, z: number, radius: number)
	local ball = part(Vector3.one * 4, Color3.fromRGB(255, 170, 40), Enum.Material.Neon)
	ball.Shape = Enum.PartType.Ball
	ball.Transparency = 0.1
	ball.Position = Vector3.new(x, y + 2, z)
	tween(ball, 0.5, { Size = Vector3.one * radius * 2, Transparency = 1 })
	Debris:AddItem(ball, 0.6)
end

local function meteor(x: number, z: number, seconds: number)
	local y = groundY(x, z)
	local radius = radii.Meteor or 30
	warning(x, y, z, radius, seconds)
	local rock = part(Vector3.one * 9, Color3.fromRGB(255, 120, 30), Enum.Material.Neon)
	rock.Shape = Enum.PartType.Ball
	rock.Position = Vector3.new(x, y + DROP_HEIGHT, z)
	tween(rock, seconds, { Position = Vector3.new(x, y + 4, z) }, Enum.EasingStyle.Quad)
	task.delay(seconds, function()
		rock:Destroy()
		boom(x, y, z, radius)
	end)
end

-- vaca de blocos: corpo, cabeça e manchas
local function cow(x: number, z: number, seconds: number)
	local y = groundY(x, z)
	local radius = radii.Cow or 20
	warning(x, y, z, radius, seconds)
	local model = Instance.new("Model")
	model.Name = "PartyCow"
	local body = part(Vector3.new(4, 3, 6), Color3.fromRGB(245, 245, 245))
	local head = part(Vector3.new(2.4, 2.4, 2.4), Color3.fromRGB(235, 200, 190))
	local spot = part(Vector3.new(4.1, 1.6, 2.4), Color3.fromRGB(30, 30, 30))
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(120, 50)
	gui.StudsOffset = Vector3.new(0, 4, 0)
	gui.AlwaysOnTop = true
	gui.Adornee = body
	gui.Parent = body
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Text = "MOO! +SCRAP"
	label.TextScaled = true
	label.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	label.TextColor3 = Color3.fromRGB(255, 226, 90)
	label.TextStrokeTransparency = 0
	label.Parent = gui
	for _, p in { body, head, spot } do
		p.Parent = model
	end
	model.Parent = Workspace
	local function place(base: Vector3)
		body.CFrame = CFrame.new(base)
		head.CFrame = CFrame.new(base + Vector3.new(0, 1.2, -3.6))
		spot.CFrame = CFrame.new(base + Vector3.new(0, 0.4, 0.5))
	end
	local top = Vector3.new(x, y + 1.5 + DROP_HEIGHT, z)
	local started = os.clock()
	task.spawn(function()
		while os.clock() - started < seconds do
			local a = (os.clock() - started) / seconds
			place(top:Lerp(Vector3.new(x, y + 1.5, z), a * a))
			task.wait()
		end
		place(Vector3.new(x, y + 1.5, z))
		boom(x, y, z, 6)
		task.wait(6)
		model:Destroy()
	end)
end

-- barbatana cinza que cruza a cidade, com a água escura por baixo
local function shark(x: number, z: number, x2: number, z2: number, seconds: number)
	local y = groundY((x + x2) / 2, (z + z2) / 2)
	local from, to = Vector3.new(x, y + 3, z), Vector3.new(x2, y + 3, z2)
	local fin = Instance.new("WedgePart")
	fin.Anchored = true
	fin.CanCollide = false
	fin.CanQuery = false
	fin.CanTouch = false
	fin.Size = Vector3.new(2, 14, 12)
	fin.Color = Color3.fromRGB(110, 125, 140)
	fin.Material = Enum.Material.SmoothPlastic
	fin.Parent = Workspace
	local wake = part(Vector3.new(0.4, 26, 26), Color3.fromRGB(30, 90, 150), Enum.Material.Glass)
	wake.Shape = Enum.PartType.Cylinder
	wake.Transparency = 0.4
	local started = os.clock()
	task.spawn(function()
		while os.clock() - started < seconds do
			local at = from:Lerp(to, (os.clock() - started) / seconds)
			fin.CFrame = CFrame.lookAt(at + Vector3.new(0, 4, 0), at + Vector3.new(0, 4, 0) + (to - from).Unit)
			wake.CFrame = CFrame.new(at.X, y + 0.4, at.Z) * CFrame.Angles(0, 0, math.pi / 2)
			task.wait()
		end
		fin:Destroy()
		wake:Destroy()
	end)
end

function AdminFxClient.init()
	Remotes.event(Remotes.Names.Events.AdminFx).OnClientEvent
		:Connect(function(kind: string, x: number, z: number, x2: number, z2: number, seconds: number)
			if kind == "Meteor" then
				meteor(x, z, seconds)
			elseif kind == "Cow" then
				cow(x, z, seconds)
			elseif kind == "Shark" then
				shark(x, z, x2, z2, seconds)
			end
		end)
end

return AdminFxClient

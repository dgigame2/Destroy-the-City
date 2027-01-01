--!strict
-- Reação da construção atingida por um ataque SEU e que ficou de pé: pisca branco e treme um instante. A que cai já
-- quebra em pedaços (WreckPresenter). Só desenho; números em GainNumbersConfig.React.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local C = require(ReplicatedStorage:WaitForChild("Shared").Config.GainNumbersConfig).React
local LodManager = require(script.Parent.LodManager)
local QualityTier = require(script.Parent.QualityTier)

local HitReact = {}

type Reaction = { Id: number, Model: Model, Home: CFrame, Light: Highlight, At: number, Reach: number }

local active: { Reaction } = {}
local again: { [number]: number } = {} -- quando cada uma pode reagir de novo (dano contínuo não vira pisca-pisca)
local spare: { Highlight } = {}
local connection: RBXScriptConnection? = nil

local function finish(r: Reaction)
	-- desmontada ou reaproveitada nesse meio tempo: a posição já não é minha
	if LodManager.model(r.Id) == r.Model then
		r.Model:PivotTo(r.Home)
	end
	r.Light.Enabled, r.Light.Adornee = false, nil
	table.insert(spare, r.Light)
end

local function step()
	local now = os.clock()
	for i = #active, 1, -1 do
		local r = active[i]
		local t = (now - r.At) / C.Seconds
		if t >= 1 or LodManager.model(r.Id) ~= r.Model then
			finish(r)
			table.remove(active, i)
			continue
		end
		r.Light.FillTransparency = C.Flash + (1 - C.Flash) * t
		if r.Reach > 0 then
			local sway = math.sin((now - r.At) * C.Speed) * r.Reach * (1 - t)
			r.Model:PivotTo(r.Home + Vector3.new(sway, 0, sway * 0.6))
		end
	end
	if #active == 0 and connection then
		connection:Disconnect()
		connection = nil
	end
end

function HitReact.play(id: number, height: number)
	local now = os.clock()
	local model = LodManager.model(id)
	local max = if QualityTier.current().Name == "Low" then C.LowMax else C.Max
	if model == nil or #active >= max or now < (again[id] or 0) then
		return
	end
	if next(again) and now > (again[0] or 0) then -- faxina de vez em quando
		for key, untilAt in again do
			if now > untilAt then
				again[key] = nil
			end
		end
		again[0] = now + 10
	end
	again[id] = now + C.Every
	local light = table.remove(spare)
	if light == nil then
		light = Instance.new("Highlight")
		light.FillColor = Color3.new(1, 1, 1)
		light.OutlineTransparency = 1
		light.DepthMode = Enum.HighlightDepthMode.Occluded
		light.Parent = Workspace
	end
	local flash = light :: Highlight
	flash.FillTransparency = C.Flash
	flash.Adornee = model
	flash.Enabled = true
	table.insert(active, {
		Id = id,
		Model = model,
		Home = model:GetPivot(),
		Light = flash,
		At = now,
		Reach = if GuiService.ReducedMotionEnabled then 0 else math.clamp(height * C.Shake, C.ShakeMin, C.ShakeMax),
	})
	connection = connection or RunService.RenderStepped:Connect(step)
end

return HitReact

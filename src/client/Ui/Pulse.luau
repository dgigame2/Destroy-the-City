--!strict
-- Pulsação sem fim (vai e volta, seno) de um UIScale com texto dentro ou de um contorno. Um Tween redesenha as letras em TODO quadro, e
-- isso era a parte mais cara do HUD; aqui o tamanho muda só RATE vezes por segundo e para quando o alvo some da tela.

local RunService = game:GetService("RunService")

local Pulse = {}

local RATE = 20

export type Pulse = { Play: (self: Pulse) -> (), Cancel: (self: Pulse) -> () }
type Entry = { Target: Instance, Property: string, From: number, To: number, Half: number, Start: number }

local running: { [Pulse]: Entry } = {}
local connection: RBXScriptConnection? = nil
local nextStep = 0

local function onScreen(target: Instance): boolean
	local node: Instance? = target.Parent
	while node do
		if node:IsA("GuiObject") and not node.Visible then
			return false
		elseif node:IsA("LayerCollector") then
			return node.Enabled
		end
		node = node.Parent
	end
	return false
end

local function step()
	local now = os.clock()
	if now < nextStep then
		return
	end
	nextStep = now + 1 / RATE
	for _, e in running do
		if onScreen(e.Target) then
			local k = 0.5 - 0.5 * math.cos(math.pi * (now - e.Start) / e.Half)
			local target: any = e.Target
			target[e.Property] = e.From + (e.To - e.From) * k
		end
	end
end

-- Mesma forma de usar de um Tween: Play() e Cancel() (Cancel deixa o valor onde parou). half = segundos da ida.
-- property: o que muda (padrão "Scale").
function Pulse.new(target: Instance, to: number, half: number, property: string?): Pulse
	local name = property or "Scale"
	local pulse = {} :: Pulse
	function pulse.Play(_)
		if running[pulse] then
			return
		end
		running[pulse] =
			{ Target = target, Property = name, From = (target :: any)[name], To = to, Half = half, Start = os.clock() }
		connection = connection or RunService.Heartbeat:Connect(step)
	end
	function pulse.Cancel(_)
		running[pulse] = nil
		if next(running) == nil and connection then
			connection:Disconnect()
			connection = nil
		end
	end
	target.Destroying:Once(function()
		pulse:Cancel()
	end)
	return pulse
end

return Pulse

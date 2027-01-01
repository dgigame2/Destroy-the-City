--!strict
-- Números de ganho: "+N XP" sai de cada construção destruída e voa até o tornado; outros ganhos ("+2 GEARS")
-- aparecem em lugar aleatório de uma área da tela. Só desenho: o servidor decide os valores. Números em GainNumbersConfig.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local cfg = require(Shared.Config.GainNumbersConfig)

local Options = require(script.Parent.Parent.Options)

local GainNumbers = {}

type Flight = {
	Label: TextLabel,
	Start: Vector2,
	At: number,
	Seconds: number,
	Target: () -> Vector2,
	Amount: number,
	Suffix: string,
}
type Spot = { Label: TextLabel, At: number, Seconds: number, From: Vector2, Size: Vector2 }

local gui: ScreenGui? = nil
local flights: { Flight } = {}
local spots: { Spot } = {}
local lastHit: { [number]: { Spot: Spot, Amount: number, At: number } } = {}
local lastArea: { [string]: { Spot: Spot, Amount: number, At: number } } = {}

local function textHeight(small: number, big: number): number
	return if UserInputService.PreferredInput == Enum.PreferredInput.Touch then big else small
end

local function makeLabel(text: string, height: number, width: number?): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Size = UDim2.fromOffset(width or height * 9, height)
	label.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = Color3.fromRGB(cfg.Color[1], cfg.Color[2], cfg.Color[3])
	label.Active = false
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = cfg.Outline
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Parent = label
	local scale = Instance.new("UIScale")
	scale.Parent = label
	label.Parent = gui
	return label
end

local function setLook(label: TextLabel, scale: number, fade: number)
	local s = label:FindFirstChildOfClass("UIScale")
	if s then
		s.Scale = scale
	end
	label.TextTransparency = fade
	local stroke = label:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Transparency = fade
	end
end

-- pop (0..0.18 s: 0.35 -> 1.15 -> 1) e some no fim
local function popScale(t: number, seconds: number): number
	local grow = 0.18 / seconds
	if t < grow then
		return 0.35 + 0.8 * (t / grow)
	elseif t < grow * 1.6 then
		return 1.15 - 0.15 * ((t - grow) / (grow * 0.6))
	end
	return 1
end

local function step()
	local now = os.clock()
	for i = #flights, 1, -1 do
		local f = flights[i]
		local t = (now - f.At) / f.Seconds
		if t >= 1 or f.Label.Parent == nil then
			f.Label:Destroy()
			table.remove(flights, i)
		elseif t >= 0 then
			f.Label.Visible = true
			local ease = t * t * (3 - 2 * t)
			local goal = f.Target()
			f.Label.Position =
				UDim2.fromOffset(f.Start.X + (goal.X - f.Start.X) * ease, f.Start.Y + (goal.Y - f.Start.Y) * ease)
			local shrink = if t > 0.6 then 1 - (t - 0.6) / 0.4 else 1
			setLook(f.Label, popScale(t, f.Seconds) * (0.4 + 0.6 * shrink), if t > 0.75 then (t - 0.75) / 0.25 else 0)
		end
	end
	for i = #spots, 1, -1 do
		local s = spots[i]
		local t = (now - s.At) / s.Seconds
		if t >= 1 or s.Label.Parent == nil then
			s.Label:Destroy()
			table.remove(spots, i)
		else
			s.Label.Position = UDim2.fromOffset(s.From.X, s.From.Y - cfg.Area.Rise * t)
			setLook(s.Label, popScale(t, s.Seconds), if t > 0.6 then (t - 0.6) / 0.4 else 0)
		end
	end
end

-- XP de uma construção: nasce em `world`, voa até o tornado (target: ponto da tela). Devolve se desenhou.
-- kind = "Scrap": o mesmo voo, com a cor e o nome do Scrap.
function GainNumbers.fly(world: Vector3, amount: number, delay: number, target: () -> Vector2, kind: "Scrap"?): boolean
	local suffix = if kind then " SCRAP" else " XP"
	local camera = Workspace.CurrentCamera
	if gui == nil or camera == nil or amount < 0.5 or not Options.get().Numbers then -- abaixo disso sairia "+0 XP"
		return false
	end
	local point, visible = camera:WorldToViewportPoint(world)
	if not visible then
		return false
	end
	local x = cfg.Xp
	if #flights >= x.Max then -- teto: soma no último em vez de criar outro
		local last = flights[#flights]
		if last.Suffix ~= suffix then
			return false
		end
		last.Amount += amount
		last.Label.Text = `+{math.floor(last.Amount + 0.5)}{last.Suffix}`
		return true
	end
	local label = makeLabel(`+{math.floor(amount + 0.5)}{suffix}`, textHeight(x.TextH, x.TextHMobile))
	if kind then
		label.TextColor3 = Color3.fromRGB(table.unpack(cfg.Scrap.Color))
	end
	label.Position = UDim2.fromOffset(point.X, point.Y)
	setLook(label, 0.35, 0)
	if GuiService.ReducedMotionEnabled then
		label.Visible = true
	else
		label.Visible = delay <= 0
	end
	table.insert(flights, {
		Label = label,
		Start = Vector2.new(point.X, point.Y),
		At = os.clock() + delay,
		Seconds = if GuiService.ReducedMotionEnabled then 0.5 else x.Fly,
		Target = if GuiService.ReducedMotionEnabled
			then function()
				return Vector2.new(point.X, point.Y)
			end
			else target,
		Amount = amount,
		Suffix = suffix,
	})
	return true
end

local function damageText(n: number): string
	return if n >= 1000 then string.format("-%.1fK", n / 1000) else `-{math.ceil(n)}`
end

-- Dano de um ataque seu ("-350"): sobe do ponto atingido. Mesmo `key` em sequência curta soma no mesmo número.
-- killed = a construção caiu com esse golpe.
function GainNumbers.hit(key: number, world: Vector3, amount: number, killed: boolean)
	local camera = Workspace.CurrentCamera
	if gui == nil or camera == nil or amount < 1 or not Options.get().Numbers then
		return
	end
	local h = cfg.Hit
	local now = os.clock()
	for other, r in lastHit do
		if r.Spot.Label.Parent == nil then
			lastHit[other] = nil
		end
	end
	local color = Color3.fromRGB(table.unpack(if killed then h.KillColor else h.Color))
	local last = lastHit[key]
	if last and now - last.At < h.Merge then
		last.Amount += amount
		last.At = now
		last.Spot.At = math.max(last.Spot.At, now - h.Seconds * 0.35) -- segue na tela enquanto soma
		last.Spot.Label.Text = damageText(last.Amount)
		last.Spot.Label.TextColor3 = color
		return
	end
	local point, visible = camera:WorldToViewportPoint(world)
	local count = 0
	for _ in lastHit do
		count += 1
	end
	if not visible or count >= h.Max then
		return
	end
	local label =
		makeLabel(damageText(amount), textHeight(h.TextH, h.TextHMobile) * (if killed then h.KillScale else 1))
	label.TextColor3 = color
	local from = Vector2.new(point.X, point.Y - label.AbsoluteSize.Y * 1.2) -- uma linha acima do XP da mesma construção
	label.Position = UDim2.fromOffset(from.X, from.Y)
	setLook(label, 0.35, 0)
	local spot: Spot = { Label = label, At = now, Seconds = h.Seconds, From = from, Size = label.AbsoluteSize }
	table.insert(spots, spot)
	lastHit[key] = { Spot = spot, Amount = amount, At = now }
end

-- Outro ganho ("+2 GEARS"): lugar aleatório da área, longe dos números que já estão na tela. Mesmo `kind` em
-- sequência curta soma no mesmo número.
function GainNumbers.area(kind: string, amount: number, format: (number) -> string)
	local camera = Workspace.CurrentCamera
	local a = cfg.Area
	if gui == nil or camera == nil or amount <= 0 or not Options.get().Numbers then
		return
	end
	local now = os.clock()
	local recent = lastArea[kind]
	if recent and recent.Spot.Label.Parent and now - recent.At < a.Merge then
		recent.Amount += amount
		recent.At = now
		recent.Spot.Label.Text = format(recent.Amount) -- (o texto cresce: a largura do rótulo é folgada)
		recent.Spot.Label.Size = UDim2.fromOffset(recent.Spot.Size.X + 24, recent.Spot.Size.Y)
		return
	end
	local view = camera.ViewportSize
	local text = format(amount)
	local height = textHeight(a.TextH, a.TextHMobile)
	local function measure(h: number): number
		return TextService:GetTextSize(text, h, Enum.Font.GothamBlack, Vector2.new(1e5, h * 2)).X + cfg.Outline * 2
	end
	local width = measure(height)
	local room = view.X - a.Margin * 2
	if width > room then -- nome comprido: encolhe o texto até caber inteiro na tela
		height = math.floor(height * room / width)
		width = math.min(measure(height), room)
	end
	local size = Vector2.new(width, height)
	local pick = Vector2.zero
	for _ = 1, a.Tries do
		-- o centro sorteado na área, depois empurrado para o rótulo caber inteiro (a largura conta, não só o centro)
		local x = view.X * (a.X0 + (a.X1 - a.X0) * math.random())
		local y = view.Y * (a.Y0 + (a.Y1 - a.Y0) * math.random())
		pick = Vector2.new(math.clamp(x, a.Margin + width / 2, view.X - a.Margin - width / 2), y)
		local free = true
		for _, s in spots do
			if
				math.abs(s.From.X - pick.X) < (width + s.Size.X) / 2 + a.GapX
				and math.abs(s.From.Y - pick.Y) < (height + s.Size.Y) / 2 + a.GapY
			then
				free = false
				break
			end
		end
		if free then
			break
		end
	end
	if #spots >= a.Max then
		spots[1].Label:Destroy()
		table.remove(spots, 1)
	end
	local label = makeLabel(text, height, width)
	label.Position = UDim2.fromOffset(pick.X, pick.Y)
	local spot: Spot = { Label = label, At = now, Seconds = a.Seconds, From = pick, Size = size }
	setLook(label, 0.35, 0)
	table.insert(spots, spot)
	lastArea[kind] = { Spot = spot, Amount = amount, At = now }
end

function GainNumbers.init()
	local screen = Instance.new("ScreenGui")
	screen.Name = "GainNumbers"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true -- coordenadas = as do viewport (WorldToViewportPoint)
	screen.DisplayOrder = 6
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = screen
	RunService.RenderStepped:Connect(function()
		if #flights > 0 or #spots > 0 then
			step()
		end
	end)
end

return GainNumbers

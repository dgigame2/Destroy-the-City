--!strict
-- "Juice" do tornado do jogador local (só som e tremida; números e sons em Config/FeedbackConfig):
--   * quebrar perto de você: pop com o tom subindo na sequência; construção grande = estrondo grave
--   * XP: um número por construção (GainNumbers), EVOLVE, REBIRTH, levar dano de outro tornado
--   * vento em loop que fica mais alto e mais grave com o nível

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FeedbackConfig = require(Shared.Config.FeedbackConfig)
local Shake = require(Shared.Logic.Shake)
local Tornado = require(Shared.Logic.Tornado)
local TornadoConfig = require(Shared.Config.TornadoConfig)

local Feedback = require(script.Parent.Parent.Feedback)
local CityClient = require(script.Parent.CityClient)
local GainNumbers = require(script.Parent.GainNumbers)
local GainNumbersConfig = require(Shared.Config.GainNumbersConfig)

local TornadoJuice = {}

local cfg = TornadoConfig :: Tornado.Config
local J = FeedbackConfig.Tornado
local localPlayer = Players.LocalPlayer
local showXp: (number, boolean?) -> ()

local function level(): number
	return (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
end

local function root(): BasePart?
	local character = localPlayer.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- tornado maior treme mais (raiz: no nível 30 fica ~3x, não 8x)
local function strength(): number
	return math.sqrt(Tornado.radius(cfg, level()) / Tornado.radius(cfg, 1))
end

local function above(part: BasePart): Vector3
	local lv = level()
	local form = cfg.Forms[Tornado.form(cfg, lv)]
	return part.Position + Vector3.new(0, Tornado.radius(cfg, lv) * form.Height * 0.6, 0)
end

-- destruições suas recentes (posição no mundo): o XP que chega é repartido entre elas, um número por construção
local recent: { { Position: Vector3, At: number } } = {}
local streak, streakAt = 0, -math.huge
local firstDone = false

local function onDestroyed(id: number, position: Vector3)
	local me = root()
	if me == nil then
		return
	end
	local reach = Tornado.radius(cfg, level()) * J.HearReach + J.HearMargin
	local flat = Vector3.new(position.X - me.Position.X, 0, position.Z - me.Position.Z)
	if flat.Magnitude > reach then
		return
	end
	local now = os.clock()
	streak = Shake.streak(streak, streakAt, now, J.StreakWindow)
	streakAt = now
	local _, height = CityClient.site(id)
	table.insert(recent, { Position = position + Vector3.new(0, height * 0.5, 0), At = now })
	if #recent > GainNumbersConfig.Xp.Pending then
		table.remove(recent, 1)
	end
	-- primeira destruição SUA na sessão (o servidor marca): sempre estrondo, com tremida maior
	local first = not firstDone and localPlayer:GetAttribute("SessionDestroyed") == true
	firstDone = firstDone or first
	local kind = if first or height >= J.BigHeight then "Crash" else "Smash"
	Feedback.play(kind, {
		World = position,
		NoNumber = true,
		Pitch = Shake.streakPitch(streak, J.StreakStep, J.StreakCap),
		Strength = strength() * (if first then J.FirstStrength else 1),
	})
end

-- Ponto da tela do tornado (de onde o olhar espera o XP chegar)
local function tornadoPoint(): Vector2
	local camera = Workspace.CurrentCamera
	local me = root()
	if camera and me then
		local point, visible = camera:WorldToViewportPoint(above(me))
		if visible then
			return Vector2.new(point.X, point.Y)
		end
	end
	return if camera then camera.ViewportSize * 0.5 else Vector2.zero
end

-- XP novo na barra: um número por construção destruída agora há pouco, cada um com sua parte, voando até o tornado.
-- O cliente não sabe o XP de cada construção (o servidor decide), então o ganho é repartido em partes iguais.
-- Sem construção recente (missão, bônus): espera um instante a destruição chegar; se não vier, nenhum número.
showXp = function(gain: number, retried: boolean?)
	local x = GainNumbersConfig.Xp
	local now = os.clock()
	local picked: { Vector3 } = {}
	for i = #recent, 1, -1 do
		local r = recent[i]
		if now - r.At <= x.Window and #picked < x.Max then
			table.insert(picked, r.Position)
			table.remove(recent, i)
		end
	end
	if #picked == 0 then
		if not retried then
			task.delay(x.Wait, function()
				showXp(gain, true)
			end)
		end
		return
	end
	while #picked > math.max(1, math.floor(gain)) do -- ganho pequeno: menos números, nenhum "+0"
		table.remove(picked)
	end
	local share = gain / #picked
	for i, position in picked do
		GainNumbers.fly(position, share, (i - 1) * x.Stagger, tornadoPoint) -- fora da tela = sem número
	end
end

function TornadoJuice.init()
	GainNumbers.init()
	CityClient.onDestroyed(onDestroyed)
	-- o vento em loop agora é do AmbientClient

	local lastXp = (localPlayer:GetAttribute("TornadoXp") :: number?) or 0
	localPlayer:GetAttributeChangedSignal("TornadoXp"):Connect(function()
		local xp = (localPlayer:GetAttribute("TornadoXp") :: number?) or 0
		local gain = xp - lastXp
		lastXp = xp
		if gain > 0 then -- caiu = evoluiu ou morreu: sem número
			Feedback.play("Xp", { NoNumber = true })
			showXp(gain)
		end
	end)

	-- Gears que entram: "+N GEARS" no mesmo estilo, em lugar aleatório da área (sem queda = gasto, sem número)
	local lastGears = localPlayer:GetAttribute("Gears") :: number?
	localPlayer:GetAttributeChangedSignal("Gears"):Connect(function()
		local now = localPlayer:GetAttribute("Gears") :: number?
		if lastGears ~= nil and now ~= nil and now > lastGears then
			GainNumbers.area("Gears", now - lastGears, function(total)
				return `+{math.floor(total + 0.5)} GEARS`
			end)
		end
		lastGears = now
	end)

	local lastLevel = level()
	localPlayer:GetAttributeChangedSignal("TornadoLevel"):Connect(function()
		local now = level()
		local me = root()
		if now > lastLevel and me then
			Feedback.play("Evolve", { World = above(me), Amount = now, Strength = strength() })
		end
		lastLevel = now
	end)

	local lastRebirths = (localPlayer:GetAttribute("Rebirths") :: number?) or 0
	localPlayer:GetAttributeChangedSignal("Rebirths"):Connect(function()
		local now = (localPlayer:GetAttribute("Rebirths") :: number?) or 0
		local me = root()
		if now > lastRebirths and me then
			Feedback.play("Rebirth", { World = above(me), Amount = now, Strength = 1.5 })
		end
		lastRebirths = now
	end)

	-- dano = Hp caiu com o MaxHp igual (mudar de nível mexe nos dois e não é dano)
	local lastHp = (localPlayer:GetAttribute("Hp") :: number?) or 0
	local lastMax = (localPlayer:GetAttribute("MaxHp") :: number?) or 0
	localPlayer:GetAttributeChangedSignal("Hp"):Connect(function()
		local hp = (localPlayer:GetAttribute("Hp") :: number?) or 0
		local max = (localPlayer:GetAttribute("MaxHp") :: number?) or 0
		local me = root()
		if hp < lastHp and max == lastMax and me then
			Feedback.play("Hurt", { World = above(me), Amount = lastHp - hp })
		end
		lastHp, lastMax = hp, max
	end)
end

return TornadoJuice

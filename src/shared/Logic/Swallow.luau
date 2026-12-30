--!strict
-- Objeto engolido pelo tornado (puro, testável no Lune). Usado em client/City/WreckPresenter.
-- Em t 0..1 o objeto gira em espiral em volta do eixo do tornado, a distância cai até 0, sobe e encolhe.
-- Acelera (t²) para parecer puxado: começa devagar perto da casa e some rápido dentro do funil.

local Swallow = {}

export type Config = {
	Turns: number,
	SpinTurns: number,
	Rise: number?, -- sobe isto x raio (0 se faltar; quem usa Swallow.inside não precisa)
	EndScale: number,
	Direction: number,
	Ease: number?, -- expoente da aceleração (2 se faltar)
}

-- r0 = distância inicial ao eixo; a0 = ângulo inicial (rad, no plano XZ); radius = raio do tornado.
-- Devolve: distância ao eixo, ângulo, altura acima do começo, escala (1 -> EndScale), giro próprio (rad).
function Swallow.at(
	t: number,
	r0: number,
	a0: number,
	radius: number,
	cfg: Config
): (number, number, number, number, number)
	t = math.clamp(t, 0, 1)
	local pull = t ^ (cfg.Ease or 2)
	local dist = r0 * (1 - pull)
	local angle = a0 + cfg.Direction * cfg.Turns * 2 * math.pi * pull
	local height = (cfg.Rise or 0) * radius * pull
	local scale = 1 + (cfg.EndScale - 1) * t
	local spin = cfg.Direction * cfg.SpinTurns * 2 * math.pi * pull
	return dist, angle, height, scale, spin
end

-- Altura da peça em t 0..1: de `from` até `to` (o meio do funil). Corrige a altura antes de chegar ao eixo, então o telhado
-- de um prédio alto entra no tornado em vez de passar por cima dele.
function Swallow.inside(t: number, from: number, to: number, ease: number?): number
	local k = math.clamp(t, 0, 1)
	if from < to then
		k ^= ease or 2 -- só quem está alto se apressa: a base não salta do chão longe do funil
	end
	return from + (to - from) * (1 - (1 - k) ^ 3)
end

-- Duração: objetos altos engolem mais rápido (custam mais por frame).
function Swallow.seconds(height: number, cfg: { Seconds: number, BigSeconds: number, BigHeight: number }): number
	return if height >= cfg.BigHeight then cfg.BigSeconds else cfg.Seconds
end

-- Tremor antes de rachar (age em segundos): deslocamento X e Z em studs e inclinação em graus, crescendo até o fim.
function Swallow.shake(
	age: number,
	height: number,
	cfg: { Seconds: number, PerHeight: number, Max: number, Tilt: number, Rate: number }
): (number, number, number)
	local grow = math.clamp(age / cfg.Seconds, 0, 1)
	local reach = math.min(height * cfg.PerHeight, cfg.Max) * grow
	local wave = age * cfg.Rate * 2 * math.pi
	return math.sin(wave) * reach, math.sin(wave * 1.3) * reach, math.sin(wave) * cfg.Tilt * grow
end

-- Levantando do chão (age em segundos desde o fim do tremor): altura, fração do caminho até o tornado e tombo em graus.
function Swallow.lift(
	age: number,
	height: number,
	cfg: { Seconds: number, PerHeight: number, Max: number, Reach: number, Lean: number }
): (number, number, number)
	local k = math.clamp(age / cfg.Seconds, 0, 1) ^ 2
	return math.min(height * cfg.PerHeight, cfg.Max) * k, cfg.Reach * k, cfg.Lean * k
end

-- Destroçado: quando cada peça larga a construção. relY = 0 na base, 1 no topo (o telhado vai primeiro).
function Swallow.delay(relY: number, noise: number, cfg: { Order: number, Spread: number }): number
	return (1 - math.clamp(relY, 0, 1)) * cfg.Order + math.clamp(noise, 0, 1) * cfg.Spread
end

-- Progresso próprio da peça (0 enquanto ainda está na construção; todas chegam a 1 juntas, no fim).
function Swallow.progress(t: number, delay: number): number
	return math.clamp((t - delay) / (1 - delay), 0, 1)
end

-- Tamanho da peça em degraus: inteira até ShrinkFrom do caminho, depois encolhe até EndScale. fit (0..1) = escala em que
-- ela cabe no funil: chega nela em um quarto do caminho (o prédio pode já estar embaixo do tornado).
function Swallow.shardScale(
	u: number,
	cfg: { EndScale: number, ShrinkFrom: number, SizeSteps: number },
	fit: number?
): number
	local shrink = math.ceil(math.max(u - cfg.ShrinkFrom, 0) / (1 - cfg.ShrinkFrom) * cfg.SizeSteps) / cfg.SizeSteps
	local squeeze = math.min(math.ceil(u * 4 * cfg.SizeSteps) / cfg.SizeSteps, 1)
	return (1 + (cfg.EndScale - 1) * shrink) * (1 + ((fit or 1) - 1) * squeeze)
end

return Swallow

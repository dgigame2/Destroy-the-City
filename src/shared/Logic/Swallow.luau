--!strict
-- Objeto engolido pelo tornado (puro, testável no Lune). Usado em client/City/WreckPresenter.
-- Em t 0..1 o objeto gira em espiral em volta do eixo do tornado, a distância cai até 0, sobe e encolhe.
-- Acelera (t²) para parecer puxado: começa devagar perto da casa e some rápido dentro do funil.

local Swallow = {}

export type Config = {
	Turns: number,
	SpinTurns: number,
	Rise: number,
	EndScale: number,
	Direction: number,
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
	local pull = t * t
	local dist = r0 * (1 - pull)
	local angle = a0 + cfg.Direction * cfg.Turns * 2 * math.pi * pull
	local height = cfg.Rise * radius * pull
	local scale = 1 + (cfg.EndScale - 1) * t
	local spin = cfg.Direction * cfg.SpinTurns * 2 * math.pi * pull
	return dist, angle, height, scale, spin
end

-- Duração: objetos altos engolem mais rápido (custam mais por frame).
function Swallow.seconds(height: number, cfg: { Seconds: number, BigSeconds: number, BigHeight: number }): number
	return if height >= cfg.BigHeight then cfg.BigSeconds else cfg.Seconds
end

return Swallow

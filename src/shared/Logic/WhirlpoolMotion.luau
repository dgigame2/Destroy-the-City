--!strict
-- Trajetórias da apresentação do Maelstrom, sem zonas ou dano.
local Motion = {}

export type Ring = {
	InnerRadius: number,
	Radius: number,
	Turn: number,
	Taper: number,
}

local function smooth(t: number): number
	local k = math.clamp(t, 0, 1)
	return k * k * (3 - 2 * k)
end

-- Peso de escala, transparência e relevo sobre o piso.
function Motion.envelope(progress: number, fadeIn: number, fadeOut: number): number
	return math.min(smooth(progress / fadeIn), smooth((1 - progress) / fadeOut))
end

-- Distância normalizada, ângulo, espessura, visibilidade e ângulo tangente.
function Motion.current(
	phase: number,
	spin: number,
	arm: number,
	direction: number,
	cfg: Ring
): (number, number, number, number, number)
	phase = math.clamp(phase, 0, 1)
	local radius = cfg.Radius + (cfg.InnerRadius - cfg.Radius) * phase
	local angle = spin + arm * math.pi + direction * cfg.Turn * phase
	local width = 1 - cfg.Taper * phase
	local opacity = math.min(smooth(phase / 0.12), smooth((1 - phase) / 0.27))
	local tangent = angle + math.atan2(radius * cfg.Turn * direction, cfg.InnerRadius - cfg.Radius)
	return radius, angle, width, opacity, tangent
end

export type Suck = { Rise: number, Sink: number, SinkAt: number, MaxDip: number, Bank: number }

-- Curva vertical do modelo que o servidor já marcou como destruído.
function Motion.sinking(t: number, radius: number, height: number, cfg: Suck): (number, number, number)
	t = math.clamp(t, 0, 1)
	local lift = math.sin(t * math.pi) * cfg.Rise * radius
	local sink = smooth((t - cfg.SinkAt) / (1 - cfg.SinkAt))
	local y = lift - (height * cfg.Sink + radius * cfg.Rise) * sink
	local dip = math.rad(cfg.MaxDip) * sink
	local bank = math.rad(cfg.Bank) * math.sin(t * math.pi)
	return y, dip, bank
end

return Motion

--!strict
-- Pose de cada fita/onda do PULL no tempo t (pura; números em PvpConfig.PullFx, mesma conta de
-- assets/blender/PullFx/pull_core.py). As fitas são arcos de espiral logarítmica com o pivô no eixo do tornado:
-- girar e encolher juntos faz a fita rígida deslizar ao longo da própria espiral.

local PullPose = {}

export type Curve = { { number } }
type Ribbon = {
	Mesh: string,
	Angle: number,
	R0: number,
	R1: number,
	H0: number,
	H1: number,
	Tilt: number,
	Extra: number,
	Delay: number,
}
type WaveSize = { R: number, Push: number, Band: number }
export type Config = {
	SecondWaveScale: number,
	Pitch: { [string]: number },
	Suction: { Power: number, Alpha: Curve },
	Tap: { Fat: number, Min: number, Ribbons: { Ribbon } },
	Charge: {
		MinRings: number,
		Rings: { { R: number, H: number, Tilt: number, Phase: number, Speed: number } },
		Spin: Curve,
		Tighten: Curve,
		Alpha: Curve,
		Flash: Curve,
		Threads: {
			Mesh: string,
			Count: number,
			Min: number,
			Loop: number,
			From: number,
			To: number,
			H: number,
			Tilt: number,
			Alpha: Curve,
		},
		Field: {
			Alpha: Curve,
			Rings: { { R: number, H: number, Phase: number, Speed: number } },
			Thick: number,
			Mesh: string,
			Count: number,
			Min: number,
			Loop: number,
			To: number,
			H0: number,
			H1: number,
		},
	},
	Release: {
		Fat: number,
		Min: number,
		Ribbons: { Ribbon },
		Spirals: {
			Min: number,
			Phases: { number },
			Spin: number,
			R0: number,
			R1: number,
			H0: number,
			H1: number,
			Tall: number,
			Alpha: Curve,
		},
	},
	Shock: {
		Seconds: number,
		Waves: { { Tap: WaveSize, Charged: WaveSize, H: number, Tilt: number, Delay: number, MinCharge: number } },
		Scale: Curve,
		Band: Curve,
		Alpha: Curve,
		ThreadLead: Curve,
		ThreadSpin: number,
		Flash: Curve,
	},
}
-- Recebe uma peça a desenhar: pivô (studs à frente e acima do pé), giro em volta do pivô (rad, sentido do tornado),
-- inclinação (graus), giro interno (rad), escala por eixo do Roblox, alpha e clarão (0 a 1).
export type Emit = (
	mesh: string,
	forward: number,
	height: number,
	theta: number,
	tilt: number,
	inner: number,
	sx: number,
	sy: number,
	sz: number,
	alpha: number,
	flash: number
) -> ()

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Lista {tempo, valor} com smoothstep entre vizinhos; fora das pontas segura o valor.
function PullPose.curve(keys: Curve, t: number): number
	if t <= keys[1][1] then
		return keys[1][2]
	end
	for i = 2, #keys do
		local a, b = keys[i - 1], keys[i]
		if t < b[1] then
			local k = (t - a[1]) / (b[1] - a[1])
			return lerp(a[2], b[2], k * k * (3 - 2 * k))
		end
	end
	return keys[#keys][2]
end
local curve = PullPose.curve

-- Quantas peças da lista (corta do fim) para a qualidade `scale` (0 a 1).
function PullPose.count(full: number, min: number, scale: number): number
	return math.clamp(math.floor(full * scale + 0.001), math.min(min, full), full)
end

local function suck(
	cfg: Config,
	rb: Ribbon,
	t: number,
	pull: number,
	radius: number,
	tall: number,
	fat: number,
	far: number,
	emit: Emit
)
	local keys = cfg.Suction.Alpha
	if t < rb.Delay or t >= keys[#keys][1] then
		return
	end
	local e = math.min((t - rb.Delay) / (pull - rb.Delay), 1) ^ cfg.Suction.Power
	local r0 = rb.R0 * far
	local r = lerp(r0, rb.R1, e)
	local theta = math.rad(rb.Angle + rb.Extra * e) + math.log(r0 / r) / cfg.Pitch[rb.Mesh]
	local s = r * radius
	local alpha = curve(keys, t - rb.Delay * (1 - e))
	emit(rb.Mesh, 0, lerp(rb.H0, rb.H1, e) * tall * radius, theta, rb.Tilt, 0, s, s * fat, s, alpha, 0)
end

local function shock(
	cfg: Config,
	t: number,
	pull: number,
	radius: number,
	tall: number,
	reach: number,
	charge: number,
	scale: number,
	emit: Emit
)
	local c = cfg.Shock
	for i, w in c.Waves do
		local b = (t - pull - w.Delay) * c.Seconds / (c.Seconds - w.Delay)
		if b < 0 or b >= c.Seconds or charge < w.MinCharge or (i > 1 and scale < cfg.SecondWaveScale) then
			continue
		end
		local r = lerp(w.Tap.R, w.Charged.R, charge)
		local push = lerp(w.Tap.Push, w.Charged.Push, charge)
		-- formas grandes: a crista (r + push) nunca passa do alcance do golpe
		local k = math.min(1, 0.98 * reach / ((r + push) * radius)) * radius
		local grow = curve(c.Scale, b)
		local s = r * k * grow
		local sy = lerp(w.Tap.Band, w.Charged.Band, charge) * k * curve(c.Band, b)
		local alpha, flash = curve(c.Alpha, b), curve(c.Flash, b)
		local forward, height = push * k * grow, w.H * tall * radius
		local lead = curve(c.ThreadLead, b) * s
		local inner = math.rad(c.ThreadSpin) * b / c.Seconds
		emit("ShockWave", forward, height, 0, w.Tilt, 0, s, sy, s, alpha, flash)
		emit("ShockWave_Threads", forward, height, 0, w.Tilt, inner, lead, sy, lead, alpha, flash)
	end
end

-- O golpe, t segundos depois de soltar: sucção durante `pull` e onda de choque em seguida.
-- `tall` = Forms.Height; `scale` = qualidade (1 = tudo). Acaba em pull + Shock.Seconds.
function PullPose.strike(
	cfg: Config,
	t: number,
	pull: number,
	radius: number,
	tall: number,
	reach: number,
	charge: number,
	scale: number,
	emit: Emit
)
	if charge > 0 then
		local c, sp = cfg.Release, cfg.Release.Spirals
		local full = math.floor(lerp(c.Min, #c.Ribbons, charge) + 0.5)
		for i = 1, PullPose.count(full, c.Min, scale) do
			suck(cfg, c.Ribbons[i], t, pull, radius, tall, c.Fat, lerp(0.8, 1, charge), emit)
		end
		local alpha = curve(sp.Alpha, t) * math.min(charge * 1.5, 1)
		if alpha > 0 then
			local e = math.min(t / pull, 1) ^ 1.4
			local s = lerp(sp.R0, sp.R1, e) * radius
			local height = lerp(sp.H0, sp.H1, e) * radius
			full = math.floor(lerp(sp.Min, #sp.Phases, charge) + 0.5)
			for i = 1, PullPose.count(full, sp.Min, scale) do
				local theta = math.rad(sp.Phases[i] + sp.Spin * e)
				emit("ReleaseSpiral", 0, height, theta, 0, 0, s, sp.Tall * radius, s, alpha, 0)
			end
		end
	else
		for i = 1, PullPose.count(#cfg.Tap.Ribbons, cfg.Tap.Min, scale) do
			suck(cfg, cfg.Tap.Ribbons[i], t, pull, radius, tall, cfg.Tap.Fat, 1, emit)
		end
	end
	shock(cfg, t, pull, radius, tall, reach, charge, scale, emit)
end

-- Vento do círculo inteiro (até `reach` studs): anéis perto da borda girando e fitas que correm dela até o tornado.
local function field(
	cfg: Config,
	held: number,
	turned: number,
	fade: number,
	radius: number,
	reach: number,
	scale: number,
	emit: Emit
)
	local f = cfg.Charge.Field
	local alpha = curve(f.Alpha, held) * (1 - fade)
	if alpha <= 0 then
		return
	end
	local thick = f.Thick * radius
	for _, ring in f.Rings do
		local s = ring.R * reach
		emit(
			"ChargeSpiral",
			0,
			ring.H * radius,
			math.rad(ring.Phase) + turned * ring.Speed,
			0,
			0,
			s,
			thick,
			s,
			alpha,
			0
		)
	end
	local count = PullPose.count(f.Count, f.Min, scale)
	for i = 0, count - 1 do
		local x = held / f.Loop + i / count
		local p = x % 1
		local far = 0.95 * reach / radius
		local r = lerp(far, f.To, p ^ 1.3)
		local theta = math.rad(i * 137.5 + math.floor(x) * 47) + math.log(far / r) / cfg.Pitch[f.Mesh]
		local s = r * radius
		local height = lerp(f.H0, f.H1, p * p) * radius
		emit(f.Mesh, 0, height, theta, 0, 0, s, math.min(s, thick), s, alpha * math.sin(math.pi * p), 0)
	end
end

-- Segurando há `held` segundos (círculo até `reach`). `turned` = giro acumulado (some curve(Charge.Spin, held) * dt a cada quadro);
-- `fade` 0 a 1 = soltou, os anéis fecham e somem.
function PullPose.charging(
	cfg: Config,
	held: number,
	turned: number,
	fade: number,
	radius: number,
	reach: number,
	scale: number,
	emit: Emit
)
	field(cfg, held, turned, fade, radius, reach, scale, emit)
	local c, th = cfg.Charge, cfg.Charge.Threads
	local flash = curve(c.Flash, held)
	local alpha = curve(c.Alpha, held) * (1 - fade)
	if alpha > 0 then
		local tight = curve(c.Tighten, held) * (1 - 0.25 * fade) * radius
		for i = 1, PullPose.count(#c.Rings, c.MinRings, scale) do
			local ring = c.Rings[i]
			local s = ring.R * tight
			local theta = math.rad(ring.Phase) + turned * ring.Speed
			emit("ChargeSpiral", 0, ring.H * radius, theta, ring.Tilt, 0, s, s, s, alpha, flash)
		end
	end
	local threadAlpha = curve(th.Alpha, held) * (1 - fade)
	if threadAlpha <= 0 then
		return
	end
	local count = PullPose.count(th.Count, th.Min, scale)
	for i = 0, count - 1 do
		local x = held / th.Loop + i / count
		local p = x % 1
		local r = lerp(th.From, th.To, p ^ 1.4)
		local theta = math.rad(i * 360 / count + math.floor(x) * 47) + math.log(th.From / r) / cfg.Pitch[th.Mesh]
		local s = r * radius
		emit(th.Mesh, 0, th.H * radius, theta, th.Tilt, 0, s, s, s, threadAlpha * math.sin(math.pi * p), flash)
	end
end

return PullPose

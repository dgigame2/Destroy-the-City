--!strict
-- Linha do tempo da abertura de caixa em 3D: a pose inteira em função do tempo (pura; pular = pedir o fim).
local CrateOpening = {}

export type Prize = { Shown: boolean, Rise: number, Size: number, Spin: number }
export type Pose = {
	Scale: number,
	Squash: number, -- altura; a largura compensa em CrateOpening.width
	Lift: number,
	Yaw: number,
	Roll: number,
	Lid: number,
	Flag: number, -- 0 = bandeirinha em pé, 90 = deitada
	Light: number, -- 0..1, luz saindo de dentro
	Suck: number, -- 0..1, força da sucção antes de abrir
	Dark: number, -- 0..1, fundo escuro
	Zoom: number, -- 0 = câmera na caixa fechada, 1 = caixa aberta com o objeto em cima
	Prizes: { Prize },
	Label: number,
}

local function clamp01(a: number): number
	return math.clamp(a, 0, 1)
end

local function smooth(a: number): number
	a = clamp01(a)
	return a * a * (3 - 2 * a)
end

local function outBack(a: number, k: number): number
	a = clamp01(a) - 1
	return 1 + (k + 1) * a * a * a + k * a * a
end

local function yaw(cfg: any, t: number): number
	local turns = cfg.Turns
	for i = 2, #turns do
		local a, b = turns[i - 1], turns[i]
		if t < b[1] then
			return a[2] + (b[2] - a[2]) * smooth((t - a[1]) / (b[1] - a[1]))
		end
	end
	return turns[#turns][2]
end

local ROW = 3 -- até aqui os objetos ficam numa fileira só

-- Números da caixa: os gerais com os de Special[id] por cima; com muitos objetos, também os de Many.
function CrateOpening.config(base: any, id: string, count: number?): any
	local merged = table.clone(base)
	for key, value in base.Special[id] or {} do
		merged[key] = value
	end
	if (count or 1) > ROW then
		local many = base.Many
		merged.Stagger = many.Stagger
		merged.Labels += many.Late
		merged.End += many.Late
		merged.Camera = table.clone(base.Camera)
		merged.Camera.Opened = many.Opened
	end
	return merged
end

export type Slot = { X: number, Y: number, Size: number, Column: number }

-- Onde cada objeto para, em studs. `wide` = largura visível. Muitos: fileira em cima e o resto nas colunas de fora,
-- para a caixa ficar livre no meio.
function CrateOpening.slots(cfg: any, count: number, wide: number): { Slot }
	local slots = {}
	if count <= ROW then
		local P = cfg.Prize
		for i = 1, count do
			slots[i] =
				{ X = (i - (count + 1) / 2) * P.Apart, Y = P.To, Size = P.Size[count] or P.Size[3], Column = P.Apart }
		end
		return slots
	end
	local many = cfg.Many
	local top = math.ceil(count * many.TopShare)
	local column = math.min(many.Pitch, wide / top)
	local size = math.min(many.Size, column * many.Fill)
	local left = math.ceil((count - top) / 2)
	for i = 1, count do
		local at = i
		if i > top then
			local k = i - top
			at = if k <= left then k else top - (count - top) + k
		end
		slots[i] = {
			X = (at - (top + 1) / 2) * column,
			Y = if i <= top then many.Top else many.Side,
			Size = size,
			Column = column,
		}
	end
	return slots
end

function CrateOpening.width(squash: number): number
	return 1 / math.sqrt(squash)
end

function CrateOpening.pose(cfg: any, t: number, count: number): Pose
	t = math.max(t, 0)
	local turn = yaw(cfg, t)
	local speed = turn - yaw(cfg, math.max(t - 0.05, 0))
	local squash, roll, lid, light = 1, -speed * 0.16, 0, 0
	if t < cfg.Land then
		squash = 1 + 0.12 * smooth(t / cfg.Land)
	else
		local e = t - cfg.Land
		squash = 1 - 0.2 * math.exp(-8 * e) * math.cos(22 * e)
	end
	for _, bite in cfg.Bites do -- abre devagar, fecha de uma vez e amassa
		local a = (t - bite[1]) / cfg.BiteTime
		if a > 0 and a < 1 then
			lid = bite[2] * (if a < 0.7 then smooth(a / 0.7) else 1 - ((a - 0.7) / 0.3) ^ 2)
			light = 0.5 * lid / bite[2]
		elseif a >= 1 then
			local e = t - bite[1] - cfg.BiteTime
			squash -= 0.13 * math.exp(-9 * e) * math.cos(24 * e)
		end
	end
	local suck = 0
	if cfg.Suck and t >= cfg.Rattle and t < cfg.Open then
		suck = smooth((t - cfg.Rattle) / (cfg.Open - cfg.Rattle))
	end
	if t >= cfg.Rattle and t < cfg.Open then
		local a = (t - cfg.Rattle) / (cfg.Open - cfg.Rattle)
		local chatter = math.max(0, math.sin((t - cfg.Rattle) * 42)) * a
		roll += math.sin((t - cfg.Rattle) * 58) * 4 * a
		lid = 8 * chatter
		light = 0.25 * a + 0.35 * chatter
		squash -= 0.16 * smooth((a - 0.6) / 0.4)
	elseif t >= cfg.Open then
		local e = t - cfg.Open
		squash = 1 + (0.17 * math.sin(18 * e) - 0.16 * math.cos(18 * e)) * math.exp(-5.5 * e)
		lid = cfg.LidAngle * (1 - math.exp(-8 * e) * math.cos(14 * e))
		light = 0.6 + 0.4 * math.exp(-1.6 * e)
	end
	local prizes = {}
	for i = 1, count do
		local e = t - cfg.Open - cfg.PrizeDelay - (i - 1) * cfg.Stagger
		local a = clamp01(e / cfg.Rise)
		prizes[i] = {
			Shown = e > 0,
			Rise = if e > 0 then outBack(a, 1.6) else 0,
			Size = 0.15 + 0.85 * smooth(a * 1.5),
			Spin = if e > 0 then cfg.SpinIdle * e + cfg.SpinFast * (1 - math.exp(-3.2 * e)) else 0,
		}
	end
	return {
		Scale = math.max(outBack(t / cfg.Pop, 1.7) * (1 - 0.24 * suck), 0.02),
		Squash = squash,
		Lift = cfg.DropFrom * (1 - clamp01(t / cfg.Land) ^ 2),
		Yaw = turn,
		Roll = roll,
		Lid = lid,
		Flag = 90 * (1 - outBack((t - cfg.Land) / 0.3, 2.4)) + speed * 0.7,
		Light = light,
		Suck = suck,
		Dark = cfg.Dark * (if t < cfg.Open then smooth(t / 0.4) else 0.35 + 0.65 * math.exp(-5 * (t - cfg.Open))),
		Zoom = smooth((t - cfg.Open + 0.1) / 0.55),
		Prizes = prizes,
		Label = outBack((t - cfg.Labels) / 0.28, 2),
	}
end

return CrateOpening

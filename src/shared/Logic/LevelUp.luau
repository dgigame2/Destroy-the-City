--!strict
-- Tela "NEW LEVEL!" (pura): status que subiram (antes → depois) e onde ela cabe no centro da tela
-- sem cobrir o HUD nem os controles de toque.

local Tornado = if script then require(script.Parent.Tornado) else require("./Tornado")
local UiLayout = if script then require(script.Parent.UiLayout) else require("./UiLayout")

local LevelUp = {}

export type Row = { Name: string, Text: string }

-- 7.6 / 30 / 1.2K / 3.4M (sem ".0" sobrando).
function LevelUp.format(n: number): string
	if n >= 1e21 then
		return string.format("%.1e", n)
	end
	for _, unit in { { 1e18, "Qi" }, { 1e15, "Qa" }, { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" } } do
		if n >= unit[1] then
			return (string.gsub(string.format("%.1f", n / unit[1]), "%.0$", "")) .. unit[2]
		end
	end
	if n >= 1e3 then
		return (string.gsub(string.format("%.1fK", n / 1e3), "%.0K$", "K"))
	elseif n >= 100 then
		return tostring(math.floor(n + 0.5))
	end
	return (string.gsub(string.format("%.1f", n), "%.0$", ""))
end

-- Só o que sobe e importa na luta: DAMAGE (dano/s) e HP, "antes → depois". hp(level) vem de Pvp.maxHp.
-- O que não mudou na tela fica de fora.
function LevelUp.rows(cfg: Tornado.Config, hp: (number) -> number, from: number, to: number, rebirths: number): { Row }
	local stats = {
		{ "DAMAGE", Tornado.dps(cfg, from, rebirths), Tornado.dps(cfg, to, rebirths) },
		{ "HP", hp(from), hp(to) },
	}
	local rows = {}
	for _, stat in stats do
		local before, after = LevelUp.format(stat[2] :: number), LevelUp.format(stat[3] :: number)
		if before ~= after then
			table.insert(rows, { Name = stat[1] :: string, Text = `{before} → {after}` })
		end
	end
	return rows
end

-- Maior escala (de maxScale até minScale) em que o bloco w x h, centralizado na horizontal, cabe em `bounds` sem
-- encostar (gap) em nenhum retângulo de `blocked`. Na vertical começa no meio e se afasta aos poucos (para cima e
-- para baixo). Retorna canto de cima à esquerda e escala; se nada couber, o centro de `bounds` em minScale.
function LevelUp.place(
	bounds: UiLayout.Rect,
	blocked: { UiLayout.Rect },
	w: number,
	h: number,
	maxScale: number,
	minScale: number,
	gap: number
): (number, number, number)
	local k = maxScale
	while k >= minScale do
		local cw, ch = w * k, h * k
		local x = (bounds.X0 + bounds.X1 - cw) / 2
		local middle = (bounds.Y0 + bounds.Y1 - ch) / 2
		local top, bottom = bounds.Y0 + gap, bounds.Y1 - gap - ch
		if x >= bounds.X0 + gap and top <= bottom then
			local step = 0
			while middle - step >= top or middle + step <= bottom do
				for _, y in { middle - step, middle + step } do
					if y >= top and y <= bottom then
						local card = UiLayout.rect(x, y, cw, ch)
						local free = true
						for _, rect in blocked do
							if UiLayout.intersects(card, rect, gap) then
								free = false
								break
							end
						end
						if free then
							return x, y, k
						end
					end
				end
				step += 4
			end
		end
		k -= 0.02
	end
	return (bounds.X0 + bounds.X1 - w * minScale) / 2, (bounds.Y0 + bounds.Y1 - h * minScale) / 2, minScale
end

-- Maior forma já alcançada (índice em cfg.Forms), SALVA e só sobe. Save antigo (sem o campo) = forma atual do nível:
-- nada vira "novo" para quem já jogou. Valor lixo = forma atual; nunca abaixo da forma atual nem acima da última.
function LevelUp.bestForm(cfg: Tornado.Config, saved: any, level: number): number
	local current = Tornado.form(cfg, level)
	local n = tonumber(saved)
	if n == nil or n ~= n then
		return current
	end
	return math.max(current, math.clamp(math.floor(n), 1, #cfg.Forms))
end

-- Nível mudou: a maior forma sobe junto (nunca desce).
function LevelUp.raise(cfg: Tornado.Config, best: number, level: number): number
	return math.max(best, Tornado.form(cfg, level))
end

-- A tela NEW LEVEL vale só se `formTo` é maior que qualquer forma já vista (`seen`): 1ª vez na conta, para sempre.
function LevelUp.isNew(seen: number, formTo: number): boolean
	return formTo > seen
end

-- Escala do tornado durante a subida de nível. Até `change` contrai de 1 a `squeeze` (medida no tamanho antigo); depois, em
-- `grow` segundos, vai do mesmo tamanho visto (`ratio` = altura antiga / nova) até 1, passando um pouco (`overshoot`).
function LevelUp.pulse(
	age: number,
	change: number,
	grow: number,
	squeeze: number,
	ratio: number,
	overshoot: number
): number
	if age < change then
		local t = math.clamp(age / change, 0, 1)
		return 1 + (squeeze - 1) * (1 - (1 - t) ^ 2)
	end
	local t = math.min((age - change) / grow, 1) - 1
	local from = squeeze * ratio
	return from + (1 - from) * (1 + (overshoot + 1) * t ^ 3 + overshoot * t ^ 2)
end

-- Zoom da câmera no estouro: 0 -> 1 até `attack` (fração de t), volta suave a 0 em t = 1.
function LevelUp.punch(t: number, attack: number): number
	if t <= 0 or t >= 1 then
		return 0
	elseif t < attack then
		return t / attack
	end
	return (1 - (t - attack) / (1 - attack)) ^ 2
end

return LevelUp

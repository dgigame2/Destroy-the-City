-- Modelo SIMPLES do tempo de cada ciclo de rebirth (balanceamento 21/12). Uso:
--   lune run rebirthrates            1x: gera .lune/rebirthtime-rates.txt (XP/min do bot de construções; demora uns minutos)
--   lune run rebirthtime             ajusta e, p à tabela do Codex (barras antigas = TornadoConfig.OrbBar) e simula TornadoConfig.Xp x alvo
--   lune run rebirthtime orbs        3 botões só de Config (barras 1..14, barras 15..24, Share das orbs) p/ chegar nos alvos
--   lune run rebirthtime solve       barra a barra (dá barras irregulares/absurdas: só para diagnóstico)
--
-- Modelo: minutos do nível L no ciclo k (rebirths r = k-1) = barra / (mult_r x e x B(L,r) + p x (raio/raio14)^a x XPorb(barra))
--   mult_r x e x B = XP/min de construções (bot do xprate x eficiência e x multiplicador de rebirth XpFactor^r)
--   XPorb = média de uma orb (Share x barra, mínimo MinXp; pesos do OrbConfig, sem orbs de buff). Orb NÃO leva o
--   multiplicador de rebirth (OrbService -> TornadoService.give soma cru): por isso nos ciclos tardios o tempo por nível
--   trava em ~1/(p x Share) e só diminuir a Share (OrbConfig) alonga; aumentar a barra deixa de adiantar.
--   p = orbs/min no nível 14 (cresce com o raio^a: tornado maior pega mais).
-- Ciclo k <= 10: enche as barras 1..(14+r) e faz rebirth. Ciclo 11: só chega ao nível 24 (barras 1..23).
-- shortcut: e, p, a são CALIBRADOS na tabela do Codex (o simulador dele não está no repo); recalibrar com jogadores.
local fs = require("@lune/fs")
local process = require("@lune/process")
local cfg = require("../src/shared/Config/TornadoConfig")
local OrbConfig = require("../src/shared/Config/OrbConfig")
local Tornado = require("../src/shared/Logic/Tornado")

local function mm(m: number, s: number): number
	return m + s / 60
end
local CODEX = {
	mm(5, 20),
	mm(4, 51),
	mm(5, 2),
	mm(5, 59),
	mm(7, 28),
	mm(8, 40),
	mm(9, 16),
	mm(10, 31),
	mm(11, 26),
	mm(11, 44),
	mm(8, 35),
}
local TARGET = {} -- Carlos: 6:00 e +1:45 por ciclo
for k = 1, 10 do
	TARGET[k] = 6 + 1.75 * (k - 1)
end

local B = {}
for line in string.gmatch(fs.readFile(".lune/rebirthtime-rates.txt"), "[^\n]+") do
	local r, l, v = string.match(line, "(%d+) (%d+) ([%d%.]+)")
	B[tonumber(r) :: number] = B[tonumber(r) :: number] or {}
	B[tonumber(r) :: number][tonumber(l) :: number] = tonumber(v) :: number
end
local function top(k: number): number
	return if k <= 10 then 13 + k else 23
end
local BARS = table.clone(cfg.OrbBar) -- barras de antes de 21/12 (a tabela do Codex foi simulada com elas)
local REF = table.clone(cfg.OrbBar) -- barra de referência das orbs: o XP de cada orb fica o mesmo de hoje quando a barra sobe

local weights = 0
for _, tier in OrbConfig.Tiers do
	if tier.Weight > 0 and not tier.Kind then
		weights += tier.Weight
	end
end
local ORBSCALE = 1 -- multiplica a Share das orbs (modo "orbs")
local function orbXp(bar: number): number
	local sum = 0
	for _, tier in OrbConfig.Tiers do
		if tier.Weight > 0 and not tier.Kind then
			sum += tier.Weight * math.max(bar * tier.Share * ORBSCALE, tier.MinXp)
		end
	end
	return sum / weights
end

local e, p, a = 1, 10, 0 -- parâmetros do modelo (ajustados abaixo)
local function cycles(xp: { number }): { number }
	local out = {}
	for k = 1, 11 do
		local r = k - 1
		local sum = 0
		for l = 1, top(k) do
			local orbs = p * (Tornado.radius(cfg, l) / Tornado.radius(cfg, 14)) ^ a * orbXp(REF[l])
			sum += xp[l] / (Tornado.xpBonus(cfg, r) * e * B[r][l] + orbs)
		end
		out[k] = sum
	end
	return out
end

local function fmt(m: number): string
	local s = math.floor(m * 60 + 0.5)
	return string.format("%d:%02d", s // 60, s % 60)
end
local function show(title: string, goal: { number }, sim: { number })
	print(title)
	local total = 0
	for k = 1, 11 do
		total += sim[k]
		print(
			string.format(
				"  %-2d alvo %6s  simulado %6s  dif %+5.1f%%",
				k,
				if goal[k] then fmt(goal[k]) else "-",
				fmt(sim[k]),
				if goal[k] then (sim[k] / goal[k] - 1) * 100 else 0
			)
		)
	end
	print("  total até o 10º:", fmt(total - sim[11]), "| até o nível 24:", fmt(total))
end

-- ajuste de e, p, a à tabela do Codex (erro relativo quadrático; grade log)
local bestErr = math.huge
local be, bp, ba = e, p, a
for ai = 0, 6 do
	for ei = 0, 45 do
		for pi = 0, 45 do
			e, p, a = 0.02 * 1.18 ^ ei, 0.05 * 1.18 ^ pi, ai * 0.5
			local sim, err = cycles(BARS), 0
			for k = 1, 11 do
				err += (sim[k] / CODEX[k] - 1) ^ 2
			end
			if err < bestErr then
				bestErr, be, bp, ba = err, e, p, a
			end
		end
	end
end
e, p, a = be, bp, ba
print(string.format("ajuste: e = %.2f, p = %.1f orbs/min (raio^%.1f)", e, p, a))
show("Barras atuais x tabela do Codex", CODEX, cycles(BARS))
do -- barras que estão no TornadoConfig agora (orbs seguem na barra de referência)
	local now = table.clone(BARS)
	for l = 1, 24 do
		now[l] = cfg.Xp[l]
	end
	show("TornadoConfig.Xp atual x alvo do Carlos", TARGET, cycles(now))
end

if process.args[1] == "orbs" then
	-- só Config: barras 1..14 x c, barras 15..24 x u, Share das orbs x sigma (busca por coordenadas, erro máx relativo)
	local cur = BARS
	local function build(c: number, u: number): { number }
		local x = table.clone(cur)
		for l = 1, 24 do
			x[l] = cur[l] * (if l <= 14 then c else u)
		end
		return x
	end
	local function score(v: { number }): number
		ORBSCALE = v[3]
		BARS = build(v[1], v[2])
		local s = cycles(BARS)
		BARS, ORBSCALE = cur, 1
		local worst = 0
		for k = 1, 10 do
			worst = math.max(worst, math.abs(s[k] / TARGET[k] - 1))
		end
		return worst
	end
	local v, step = { 1.2, 1.5, 0.5 }, { 0.2, 0.5, 0.2 }
	local best = score(v)
	for _ = 1, 500 do
		for i = 1, 3 do
			for _, d in { -1, 1 } do
				local w = table.clone(v)
				w[i] = math.max(0.01, w[i] + d * step[i])
				local sc = score(w)
				if sc < best then
					v, best = w, sc
				end
			end
		end
		for i = 1, 3 do
			step[i] *= 0.97
		end
	end
	print(string.format("barras 1..14 x%.3f | barras 15..24 x%.3f | Share das orbs x%.3f", v[1], v[2], v[3]))
	ORBSCALE = v[3]
	BARS = build(v[1], v[2])
	show("Resultado", TARGET, cycles(BARS))
	BARS, ORBSCALE = cur, 1
end
if process.args[1] == "solve" then
	local bars = table.clone(BARS)
	local cur = BARS
	local function sim(x: { number }): { number }
		BARS = x -- (só para reaproveitar cycles)
		local out = cycles(x)
		BARS = cur
		return out
	end
	local lo, hi = 0.01, 1000
	for _ = 1, 60 do
		local c = math.sqrt(lo * hi)
		local x = table.clone(bars)
		for l = 1, 14 do
			x[l] = cur[l] * c
		end
		if sim(x)[1] < TARGET[1] then
			lo = c
		else
			hi = c
		end
	end
	for l = 1, 14 do
		bars[l] = math.floor(cur[l] * lo + 0.5)
	end
	print(string.format("barras 1..14: x%.3f", lo))
	for k = 2, 10 do
		local l, lo2, hi2 = 13 + k, 1, 1e14
		for _ = 1, 100 do
			local mid = math.sqrt(lo2 * hi2)
			local x = table.clone(bars)
			x[l] = mid
			if sim(x)[k] < TARGET[k] then
				lo2 = mid
			else
				hi2 = mid
			end
		end
		bars[l] = lo2
		local x = table.clone(bars)
		x[l] = 1e14
		if sim(x)[k] < TARGET[k] then
			print(
				string.format(
					"  ciclo %d: alvo %s INALCANÇÁVEL só com a barra (teto %s): as orbs seguram",
					k,
					fmt(TARGET[k]),
					fmt(sim(x)[k])
				)
			)
		end
	end
	for l = 15, 24 do
		bars[l] = if l <= 23 then bars[l] else bars[23] * cur[24] / cur[23]
	end
	for l = 1, 24 do -- 3 algarismos significativos (barras redondas)
		local unit = math.max(1, 10 ^ (math.floor(math.log10(bars[l])) - 2))
		bars[l] = math.floor(bars[l] / unit + 0.5) * unit
	end
	local out = {}
	for l = 1, 24 do
		table.insert(out, string.format("L%d: %d -> %d (x%.2f)", l, cur[l], bars[l], bars[l] / cur[l]))
	end
	print(table.concat(out, "\n"))
	show("Barras novas", TARGET, sim(bars))
end

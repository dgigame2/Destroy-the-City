--!strict
-- Ranking global (pura): número curto da placa, XP total do jogador e onde cada placa fica na praça.

local Tornado = if script then require(script.Parent.Tornado) else require("./Tornado")

local LeaderboardMath = {}

-- 999 / 1.2K / 12.5K / 558K / 1.25M / 3.4B: 3 algarismos, sem ".0" sobrando.
function LeaderboardMath.short(n: number): string
	n = math.max(0, math.floor(n))
	if n < 1000 then
		return tostring(n)
	end
	for _, unit in { { 1e18, "Qi" }, { 1e15, "Qa" }, { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } } do
		local v = n / unit[1]
		if v >= 1 then
			local digits = if v >= 100 then 0 elseif v >= 10 then 1 else 2
			local factor = 10 ^ digits
			v = math.floor(n * factor / unit[1]) / factor -- corta (não arredonda: 999.9K nunca vira "1000K")
			local text = string.format(`%.{digits}f`, v)
			if digits > 0 then
				text = string.gsub(string.gsub(text, "0+$", ""), "%.$", "")
			end
			return text .. unit[2]
		end
	end
	return tostring(n)
end

-- XP total que o jogador já colocou nas barras: ciclos completos (cada rebirth) + níveis do ciclo atual + barra.
-- O save só guarda nível/XP da barra/rebirths; o excesso além da barra no rebirth (vira Gears) não conta.
function LeaderboardMath.totalXp(cfg: Tornado.Config, level: number, xp: number, rebirths: number): number
	local total = 0
	for r = 0, rebirths - 1 do
		for l = 1, Tornado.maxLevel(cfg, r) do
			total += Tornado.xpToNext(cfg, l)
		end
	end
	for l = 1, level - 1 do
		total += Tornado.xpToNext(cfg, l)
	end
	-- o OrderedDataStore só guarda int64 (~9,2e18); as barras dobradas passam disso perto do nível 58
	return math.floor(math.min(total + math.max(0, xp), 9e18))
end

-- Centro da placa na elipse da praça (bounds = {x0, z0, x1, z1} em studs): ring = fração do raio, angle em graus
-- a partir de +X girando para +Z. A placa olha para o centro (CFrame.lookAt no servidor).
function LeaderboardMath.spot(bounds: { number }, ring: number, angle: number): (number, number)
	local cx, cz = (bounds[1] + bounds[3]) / 2, (bounds[2] + bounds[4]) / 2
	local rx, rz = (bounds[3] - bounds[1]) / 2, (bounds[4] - bounds[2]) / 2
	local a = math.rad(angle)
	return cx + math.cos(a) * rx * ring, cz + math.sin(a) * rz * ring
end

return LeaderboardMath

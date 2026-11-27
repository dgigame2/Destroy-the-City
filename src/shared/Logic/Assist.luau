--!strict
-- XP de uma construção destruída dividido entre quem ajudou (pura): cada um fica com a fração do dano que deu.
-- O servidor guarda o dano de cada jogador em cada construção (server/Match/CityService) e paga em TornadoService.

local Assist = {}

-- credit = dano que entrou de cada um (chave qualquer). Devolve a fração de cada um (soma 1); sem dano = vazio.
function Assist.shares<K>(credit: { [K]: number }): { [K]: number }
	local total = 0
	for _, dealt in credit do
		if dealt > 0 then
			total += dealt
		end
	end
	local out: { [K]: number } = {}
	if not (total > 0) or total == math.huge then
		return out
	end
	for who, dealt in credit do
		if dealt > 0 then
			out[who] = dealt / total
		end
	end
	return out
end

-- Soma no crédito o dano que entrou (`dealt`) dividido entre quem bateu junto, pela parte de cada um em `parts`
-- (dano pedido por jogador no mesmo tick). Assim, no golpe que mata, quem bateu junto não perde a parte.
function Assist.add<K>(credit: { [K]: number }, parts: { [K]: number }, dealt: number)
	local total = 0
	for _, asked in parts do
		if asked > 0 then
			total += asked
		end
	end
	if not (total > 0) or total == math.huge or not (dealt > 0) then
		return
	end
	for who, asked in parts do
		if asked > 0 then
			credit[who] = (credit[who] or 0) + dealt * asked / total
		end
	end
end

-- A construção curou `healed` de `missing` (vida que faltava): o crédito de todos encolhe na mesma proporção
-- (dano que foi desfeito pela cura não conta mais na divisão do XP).
function Assist.heal<K>(credit: { [K]: number }, healed: number, missing: number)
	if not (missing > 0) or not (healed > 0) then
		return
	end
	local keep = math.clamp(1 - healed / missing, 0, 1)
	for who, dealt in credit do
		credit[who] = dealt * keep
	end
end

return Assist

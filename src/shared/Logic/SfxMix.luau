--!strict
-- Teto de sons do Feedback com prioridade (client/Feedback.luau).
local SfxMix = {}

-- playing = prioridades dos sons tocando, do mais antigo ao mais novo.
-- 0 = há vaga; i = cortar o i-ésimo (menor prioridade, mais antigo) para o novo entrar; nil = não tocar.
function SfxMix.slot(playing: { number }, priority: number, max: number): number?
	if #playing < max then
		return 0
	end
	local lowest = 1
	for i = 2, #playing do
		if playing[i] < playing[lowest] then
			lowest = i
		end
	end
	return if playing[lowest] < priority then lowest else nil
end

-- Qual variação tocar: 1..count, nunca a mesma da vez anterior (last). roll = número em [0, 1).
function SfxMix.variant(count: number, last: number?, roll: number): number
	if count <= 1 then
		return 1
	end
	if last == nil then
		return math.floor(roll * count) + 1
	end
	local index = math.floor(roll * (count - 1)) + 1
	return if index >= last then index + 1 else index
end

return SfxMix

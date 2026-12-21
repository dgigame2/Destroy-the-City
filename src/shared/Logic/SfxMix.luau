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

return SfxMix

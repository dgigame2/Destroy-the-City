--!strict
-- Hora de mostrar o pop-up do grupo (puro).
local GroupPrompt = {}

-- mult: atributo GroupXp (nil = ainda não sei se é membro; 1 = não é). still = segundos sem andar nem ganhar XP;
-- calm = segundos sem apertar nada, apanhar ou ter janela aberta.
function GroupPrompt.ready(idle: number, mult: number?, shown: boolean, still: number, calm: number): boolean
	return mult == 1 and not shown and still >= idle and calm >= idle
end

return GroupPrompt

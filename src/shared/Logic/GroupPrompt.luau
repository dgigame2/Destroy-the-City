--!strict
-- Hora de mostrar o pop-up do grupo (puro).
local GroupPrompt = {}

-- member: atributo GroupMember (nil = ainda não sei). due = acabou de fazer o 1º rebirth e ainda não viu;
-- calm = segundos sem apanhar nem ter janela ou tela na frente.
function GroupPrompt.ready(wait: number, member: boolean?, due: boolean, calm: number): boolean
	return member == false and due and calm >= wait
end

return GroupPrompt

--!strict
-- Reviver por Robux: o que fica salvo depois da compra. Puro, testável no Lune.

export type State = { Level: number, Xp: number, Rebirths: number }

local Revive = {}

-- Estado depois de reviver. Devolve o XP/nível da hora da morte SÓ se o jogador ainda está no mesmo ponto.
-- Se ele já fez rebirth, subiu de nível ou juntou mais XP desde a morte, o estado atual fica: reviver nunca
-- tira rebirth, nível nem XP (compra atrasada).
function Revive.restore(current: State, death: State): State
	if current.Rebirths ~= death.Rebirths then
		return current
	end
	if current.Level > death.Level or (current.Level == death.Level and current.Xp >= death.Xp) then
		return current
	end
	return death
end

return Revive

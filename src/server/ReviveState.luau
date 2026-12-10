--!strict
-- Reviver por Robux: guarda onde cada jogador acabou de morrer e entrega o "REVIVE HERE" quando a compra chega.
-- Folha sem dependências (Grants, PvpService e MatchService conversam por aqui, sem require circular).

export type Death = { CFrame: CFrame, Level: number, Xp: number, Rebirths: number }

local ReviveState = {}

ReviveState.NOTHING = "Nothing to revive"

local deaths: { [Player]: Death } = {}
local handler: ((Player, Death) -> string)? = nil

function ReviveState.record(player: Player, death: Death)
	deaths[player] = death
end

function ReviveState.forget(player: Player)
	deaths[player] = nil
end

-- MatchService registra quem sabe respawnar.
function ReviveState.setHandler(fn: (Player, Death) -> string)
	handler = fn
end

-- Chamado pelo Grants quando o produto Revive é comprado. Devolve o texto do prêmio ("" = não deu para entregar).
function ReviveState.revive(player: Player): string
	local death = deaths[player]
	local run = handler
	if death == nil or run == nil then
		return ReviveState.NOTHING
	end
	deaths[player] = nil -- tira antes (duas compras juntas não revivem 2x)
	local text = run(player, death)
	if text == "" then
		deaths[player] = death -- não deu para entregar (save não carregou): o Roblox tenta de novo e a morte ainda está aqui
	end
	return text
end

return ReviveState

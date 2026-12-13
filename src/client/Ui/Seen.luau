--!strict
-- "Novidade" por tela (selo "!" do OBJECTS/INDEX): guarda o que já existia ou já foi visto; o que aparece depois e
-- não foi visto é novo. A 1ª leitura com dados vira a base (nada novo ao entrar). Só vale NA SESSÃO: para lembrar
-- entre sessões falta um atributo do servidor (ex.: "SeenObjects" / "SeenForm", salvo no PlayerData).

local Seen = {}

export type Tracker = {
	count: (ids: { string }) -> number, -- quantos ids ainda não vistos (a 1ª chamada só grava a base e devolve 0)
	mark: (ids: { string }) -> (), -- o jogador viu (abriu a tela): tudo vira visto
}

function Seen.new(): Tracker
	local known: { [string]: boolean } = {}
	local ready = false
	local tracker = {} :: Tracker
	function tracker.mark(ids)
		ready = true
		for _, id in ids do
			known[id] = true
		end
	end
	function tracker.count(ids)
		if not ready then
			tracker.mark(ids)
			return 0
		end
		local n = 0
		for _, id in ids do
			if not known[id] then
				n += 1
			end
		end
		return n
	end
	return tracker
end

return Seen

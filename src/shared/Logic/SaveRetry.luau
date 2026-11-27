--!strict
-- Quando tentar de novo um save que falhou (pura). Usado por server/PlayerData.
--   Save final (sair do jogo / servidor fechando): tenta até o prazo — é o save que não pode se perder.
--   Autosave: até `maxAttempts` vezes, e desiste na hora se o save final foi pedido (ele cede a vez).

local SaveRetry = {}

local MAX_WAIT = 4 -- segundos: espera entre tentativas dobra (1, 2, 4...) até este teto

-- Depois da falha número `attempt`: quantos segundos esperar antes da próxima. nil = desiste.
-- `jitter` (0 a 1) espalha os servidores para não baterem no DataStore todos no mesmo instante.
function SaveRetry.nextWait(
	attempt: number,
	now: number,
	deadline: number?,
	maxAttempts: number,
	closing: boolean,
	jitter: number
): number?
	local wait = math.min(0.5 * 2 ^ attempt, MAX_WAIT) + jitter
	if deadline then
		return if now + wait < deadline then wait else nil
	end
	if closing or attempt >= maxAttempts then
		return nil
	end
	return wait
end

return SaveRetry

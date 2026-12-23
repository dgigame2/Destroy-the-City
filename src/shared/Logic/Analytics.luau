--!strict
-- Regras puras das métricas (testadas em tests/Analytics.spec.luau): passo do funil e soma de ganhos/gastos.

export type Config = { Steps: { string } }
export type Wallet = { Last: number?, Earned: number, Spent: number }

local Analytics = {}

-- Número do passo `name` (1..n) na 1ª vez em que aparece para este jogador; nil se já passou ou não existe.
function Analytics.step(cfg: Config, done: { [string]: boolean }, name: string): number?
	if done[name] then
		return nil
	end
	local index = table.find(cfg.Steps, name)
	if index == nil then
		return nil
	end
	done[name] = true
	return index
end

-- Nunca jogou: save carregado (atributos existem), nível 1 zerado, sem destruição, sem rebirth e tutorial por fazer.
function Analytics.newcomer(
	tutorialDone: boolean?,
	destroyed: boolean?,
	level: number?,
	xp: number?,
	rebirths: number?
): boolean
	return tutorialDone == false and destroyed == false and level == 1 and xp == 0 and rebirths == 0
end

function Analytics.wallet(): Wallet
	return { Last = nil, Earned = 0, Spent = 0 }
end

-- O saldo virou `balance`: a subida entra em Earned, a queda em Spent (sempre positivos). A 1ª leitura só marca o saldo.
function Analytics.observe(wallet: Wallet, balance: number)
	local last = wallet.Last
	if last ~= nil then
		if balance > last then
			wallet.Earned += balance - last
		elseif balance < last then
			wallet.Spent += last - balance
		end
	end
	wallet.Last = balance
end

-- Tira o que se acumulou: devolve (ganho, gasto) e zera.
function Analytics.take(wallet: Wallet): (number, number)
	local earned, spent = wallet.Earned, wallet.Spent
	wallet.Earned, wallet.Spent = 0, 0
	return earned, spent
end

return Analytics

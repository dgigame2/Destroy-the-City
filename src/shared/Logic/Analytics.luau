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

-- Contadores soltos (quantas vezes o jogador fez cada coisa): somam e saem juntos, para caber no limite de eventos.
export type Bag = { [string]: number }

-- `name` e `detail` vêm também do cliente: só letras, números, espaço, _ e - (até 40); fora disso é ignorado.
function Analytics.count(bag: Bag, name: unknown, detail: unknown, amount: number?): boolean
	local function clean(value: unknown): boolean
		return type(value) == "string" and #value <= 40 and string.match(value, "^[%w _%-]*$") ~= nil
	end
	if not clean(name) or name == "" or not clean(detail or "") then
		return false
	end
	local key = `{name}|{detail or ""}`
	bag[key] = (bag[key] or 0) + (amount or 1)
	return true
end

-- Tira até `max` contadores (o resto fica para a próxima vez).
function Analytics.drain(bag: Bag, max: number): { { Name: string, Detail: string, Count: number } }
	local out = {}
	for key, total in bag do
		if #out >= max then
			break
		end
		local name, detail = table.unpack(string.split(key, "|"))
		table.insert(out, { Name = name, Detail = detail, Count = total })
	end
	for _, item in out do
		bag[`{item.Name}|{item.Detail}`] = nil
	end
	return out
end

-- Passos do Progress que o estado atual já cumpriu. `ratio` = XP da barra / XP do nível.
function Analytics.reached(level: number, ratio: number, rebirths: number): { string }
	local out = {}
	if rebirths > 0 then
		for n = 1, rebirths do
			table.insert(out, "Rebirth" .. n)
		end
		if level >= 2 then
			table.insert(out, `R{rebirths} Level{level}`)
		end
		return out
	end
	if level <= 1 then
		for _, mark in { 25, 50, 75 } do
			if ratio >= mark / 100 then
				table.insert(out, "Xp" .. mark)
			end
		end
		if ratio >= 1 then
			table.insert(out, "BarFull")
		end
		return out
	end
	for n = 2, level do
		table.insert(out, "Level" .. n)
	end
	if level <= 5 and ratio >= 0.5 then
		table.insert(out, `Level{level} Half`)
	end
	return out
end

return Analytics

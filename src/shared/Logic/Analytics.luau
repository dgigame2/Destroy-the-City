--!strict
-- Regras puras das métricas (testadas em tests/Analytics.spec.luau): passos do funil e soma de ganhos/gastos.

export type Config = { Steps: { string } }
-- At = último passo cumprido; Held = passos que aconteceram antes da hora
export type Track = { At: number, Held: { [number]: boolean } }
export type Wallet = { Last: number?, Earned: number, Spent: number }

local Analytics = {}

-- Anda no funil até o passo `name` e devolve os números a enviar (vazio = nada novo).
--   sem `mode`: aconteceu com certeza; os passos pulados saem junto (senão ficam sem nome no painel do Roblox)
--   "next": só vale se for o próximo passo (abrir/fechar janela: antes da hora não conta)
--   "hold": antes da hora fica guardado e sai quando o anterior acontecer
function Analytics.advance(cfg: Config, track: Track, name: string, mode: ("next" | "hold")?): { number }
	local out = {}
	local index = table.find(cfg.Steps, name)
	if index == nil or index <= track.At then
		return out
	end
	if mode and index ~= track.At + 1 then
		if mode == "hold" then
			track.Held[index] = true
		end
		return out
	end
	for n = track.At + 1, index do
		table.insert(out, n)
	end
	track.At = index
	while track.Held[track.At + 1] do
		track.At += 1
		table.insert(out, track.At)
	end
	return out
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

-- Passos de nível e rebirth cumpridos desde a última leitura (um EVOLVE pode subir vários níveis de uma vez).
function Analytics.climbed(lastLevel: number, lastRebirths: number, level: number, rebirths: number): { string }
	local out = {}
	for n = lastRebirths + 1, rebirths do
		table.insert(out, "Rebirth " .. n)
	end
	for n = if rebirths == lastRebirths then lastLevel + 1 else 1, level do
		table.insert(out, Analytics.levelName(n, rebirths))
	end
	return out
end

function Analytics.levelName(level: number, rebirths: number): string
	return if rebirths == 0 then "Level " .. level else `R{rebirths} Lv{level}`
end

return Analytics

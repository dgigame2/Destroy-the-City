--!strict
-- Presente (puro, testável no Lune). O Roblox não deixa comprar para outra pessoa: o presente é um Developer Product
-- ("Gift_<chave>"). Passe: a posse de quem recebe fica no nosso DataStore. Resto (Starter, bundle, Forever XP, moeda):
-- fica numa caixa de correio (Mail) até o servidor de quem recebe entregar no save dele (server/GiftService).

type Pass = { Key: string }
export type Entry = { From: number, Id: string, At: number } -- quem deu, PurchaseId do recibo, os.time()
export type Record = { [string]: Entry }
export type Letter = { Id: string, Key: string, From: number, At: number, Robux: number? } -- Id = PurchaseId do recibo
export type Status = "given" | "taken" -- "taken" = já tinha ganho este passe de outra compra

local Gifts = {}

function Gifts.productKey(pass: string): string
	return "Gift_" .. pass
end

-- Tudo que dá para presentear, na ordem da Config.
function Gifts.list(products: { any }): { Pass }
	local out = {}
	for _, product in products do
		if product.Grant.Kind == "Gift" or product.Grant.Kind == "GiftPass" then
			table.insert(out, { Key = product.Grant.Id })
		end
	end
	return out
end

-- Quem recebe já tem? (moeda nunca) `perks` = compras dele; `amount` = degrau do Forever XP.
function Gifts.owned(perks: any, kind: string, id: string?, amount: number): boolean
	if kind == "Starter" then
		return perks.Starter == true
	elseif kind == "Bundle" then
		return perks.Bundles[id] == true
	elseif kind == "Forever" then
		return perks.Forever >= amount
	end
	return false
end

-- Motivo para NÃO abrir a compra (texto pronto para o jogador); nil = pode.
function Gifts.refuse(
	o: {
		Known: boolean,
		ProductId: number,
		Self: boolean,
		Here: boolean,
		Ready: boolean,
		Owned: boolean,
		Restricted: boolean,
		NeedsOwn: boolean, -- Starter Pack: só dá de presente quem já tem o seu
	}
): string?
	if not o.Known then
		return "NOT AVAILABLE"
	elseif o.Self then
		return "PICK ANOTHER PLAYER"
	elseif not o.Here then
		return "PLAYER LEFT"
	elseif o.ProductId == 0 then
		return "COMING SOON"
	elseif o.NeedsOwn then
		return "GET YOUR OWN FIRST"
	elseif not o.Ready then
		return "TRY AGAIN IN A MOMENT"
	elseif o.Owned then
		return "ALREADY OWNED"
	elseif o.Restricted then
		return "NOT AVAILABLE FOR THIS PLAYER"
	end
	return nil
end

-- Só o que está bem formado e ainda existe na Config.
function Gifts.sanitize(passes: { Pass }, saved: any): Record
	local out: Record = {}
	if type(saved) == "table" then
		for _, pass in passes do
			local e = saved[pass.Key]
			if type(e) == "table" and type(e.Id) == "string" then
				out[pass.Key] = { From = tonumber(e.From) or 0, Id = e.Id, At = tonumber(e.At) or 0 }
			end
		end
	end
	return out
end

-- Soma o presente ao registro. Repetir o mesmo recibo devolve "given" sem mudar nada (o Roblox tenta de novo).
-- Mantém no registro o que não conhece: um passe tirado da Config não some do save.
function Gifts.add(saved: any, pass: string, entry: Entry): (any, Status)
	local record = if type(saved) == "table" then table.clone(saved) else {}
	local old = record[pass]
	if type(old) == "table" and type(old.Id) == "string" then
		return record, if old.Id == entry.Id then "given" else "taken"
	end
	record[pass] = entry
	return record, "given"
end

-- Presentes esperando o dono (só os bem formados).
function Gifts.mail(saved: any): { Letter }
	local out = {}
	if type(saved) == "table" and type(saved.Mail) == "table" then
		for _, l in saved.Mail do
			if type(l) == "table" and type(l.Id) == "string" and type(l.Key) == "string" then
				table.insert(out, {
					Id = l.Id,
					Key = l.Key,
					From = tonumber(l.From) or 0,
					At = tonumber(l.At) or 0,
					Robux = tonumber(l.Robux),
				})
			end
		end
	end
	return out
end

-- Põe o presente na caixa. O mesmo recibo entra uma vez só.
function Gifts.post(saved: any, letter: Letter): any
	local record = if type(saved) == "table" then table.clone(saved) else {}
	local mail = Gifts.mail(record)
	for _, l in mail do
		if l.Id == letter.Id then
			return record
		end
	end
	table.insert(mail, letter)
	record.Mail = mail
	return record
end

-- Tira os já entregues; o que chegou enquanto isso fica.
function Gifts.clear(saved: any, ids: { string }): any
	local record = if type(saved) == "table" then table.clone(saved) else {}
	local mail = {}
	for _, l in Gifts.mail(record) do
		if not table.find(ids, l.Id) then
			table.insert(mail, l)
		end
	end
	record.Mail = if #mail > 0 then mail else nil
	return record
end

-- Para quem vai cada presente em aberto (fica no save de quem compra: o recibo pode chegar em outra sessão).
function Gifts.targets(passes: { Pass }, saved: any): { [string]: number }
	local out = {}
	if type(saved) == "table" then
		for _, pass in passes do
			local id = saved[pass.Key]
			if type(id) == "number" and id == id and id % 1 == 0 and math.abs(id) < 2 ^ 53 then
				out[pass.Key] = id
			end
		end
	end
	return out
end

return Gifts

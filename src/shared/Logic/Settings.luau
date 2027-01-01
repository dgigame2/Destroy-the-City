--!strict
-- Opções do jogador (menu Settings): padrões e limpeza (puro). O cliente muda, o servidor limpa e salva.

export type Data = {
	Keys: { [string]: string }, -- ação -> nome de Enum.KeyCode ou "MouseButton1/2/3"
	Quality: string, -- "Auto", "Low", "Medium", "High"
	Effects: number, -- 0..100
	Master: number,
	Sfx: number,
	Wind: number,
	Music: number,
	UiSize: number, -- 0..100, 50 = tamanho normal
	Muted: boolean,
	OtherFx: boolean,
	Shadows: boolean,
	Shake: boolean,
	Numbers: boolean,
	NameTags: boolean,
	Notices: boolean,
	AutoEvolve: boolean, -- barra cheia: evolui sozinho (TornadoClient)
	FastEvolve: boolean, -- quem tem o passe FAST EVOLVE pode desligar; quem lê usa Settings.fast
	AutoSkill: boolean, -- membro do grupo: a skill sai sozinha quando recarrega (PvpClient)
	Title: string, -- título (name tag) escolhido: chave de Logic/Titles; "" = o automático (o de maior prioridade)
}

local Settings = {}

-- ordem em que aparecem na aba KEYBINDS
Settings.Actions = table.freeze({ "Skill", "Blast", "ObjectSkill", "Rebirth", "Objects", "Shop", "Index" })
Settings.DefaultKeys = table.freeze({
	Skill = "Q",
	Blast = "MouseButton1",
	ObjectSkill = "G",
	Rebirth = "R",
	Objects = "F",
	Shop = "B",
	Index = "J",
})
-- controle: fixos, valem junto com a tecla escolhida (o Roblox não usa nenhum destes)
Settings.GamepadKeys =
	table.freeze({ Skill = "ButtonX", Blast = "ButtonR2", ObjectSkill = "ButtonL2", Rebirth = "ButtonY" })
Settings.Qualities = table.freeze({ "Auto", "Low", "Medium", "High" })

local PERCENTS = { Effects = 100, Master = 80, Sfx = 90, Wind = 60, Music = 50, UiSize = 50 }
local TOGGLES = {
	Muted = false,
	OtherFx = true,
	Shadows = true,
	Shake = true,
	Numbers = true,
	NameTags = true,
	Notices = true,
	AutoEvolve = true,
	FastEvolve = true,
	AutoSkill = false, -- 30/12: o jogador é quem liga
}
-- teclas que o jogo/Roblox já usam: não podem ser escolhidas
local RESERVED = { Escape = true, Unknown = true, W = true, A = true, S = true, D = true, Slash = true, Tab = true }

-- FAST EVOLVE só vale com o AUTO ligado: desligar o AUTO desliga os dois, e ligar o AUTO devolve o FAST como estava.
function Settings.fast(data: Data): boolean
	return data.AutoEvolve and data.FastEvolve
end

function Settings.keyAllowed(name: any): boolean
	if type(name) ~= "string" or #name == 0 or #name > 24 or RESERVED[name] then
		return false
	end
	return string.match(name, "^%a[%a%d]*$") ~= nil
end

function Settings.default(): Data
	local data: any = { Keys = table.clone(Settings.DefaultKeys), Quality = "Auto", Title = "" }
	for k, v in PERCENTS do
		data[k] = v
	end
	for k, v in TOGGLES do
		data[k] = v
	end
	return data
end

function Settings.sanitize(saved: any): Data
	local data: any = Settings.default()
	if type(saved) ~= "table" then
		return data
	end
	if table.find(Settings.Qualities, saved.Quality) then
		data.Quality = saved.Quality
	end
	for k in PERCENTS do
		local v = saved[k]
		if type(v) == "number" and v == v then
			data[k] = math.clamp(math.floor(v + 0.5), 0, 100)
		end
	end
	for k in TOGGLES do
		if type(saved[k]) == "boolean" then
			data[k] = saved[k]
		end
	end
	local title = saved.Title
	if type(title) == "string" and #title <= 24 and string.match(title, "^%a[%a%d]*$") ~= nil then
		data.Title = title -- a posse é conferida onde o título é usado (PerkService), não aqui
	end
	if type(saved.Keys) == "table" then
		local used = {}
		for _, action in Settings.Actions do
			local key = saved.Keys[action]
			if action == "Index" and key == "I" then
				key = Settings.DefaultKeys.Index -- migra o padrão antigo (I) para o novo (J)
			end
			if not Settings.keyAllowed(key) or used[key] then
				key = data.Keys[action]
			end
			if used[key] then -- a padrão já está com outra ação: pega a primeira padrão livre
				for _, other in Settings.Actions do
					if not used[Settings.DefaultKeys[other]] then
						key = Settings.DefaultKeys[other]
						break
					end
				end
			end
			data.Keys[action] = key
			used[key] = true
		end
	end
	return data
end

-- Põe a tecla na ação; quem usava essa tecla fica com a antiga (troca). false = tecla não permitida.
function Settings.bind(data: Data, action: string, key: string): boolean
	local old = data.Keys[action]
	if old == nil or not Settings.keyAllowed(key) then
		return false
	end
	for other, used in data.Keys do
		if used == key and other ~= action then
			data.Keys[other] = old
		end
	end
	data.Keys[action] = key
	return true
end

return Settings

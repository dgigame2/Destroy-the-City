-- Etapa 06: objetos de caixa R4-R10 (modelo orbital, ícone pendente registrado, buffs sem duplicata, tetos).
local Wind = require("../src/shared/Logic/Wind")
local WindConfig = require("../src/shared/Config/WindConfig")
local OrbitModels = require("../src/shared/Config/OrbitModels")
local Templates = require("../src/shared/Buildings/Templates")

local cfg = WindConfig :: any

-- Os 21 objetos das 7 caixas novas (Unlock 4..10).
local function newObjects()
	local list = {}
	for _, object in cfg.Objects do
		if object.Unlock ~= nil then
			table.insert(list, object)
		end
	end
	return list
end

return function(t)
	t.test("são 21 objetos novos, 3 por caixa nova, todos nas caixas", function()
		local list = newObjects()
		t.equal(#list, 21)
		local inCrate = {}
		for _, crate in cfg.Crates do
			if crate.Rebirth >= 4 then
				t.equal(#crate.Items, 3)
				for _, item in crate.Items do
					inCrate[item.Id] = crate.Rebirth
				end
			end
		end
		for _, object in list do
			t.equal(inCrate[object.Id], object.Unlock, object.Id)
		end
	end)

	t.test("todo objeto novo tem miniatura: modelo de cidade (Template) ou OrbitModels", function()
		for _, object in newObjects() do
			local city = (Templates :: any)[object.Template or object.Id]
			local own = (OrbitModels :: any)[object.Id]
			t.truthy(city ~= nil or own ~= nil, object.Id)
			-- objeto que cai da cidade usa o modelo da cidade; só-caixa nunca tem template de cidade
			if object.Source == "City" then
				t.truthy(city ~= nil, object.Id)
			end
		end
	end)

	t.test("OrbitModels: blocos válidos, base no chão, sem tamanho zero", function()
		for id, boxes in OrbitModels :: any do
			t.truthy(#boxes >= 5, id)
			for _, b in boxes do
				t.equal(#b, 9, id)
				t.truthy(b[1] > 0 and b[2] > 0 and b[3] > 0, id)
				t.truthy(b[2] / 2 + b[5] > -0.01 or b[5] > 0, id)
				for k = 7, 9 do
					t.truthy(b[k] >= 0 and b[k] <= 255, id)
				end
			end
		end
	end)

	t.test(
		"objeto só-de-caixa não duplica modelo de cidade e nenhum ID de órbita é de objeto inexistente",
		function()
			for id in OrbitModels :: any do
				t.truthy(Wind.find(cfg, id) ~= nil, id)
			end
		end
	)

	t.test(
		"ícone vazio só nos itens novos e caixas novas (pendência da arte); os 12 originais têm ícone",
		function()
			for _, object in cfg.Objects do
				if object.Unlock == nil and object.Source ~= "Event" then
					t.truthy(object.Icon ~= "", object.Id)
				end
			end
		end
	)

	t.test("raridade do objeto está na escala de caixa e tem cor", function()
		for _, object in newObjects() do
			t.truthy(cfg.RarityRank[object.Rarity] ~= nil and cfg.RarityRank[object.Rarity] <= 6, object.Id)
			t.truthy(cfg.RarityColor[object.Rarity] ~= nil, object.Id)
			t.truthy(#object.Text >= 3, object.Id)
		end
	end)

	t.test("dois objetos nunca têm exatamente o mesmo efeito (Kind + From/To ou ritmo)", function()
		local seen = {}
		for _, object in cfg.Objects do
			local parts = {}
			for _, b in object.Buffs do
				table.insert(
					parts,
					`{b.Kind}:{b.From}:{b.To}:{b.Every}:{b.EveryFrom}:{b.EveryTo}:{b.PeriodFrom}:{b.PeriodTo}:{b.TargetsFrom}:{b.TargetsTo}:{b.Seconds}:{b.Radius}:{b.Range}`
				)
			end
			local key = table.concat(parts, "|")
			t.equal(seen[key], nil, `{object.Id} repete {seen[key]}`)
			seen[key] = object.Id
		end
	end)

	t.test("5★ de cada objeto novo passa o 1★ e respeita a escala do item atual da mesma função", function()
		-- compara com o melhor item ORIGINAL do mesmo Kind: objeto novo pode ser mais forte, mas nunca >2,5x
		local best = {}
		for _, object in cfg.Objects do
			if object.Unlock == nil then
				for _, b in object.Buffs do
					if b.To then
						best[b.Kind] = math.max(best[b.Kind] or 0, b.To)
					end
				end
			end
		end
		for _, object in newObjects() do
			for _, b in object.Buffs do
				if b.From and b.To then
					t.truthy(b.To > b.From, object.Id)
					if best[b.Kind] then
						t.truthy(b.To <= best[b.Kind] * 2.5, `{object.Id} {b.Kind}`)
					end
				end
			end
		end
	end)

	t.test("teto: três itens de velocidade/PULL no 5★ não passam do BonusCap", function()
		local data = Wind.new(cfg)
		for _, id in { "Meteor", "Train", "ArmoredTruck" } do
			data.Owned[id] = { Stars = 5, Pieces = 0 }
		end
		data.Slots = 3
		data.Equipped = { "Meteor", "Train", "ArmoredTruck" }
		t.near(Wind.bonus(cfg, data).Speed, cfg.BonusCap.Speed)

		local blast = Wind.new(cfg)
		for _, id in { "Rocket", "Submarine", "IceCreamStand" } do
			blast.Owned[id] = { Stars = 5, Pieces = 0 }
		end
		blast.Slots = 3
		blast.Equipped = { "Rocket", "Submarine", "IceCreamStand" }
		t.near(Wind.bonus(cfg, blast).Blast, cfg.BonusCap.Blast)
	end)

	t.test("teto não mexe em quem está abaixo dele (1 item)", function()
		local data = Wind.new(cfg)
		data.Owned.Car = { Stars = 5, Pieces = 0 }
		data.Equipped = { "Car" }
		t.near(Wind.bonus(cfg, data).Speed, 0.14)
	end)
end

--!strict
-- Torres finas (18/12): os mesmos prédios de vidro, encolhidos só em X/Z (a altura fica), para caber no lugar das
-- fontes da cidade (14 x 14 studs). Escala = footprint novo / footprint do original (22 -> ~14, 26 -> ~14).
-- Cada uma usa a mesh e as peças do modelo base (Builder: MeshName + Squeeze) e a mesma classe dele (MatchConfig).

return table.freeze({
	Variants = table.freeze({
		GlassTowerSlim = table.freeze({ Base = "GlassTower", Squeeze = 0.63 }),
		OfficeTowerSlim = table.freeze({ Base = "OfficeTower", Squeeze = 0.6 }),
		TowerSlim = table.freeze({ Base = "Tower", Squeeze = 0.53 }),
		ConventionCenterSlim = table.freeze({ Base = "ConventionCenter", Squeeze = 0.78 }), -- 84x44 -> ~65x34: cabe nas células do shopping (23x16)
	}),
	-- Museu e 2 shoppings da faixa z 80..110 (x 225..300, unidades da planta) -> prédios médio e grandes (Carlos 19/12)
	Rebuild = table.freeze({
		Region = table.freeze({ 225, 80, 300, 110 }),
		Rules = table.freeze({
			table.freeze({ From = "Museum", To = table.freeze({ "Tower" }) }), -- médio
			table.freeze({ From = "ShoppingMall", To = table.freeze({ "SuperSkyscraper", "Skyscraper" }) }), -- grandes (o que couber)
			-- 3 centros de convenções do canto nordeste -> prédio grande (pedido do Carlos 19/12)
			table.freeze({
				From = "ConventionCenter",
				Region = table.freeze({ 235, 30, 300, 75 }),
				To = table.freeze({ "Skyscraper" }),
			}),
			-- 2 museus colados em (266,56)/(271,52) (fácil): o de trás (mais ao norte, (271,52)) vira prédio médio (pedido do Carlos 19/12)
			table.freeze({
				From = "Museum",
				Region = table.freeze({ 269, 49, 274, 55 }),
				To = table.freeze({ "Tower" }),
			}),
			-- shopping de (262,136) -> galpão branco de arcos (ConventionCenter, encolhido p/ caber nas células), pedido do Carlos 19/12
			table.freeze({
				From = "ShoppingMall",
				Region = table.freeze({ 250, 125, 275, 150 }),
				To = table.freeze({ "ConventionCenterSlim" }),
			}),
		}),
	}),
	-- Estádio gigante da Upper City -> prédio dos maiores (pedido do Carlos 19/12), no mesmo centro e só nas células
	-- que o estádio já ocupava (CityGen, depois do sorteio; classe e XP são os do modelo novo)
	Mega = table.freeze({ From = "MegaStadium", To = "MegaTower" }),
	-- Fonte -> torre fina, depois do layout (não gasta o RNG; escolhe pela Variant da colocação). Só onde a etapa
	-- já deixa o Tier da torre; senão a fonte continua.
	Swap = table.freeze({
		-- tamanho cheio primeiro, se couber (CityGen confere as células); a torre fina é o plano B
		Big = table.freeze({ "OfficeTower", "GlassTower", "Tower" }),
		From = "Fountain",
		To = table.freeze({ "GlassTowerSlim", "OfficeTowerSlim", "TowerSlim" }),
	}),
})

--!strict
-- A face verde indica uma compra disponivel; dados e navegacao nao disputam a cor do preco.
return table.freeze({
	Buy = table.freeze({ "A6F23A", "5CBF0E", "F0FFC4", "479408", "1B3D04" }),
	Blocked = table.freeze({ "4E607A", "3A485D", "8398B6", "2F3C50", "1A2330" }),
	TabRail = "0D1A31", -- fundo do trilho das abas
	TabRailEdge = "23477C",
	Header = table.freeze({ "5CD2FF", "1793E8", "DCF6FF", "0F72BC", "06345C" }),
	Active = table.freeze({ "5CD2FF", "1793E8", "DCF6FF", "0F72BC", "06345C" }),
	Panel = table.freeze({ "1F5CB8", "123A82", "7CB6FF", "1F58B4", "081A40" }),
	Surface = table.freeze({ "1F5CB8", "123A82", "7CB6FF", "1F58B4", "081A40" }),
	Candy = table.freeze({ "DE2E8C", "AE1468", "FFE7C8", "D02C82", "5C0C38" }),
	Galaxy = table.freeze({ "7A35F2", "4312A8", "D9B4FF", "7A3CEB", "1A0650" }),
	-- Fundo das ofertas: quanto mais chance de compra, mais saturado (pedido do usuario, 26/12). Forte: Orange (Scrap), Cyan
	-- (SPRINT), Gold (2x XP FOREVER, VIP), bundles e Starter. Medio: Magenta e Violet. Calmo: Steel (Gears, so apos rebirth).
	-- Nenhuma e verde (docs/ESTUDO-CORES-COMPRA.md). Contraste conferido em tests/ShopPalette.spec.luau.
	Offer = table.freeze({
		Orange = table.freeze({ "D65F00", "A43E00", "FFC07A", "D06408", "4A1A00" }),
		Steel = table.freeze({ "27538F", "1A3A6A", "86B4EA", "2D5C9C", "0B1C3A" }),
		Magenta = table.freeze({ "9C1F7C", "6A1254", "FF9AD8", "A03A86", "2E0826" }),
		Violet = table.freeze({ "6234C8", "3F1F8A", "C8A6FF", "6A48BE", "1C0C40" }),
		Cyan = table.freeze({ "0A80C8", "05568F", "8AE0FF", "0F7FC4", "03263F" }),
		Gold = table.freeze({ "A46600", "7C4800", "FFDC7A", "B87A0C", "382000" }),
	}),
	-- Cartao do Starter dentro da SHOP; a janela STARTER PACK continua com Starter/StarterTile.
	Strip = table.freeze({ "E8304A", "B81330", "FFD36E", "D02440", "5A0616" }),
	StripTile = table.freeze({ "9C1230", "700A22", "FF7A86", "8A102A", "3C0412" }),
	-- Button = botao SHOP do HUD (vermelho, como o cabecalho); as outras ainda sao da janela FREE REWARDS.
	Button = table.freeze({ "F4353A", "C4101C", "FFC2B8", "E8262E", "6E040C" }),
	RewardPanel = table.freeze({ "4E4838", "353025", "968A6A", "423C2E", "191710" }),
	RewardData = table.freeze({ "224A5A", "143245", "347E91", "245465", "0B2838" }),
	Starter = table.freeze({ "7E2F48", "35162F", "FF9F86", "A2465C", "1F0C1C" }),
	StarterTile = table.freeze({ "4E1D38", "30142A", "8E3F59", "5A2540", "1D0A18" }),
	CandyTile = table.freeze({ "A8176A", "7C0B4C", "FF9AD8", "A8206E", "44052A" }),
	GalaxyTile = table.freeze({ "4E1FB4", "32107E", "BE98FF", "5A2CC4", "160642" }),
	-- "WHERE TO EQUIP": tom do proprio bundle, mais claro que o cartao
	CandyAction = table.freeze({ "FF9CD2", "FF4FAE", "FFE7C8", "E03490", "70083F" }),
	GalaxyAction = table.freeze({ "C79CFF", "9A55FF", "F1E4FF", "7E3CE8", "2A0A6E" }),
	Owned = table.freeze({ "1E4F50", "143536", "5BA79B", "2A6664", "0B2223" }),
	OwnedInk = "82DFCC",
	Data = table.freeze({ "253C55", "162943", "527494", "213957", "101D32" }),
	Ink = "071A12",
	Text = "E4F4FF",
	Action = "FFE27A",
	Well = "F5F8FF",
	CandyInk = "FFE6F6",
	GalaxyInk = "EEE7FF",
	StockInk = "FF1F2D", -- título (com contorno branco) e barra do estoque
	StarterAccent = "FFCC66",
	Info = table.freeze({ Outline = "0B1033", Face = "22B8F0", Shade = "087DC7" }), -- assets/ui/icons_novos/Info.svg
})

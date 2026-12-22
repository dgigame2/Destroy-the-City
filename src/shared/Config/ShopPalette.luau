--!strict
-- A face verde indica uma compra disponivel; dados e navegacao nao disputam a cor do preco.
return table.freeze({
	Buy = table.freeze({ "53E878", "2BC45D", "AAEDB6", "25894B", "12402B" }),
	Blocked = table.freeze({ "526179", "46536B", "8291A8", "303C50", "242E42" }),
	Header = table.freeze({ "F4353A", "C4101C", "FFC2B8", "E8262E", "6E040C" }),
	Active = table.freeze({ "E8431C", "B82A08", "FFE27A", "D93A10", "5E1400" }),
	Panel = table.freeze({ "DB2432", "A60E1E", "FF9A8E", "C41C2A", "4A040C" }),
	Surface = table.freeze({ "A51424", "7A0A18", "FF7A72", "96101E", "3E0209" }),
	Candy = table.freeze({ "E0218A", "B00C70", "FFA6DE", "CC1A80", "5C083C" }),
	Galaxy = table.freeze({ "8340FF", "5A20D8", "D6C4FF", "7036EC", "2E0E80" }),
	-- Fundo das ofertas: uma cor viva por produto; o texto branco se apoia no contorno escuro, o botao verde segue mais claro.
	-- Nenhuma e verde (docs/ESTUDO-CORES-COMPRA.md). Contraste conferido em tests/ShopPalette.spec.luau.
	Offer = table.freeze({
		Orange = table.freeze({ "CF5A05", "9E3D00", "FFC070", "C25000", "5A2200" }),
		Steel = table.freeze({ "2F6BE0", "1C45A8", "A9C8FF", "2860CC", "0E2560" }),
		Magenta = table.freeze({ "D6249F", "99106F", "FF9ADD", "BE1C8C", "56063E" }),
		Violet = table.freeze({ "8438E8", "581DAE", "D0B0FF", "7430D0", "2E0A66" }),
		Cyan = table.freeze({ "0A7FBC", "055A8C", "7FE4FF", "0A74AC", "03304E" }),
		Gold = table.freeze({ "9E6200", "784600", "FFE27A", "945A00", "422600" }),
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
	CandyTile = table.freeze({ "9E0F62", "74094A", "FF86CC", "8C0E58", "40042A" }),
	GalaxyTile = table.freeze({ "4A1CA8", "33127A", "A987FF", "421A96", "1A0848" }),
	-- "WHERE TO EQUIP": tom do proprio bundle, mais claro que o cartao
	CandyAction = table.freeze({ "FF7CC8", "F23FA6", "FFE0F4", "FF5CB8", "7A0A50" }),
	GalaxyAction = table.freeze({ "BC94FF", "9560FF", "F0E8FF", "A678FF", "2E0E80" }),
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
})

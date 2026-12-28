--!strict
-- Fundo das janelas: o mesmo cinza da SHOP com um leve tom da cor de cada uma. Botões e ícones não usam isto.
-- topo, base, borda em cima, borda embaixo, lábio. Tile = abas inativas e cartões de base.
return table.freeze({
	Neutral = table.freeze({ "1B3C6B", "101D32", "6D9AD6", "23477C", "08111F" }),
	Index = table.freeze({ "1B3C6B", "101D32", "6D9AD6", "23477C", "08111F" }),
	IndexTile = table.freeze({ "25508A", "17335C", "7FB0EA", "2A568F", "0A1730" }),
	Objects = table.freeze({ "1B3C6B", "101D32", "6D9AD6", "23477C", "08111F" }),
	ObjectsTile = table.freeze({ "25508A", "17335C", "7FB0EA", "2A568F", "0A1730" }),
	Settings = table.freeze({ "1B3C6B", "101D32", "6D9AD6", "23477C", "08111F" }),
	SettingsTile = table.freeze({ "25508A", "17335C", "7FB0EA", "2A568F", "0A1730" }),
	-- FREE SKIN: azul limpo, sem o marrom do REWARDS
	FreeSkin = table.freeze({ "4A8FEA", "2F6CC6", "B5DAFF", "2B62B5", "0B2350" }),
	FreeSkinTile = table.freeze({ "2F67BD", "234F96", "8FC0FF", "2656A3", "0A1D42" }),
	Rewards = table.freeze({ "1B3C6B", "101D32", "6D9AD6", "23477C", "08111F" }),
	RewardsTile = table.freeze({ "25508A", "17335C", "7FB0EA", "2A568F", "0A1730" }),
	RewardsDay = table.freeze({ "25508A", "17335C", "7FB0EA", "2A568F", "0A1730" }), -- DAY 1-6 (login)
	RewardsDone = table.freeze({ "1D5A4C", "123A33", "5FBFA8", "17493F", "08201B" }), -- prêmio já pego
	RewardsBig = table.freeze({ "F2A312", "B96A00", "FFE9A6", "8F5200", "3D2200" }), -- último dia: prêmio grande
})

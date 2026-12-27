--!strict
-- Fundo das janelas: o mesmo cinza da SHOP com um leve tom da cor de cada uma. Botões e ícones não usam isto.
-- topo, base, borda em cima, borda embaixo, lábio. Tile = abas inativas e cartões de base.
return table.freeze({
	Neutral = table.freeze({ "56565E", "3C3C43", "8A8A96", "46464E", "1B1B1F" }),
	Index = table.freeze({ "5A5268", "3F384B", "9388A8", "4A425A", "1D1924" }),
	IndexTile = table.freeze({ "453E52", "2F2A3A", "8478A0", "3A3346", "17141D" }),
	Objects = table.freeze({ "4D5868", "353E4B", "8497B0", "414C5C", "181D24" }),
	ObjectsTile = table.freeze({ "3B4554", "28303B", "7488A2", "343E4C", "12171D" }),
	Settings = table.freeze({ "575A5E", "3D3F43", "8F9398", "484B4F", "1B1C1E" }),
	SettingsTile = table.freeze({ "43464A", "2D2F32", "7F8388", "383A3E", "141516" }),
	-- FREE SKIN: azul limpo, sem o marrom do REWARDS
	FreeSkin = table.freeze({ "4A8FEA", "2F6CC6", "B5DAFF", "2B62B5", "0B2350" }),
	FreeSkinTile = table.freeze({ "2F67BD", "234F96", "8FC0FF", "2656A3", "0A1D42" }),
	Rewards = table.freeze({ "645D4B", "474133", "A89C7C", "544D3C", "221F17" }),
	RewardsTile = table.freeze({ "4E4838", "353025", "968A6A", "423C2E", "191710" }),
	RewardsDay = table.freeze({ "2F7FD6", "1C559C", "9AD0FF", "17447E", "0A1F3D" }), -- DAY 1-6 (login)
	RewardsBig = table.freeze({ "F2A312", "B96A00", "FFE9A6", "8F5200", "3D2200" }), -- último dia: prêmio grande
})

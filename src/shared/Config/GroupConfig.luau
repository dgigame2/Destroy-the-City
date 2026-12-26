--!strict
-- Grupo do Roblox: pop-up JOIN THE GROUP (Ui/GroupMenu) e bônus de XP de quem é membro (server/GroupBoost).
-- O prêmio é só pelo grupo: like e favorito não podem ser premiados.
return table.freeze({
	Id = 222128729,
	Name = "Big Twister Studios",
	XpMult = 1.5, -- multiplica por cima de compras, amigos e eventos, enquanto for membro
	IdleSeconds = 10, -- parado e sem apertar nada nem apanhar; menor que TutorialConfig.IdleSeconds (a seta espera)
	-- depois do JOIN o site pode demorar a mostrar o novo membro
	ConfirmTries = 8,
	ConfirmEvery = 4,
	LoadTries = 5, -- ao entrar, só quando a consulta falha
})

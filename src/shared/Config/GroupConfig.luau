--!strict
-- Grupo do Roblox: pop-up JOIN THE GROUP (Ui/GroupMenu) e AUTO SKILL de quem é membro (server/GroupBoost).
-- O prêmio é só pelo grupo: like e favorito não podem ser premiados.
return table.freeze({
	Id = 222128729,
	Name = "Big Twister Studios",
	AutoEvery = 0.5, -- s entre as tentativas do AUTO SKILL (o servidor confere a recarga)
	AutoAfterEvolve = 1, -- s de espera depois que a animação de evoluir acaba (30/12)
	AfterRebirth = 3, -- s de tela livre depois do 1º rebirth até o pop-up
	-- depois do JOIN o site pode demorar a mostrar o novo membro
	ConfirmTries = 8,
	ConfirmEvery = 4,
	LoadTries = 5, -- ao entrar, só quando a consulta falha
})

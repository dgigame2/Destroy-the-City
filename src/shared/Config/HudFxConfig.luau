--!strict
-- Movimento sutil do HUD da partida (client/Ui/HudFx). Tempos em s; medidas em px.
return table.freeze({
	-- brilho diagonal ocasional; Step defasa um elemento do outro
	Sheen = table.freeze({ Time = 0.7, Every = 6, Step = 0.9, Steps = 7, Clear = 0.6, Angle = 20 }),
	Enter = table.freeze({ From = 0.6, Time = 0.35, Step = 0.05 }),
	Idle = table.freeze({ Every = 5, Step = 0.8, Tilt = 9, Time = 0.14 }),
	-- XP FOREVER: o ícone agacha, salta dando uma volta e cai com faíscas
	Leap = table.freeze({ Every = 4, Height = 26, Crouch = 0.12, Up = 0.24, Down = 0.2, Squash = 0.86 }),
	Burst = table.freeze({ Count = 8, Size = 9, Reach = 46, Time = 0.5, Color = "FFE27A" }),
	-- batida do SKIP LVL: cresce, volta e descansa; o texto vem um pouco atrás. ShineEvery = brilho a cada N batidas
	Beat = table.freeze({
		Scale = 1.08,
		Text = 1.06,
		Lag = 0.06,
		Up = 0.35,
		Down = 0.55,
		Rest = 0.7,
		ShineEvery = 4,
		Delay = 1, -- s entre o botão aparecer (pulinho com faíscas) e a 1ª batida
	}),
})

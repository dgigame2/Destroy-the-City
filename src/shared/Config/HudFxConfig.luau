--!strict
-- Movimento sutil do HUD da partida (client/Ui/HudFx). Tempos em s; medidas em px.
return table.freeze({
	-- brilho diagonal ocasional; Step defasa um elemento do outro
	Sheen = table.freeze({ Time = 0.7, Every = 6, Step = 0.9, Steps = 7, Clear = 0.6, Angle = 20 }),
	Enter = table.freeze({ From = 0.6, Time = 0.35, Step = 0.05 }),
	Idle = table.freeze({ Every = 5, Step = 0.8, Tilt = 9, Time = 0.14 }),
	Burst = table.freeze({ Count = 8, Size = 9, Reach = 46, Time = 0.5, Color = "FFE27A" }),
	ReadyMin = 3, -- recarga mais curta que isto não comemora quando fica pronta
})

--!strict
-- Cada oferta tem identidade propria; verde continua reservado para o preco compravel.
export type Medal = {
	Shadow: string,
	Rim: { string },
	Field: { string },
	Stud: string,
	Rays: { string },
	Hue: number, -- cor base do sunburst de fora (0..1); o arco-íris abre a partir dela
}

local legacy: Medal = table.freeze({
	Shadow = "201125",
	Rim = table.freeze({ "FFF0AA", "B26923", "6C3641" }),
	Field = table.freeze({ "E7943C", "994620", "261B31" }),
	Stud = "F9BB67",
	Rays = table.freeze({ "FFE8A2", "FFC75D" }),
	Hue = 0.11,
})

local starter: Medal = table.freeze({
	Shadow = "260F29",
	Rim = table.freeze({ "FFD9B1", "F58473", "843552" }),
	Field = table.freeze({ "FB9D83", "DC666B", "4B1C43" }),
	Stud = "FDC2A3",
	Rays = table.freeze({ "FFE0B8", "FF997F" }),
	Hue = 0.97,
})

local skip: Medal = table.freeze({
	Shadow = "191536",
	Rim = table.freeze({ "DFD1FF", "A984FA", "54429A" }),
	Field = table.freeze({ "BAA1FF", "7652D6", "27205C" }),
	Stud = "D3BAFF",
	Rays = table.freeze({ "ECE2FF", "B09AFF" }),
	Hue = 0.72,
})

return table.freeze({
	Legacy = legacy,
	Starter = table.freeze({
		Medal = starter,
		Shell = table.freeze({ "FFA283", "E97872", "9D3D59", "33203D" }),
		Nameplate = table.freeze({ "A92D50", "8A2546", "6B1E3E", "4A152E" }),
		TitleInk = "FFE7D1",
		Hero = table.freeze({ "471D3F", "AE4B57", "281536" }),
	}),
	Candy = table.freeze({
		Hero = table.freeze({ "7A0B4E", "FF5CB8", "5A0638" }),
		Rays = table.freeze({ "FFE0F4", "FF8FD6" }),
		Shadow = "3A0424",
	}),
	Galaxy = table.freeze({
		Hero = table.freeze({ "2A0E70", "A05CFF", "1C0850" }),
		Rays = table.freeze({ "EDE2FF", "B98CFF" }),
		Shadow = "12043A",
	}),
	FreeSkin = table.freeze({
		Hero = table.freeze({ "1C5FB4", "7CC4FF", "124684" }),
		Rays = table.freeze({ "F0F9FF", "9AD4FF" }),
		Shadow = "0A1D42",
	}),
	Skip = table.freeze({
		Medal = skip,
		Shell = table.freeze({ "BEA7FF", "9B76F4", "6545BE", "302464" }),
		Nameplate = table.freeze({ "6A45C8", "5A38B0", "462B90", "2F1E66" }),
		TitleInk = "F2E9FF",
	}),
})

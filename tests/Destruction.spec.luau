-- Etapa 2 (destruição): tiers de qualidade, LOD por chunk com histerese e destroços pela semente.
local Quality = require("../src/shared/Logic/Quality")
local QualityConfig = require("../src/shared/Config/QualityConfig")
local Wreck = require("../src/shared/Logic/Wreck")
local WreckConfig = require("../src/shared/Config/WreckConfig")
local Templates = require("../src/shared/Buildings/Templates")
local Feedback = require("../src/shared/Config/FeedbackConfig")
local Shake = require("../src/shared/Logic/Shake")

return function(t)
	local q = QualityConfig

	t.test("tier: celular (toque sem teclado) = Low; PC = padrão; FPS baixo = Low; escolha do menu vence", function()
		t.equal(Quality.pick(true, false, nil, nil, q), "Low")
		t.equal(Quality.pick(false, true, nil, nil, q), q.Default)
		t.equal(Quality.pick(true, true, 60, nil, q), q.Default) -- tablet com teclado
		t.equal(Quality.pick(false, true, 20, nil, q), "Low")
		t.equal(Quality.pick(false, true, 40, nil, q), "Medium") -- PC fraco: Medium, não Low
		t.equal(Quality.pick(false, true, 60, nil, q), q.Default)
		t.equal(Quality.pick(true, false, 20, "High", q), "High")
		t.equal(Quality.pick(false, true, nil, "Inexistente", q), q.Default)
	end)

	t.test("tiers: orçamentos crescem de Low para High (AUDITORIA §8.4)", function()
		local prev = nil
		for _, name in q.Order do
			local tier = q.Tiers[name]
			t.truthy(tier ~= nil, name)
			t.truthy(tier.Near < tier.Mid)
			t.truthy(tier.Particles > 0 and tier.Particles <= 1)
			if prev then
				t.truthy(tier.FlyingPieces >= prev.FlyingPieces)
				t.truthy(tier.Near >= prev.Near)
				t.truthy(tier.Collapses >= prev.Collapses)
				t.truthy(tier.MaxOthers >= prev.MaxOthers)
			end
			prev = tier
		end
		-- teto do Low da auditoria: <= 20 pedaços voando
		t.truthy(q.Tiers.Low.FlyingPieces <= 20)
	end)

	t.test("chunk: posição -> chunk e chave únicas, inclusive negativas", function()
		local cx, cz = Quality.chunkOf(-1, 130, 128)
		t.equal(cx, -1)
		t.equal(cz, 1)
		local seen = {}
		for x = -3, 3 do
			for z = -3, 3 do
				local k = Quality.chunkKey(x, z)
				t.falsy(seen[k])
				seen[k] = true
			end
		end
		t.near(Quality.chunkDistance(0, 0, 64, 64, 128), 0)
	end)

	t.test("LOD: perto = Near, médio = Mid, longe = Far", function()
		t.equal(Quality.band(100, nil, 140, 280, 0.12, 0), "Near")
		t.equal(Quality.band(200, nil, 140, 280, 0.12, 0), "Mid")
		t.equal(Quality.band(400, nil, 140, 280, 0.12, 0), "Far")
		-- o chunk conta pela borda: centro a 180 com meia diagonal de 90 ainda é Near
		t.equal(Quality.band(180, nil, 140, 280, 0.12, 90), "Near")
	end)

	t.test("LOD: histerese — afastar um pouco da borda não troca; aproximar troca na hora", function()
		t.equal(Quality.band(145, "Near", 140, 280, 0.12, 0), "Near") -- 145 < 140 x 1.12
		t.equal(Quality.band(160, "Near", 140, 280, 0.12, 0), "Mid")
		t.equal(Quality.band(300, "Mid", 140, 280, 0.12, 0), "Mid") -- 300 < 280 x 1.12
		t.equal(Quality.band(330, "Mid", 140, 280, 0.12, 0), "Far")
		t.equal(Quality.band(139, "Mid", 140, 280, 0.12, 0), "Near")
		t.equal(Quality.band(279, "Far", 140, 280, 0.12, 0), "Mid")
		-- pulo grande (teleporte): de Near direto para Far
		t.equal(Quality.band(900, "Near", 140, 280, 0.12, 0), "Far")
	end)

	t.test("LOD de longe: malha média, mínima e PNG reto, com folga ao afastar", function()
		local steps = { 420, 700 }
		t.equal(Quality.step(300, nil, steps, 0.12, 1), 1)
		t.equal(Quality.step(500, nil, steps, 0.12, 1), 2)
		t.equal(Quality.step(900, nil, steps, 0.12, 1), 3)
		t.equal(Quality.step(900, nil, steps, 0.12, 2), 2) -- prédio alto segura a malha por mais tempo
		t.equal(Quality.step(450, 1, steps, 0.12, 1), 1) -- 450 < 420 x 1.12
		t.equal(Quality.step(480, 1, steps, 0.12, 1), 2)
		t.equal(Quality.step(720, 1, steps, 0.12, 1), 2) -- não pula para o PNG dentro da folga
		t.equal(Quality.step(750, 2, steps, 0.12, 1), 2)
		t.equal(Quality.step(410, 3, steps, 0.12, 1), 1)
	end)

	t.test("detalhe: peça pequena some no Mid, grande fica", function()
		t.truthy(Quality.isDetail(1, 1, 1, q.DetailVolume))
		t.falsy(Quality.isDetail(4, 4, 4, q.DetailVolume))
	end)

	t.test(
		"destroço: mesma construção = mesmo destroço (todo cliente igual), variantes 1..3, giro de 90°",
		function()
			for id = 1, 200 do
				local a = Wreck.pick(id, "House", 12, 12, WreckConfig)
				local b = Wreck.pick(id, "House", 12, 12, WreckConfig)
				t.equal(a.Variant, b.Variant)
				t.equal(a.Rotation, b.Rotation)
				t.equal(a.Mirror, b.Mirror)
				t.truthy(a.Variant >= 1 and a.Variant <= WreckConfig.Variants)
				t.truthy(a.Rotation % 90 == 0 and a.Rotation < 360)
			end
		end
	)

	t.test("destroço: as variantes, giros e espelhos aparecem todos (sorteio espalhado)", function()
		local variants, rotations, mirrors = {}, {}, {}
		for id = 1, 300 do
			local p = Wreck.pick(id, "House", 12, 12, WreckConfig)
			variants[p.Variant] = true
			rotations[p.Rotation] = true
			mirrors[p.Mirror] = true
		end
		for v = 1, WreckConfig.Variants do
			t.truthy(variants[v], `variante {v}`)
		end
		for _, r in { 0, 90, 180, 270 } do
			t.truthy(rotations[r], `giro {r}`)
		end
		t.truthy(mirrors[true] and mirrors[false])
	end)

	t.test("destroço: tamanho pelo footprint e família pelo nome", function()
		t.equal(Wreck.size(10, 10, WreckConfig), "P")
		t.equal(Wreck.size(20, 20, WreckConfig), "M")
		t.equal(Wreck.size(30, 40, WreckConfig), "G")
		t.equal(Wreck.size(60, 60, WreckConfig), "GG")
		t.equal(Wreck.family("Office", WreckConfig), "Commercial")
		t.equal(Wreck.family("FactoryHall", WreckConfig), "Industrial")
		t.equal(Wreck.family("ControlTower", WreckConfig), "Industrial")
		t.equal(Wreck.family("House", WreckConfig), "Residential")
	end)

	t.test("destroço: as 3 famílias e os 4 tamanhos aparecem nas construções do jogo", function()
		local families, sizes = {}, {}
		for name, template in Templates do
			if template.Footprint and template.Tier >= 3 then
				families[Wreck.family(name, WreckConfig)] = true
				sizes[Wreck.size(template.Footprint[1], template.Footprint[2], WreckConfig)] = true
			end
		end
		for _, f in { "Residential", "Commercial", "Industrial" } do
			t.truthy(families[f], f)
		end
		for _, s in WreckConfig.Sizes do
			t.truthy(sizes[s.Name], s.Name)
		end
	end)

	t.test("desabamento: começa parado, termina afundado e inclinado, nunca passa do fim", function()
		local c = WreckConfig.Collapse
		local s0, a0 = Wreck.collapse(0, 30, c.MaxTilt, c.Sink)
		t.equal(s0, 0)
		t.equal(a0, 0)
		local s1, a1 = Wreck.collapse(1, 30, c.MaxTilt, c.Sink)
		t.near(s1, 30 * c.Sink)
		t.near(a1, c.MaxTilt)
		local s2 = Wreck.collapse(5, 30, c.MaxTilt, c.Sink)
		t.near(s2, s1)
		t.truthy(c.Seconds < 1) -- goat: explosão/efeito < 1 s
	end)

	t.test("pedaços: sobem, caem e param no chão, sem andar depois", function()
		local piece = { Vx = 5, Vy = 9, Vz = -3, Ox = 0, Oz = 0 }
		local g = WreckConfig.Crumble.Gravity
		local _, y1 = Wreck.piece(piece, 0.05, g, 4)
		t.truthy(y1 > 4)
		local x2, y2, _, landed = Wreck.piece(piece, 10, g, 4)
		t.equal(y2, 0)
		t.truthy(landed)
		t.near((Wreck.piece(piece, 20, g, 4)), x2)
	end)

	t.test("todo objeto da cidade quebra em vários pedaços que enchem o volume dele", function()
		for name, template in require("../src/shared/Buildings/Templates") :: any do
			local sizes, total = {}, 0
			for _, b in template.Boxes do
				table.insert(sizes, b.Size)
				total += b.Size[1] * b.Size[2] * b.Size[3]
			end
			for _, count in { 3, 4, 6, 12 } do
				local volume = 0
				local list = Wreck.split(sizes, count)
				if #list ~= count then
					error(`{name}: {#list} pedaços, esperado {count}`)
				end
				for _, s in list do
					local source = sizes[s.Source]
					volume += s.Size[1] * s.Size[2] * s.Size[3]
					for axis = 1, 3 do -- cada pedaço fica dentro da parte de onde saiu
						t.truthy(s.Size[axis] > 0)
						t.truthy(math.abs(s.Shift[axis]) + s.Size[axis] / 2 <= source[axis] / 2 + 1e-6)
					end
				end
				t.truthy(volume <= total + 1e-3)
				if #sizes <= count then
					t.near(volume / total, 1)
				end
			end
		end
	end)

	t.test("skill grande: os pedaços se dividem entre os objetos em vez de o resto cair inteiro", function()
		local c = WreckConfig.Crumble
		for name, total in c.Max :: any do
			local want = (WreckConfig.Torn.Pieces :: any)[name]
			t.equal(Wreck.share(want, total, total, c.MinPieces), want)
			local room, objects = total, 0
			while true do
				local n = Wreck.share(want, room, total, c.MinPieces)
				if n == 0 then
					break
				end
				t.truthy(n >= c.MinPieces and n <= want and n <= room)
				room -= n
				objects += 1
			end
			t.truthy(objects >= (if name == "High" then 45 elseif name == "Medium" then 30 else 7))
		end
	end)

	t.test("pedir um pedaço só devolve a maior parte", function()
		local list = Wreck.split({ { 1, 1, 1 }, { 4, 2, 1 } }, 1)
		t.equal(#list, 1)
		t.equal(list[1].Source, 2)
		t.equal(#Wreck.split({}, 4), 0)
	end)

	t.test(
		"destroço do avião: peças do casco e da cauda, dentro do terreno e sempre iguais para a mesma semente",
		function()
			local Ruins = require("../src/shared/Logic/Ruins")
			local a, b = Ruins.plane(30, 28, 7), Ruins.plane(30, 28, 7)
			t.equal(#a, #b)
			local roles = {}
			for i, box in a do
				roles[box.Role] = true
				t.equal(box.Pos[1], b[i].Pos[1])
				t.truthy(math.abs(box.Pos[1]) <= 15 and math.abs(box.Pos[3]) <= 14, "dentro do terreno")
				t.truthy(box.Pos[2] > 0, "acima do chão")
			end
			t.truthy(roles.RubbleWhite and roles.RubbleBlue and roles.RubbleDark, "casco, cauda e queimado")
		end
	)

	t.test("veículos: cada peça fica dentro do modelo e o celular fraco já mostra lataria e rodas", function()
		local MatchCity = require("../src/shared/Logic/MatchCity")
		for name, list in WreckConfig.Vehicles do
			local min, max = MatchCity.bounds(Templates[name])
			local seen = {}
			for i, piece in list do
				for axis = 1, 3 do
					local half = piece.Size[axis] / 2
					t.truthy(piece.Pos[axis] - half >= min[axis] - 0.1, `{name} {i} dentro`)
					t.truthy(piece.Pos[axis] + half <= max[axis] + 0.1, `{name} {i} dentro`)
				end
				t.truthy(WreckConfig.VehicleColors[piece.Role], piece.Role)
				if i <= WreckConfig.Torn.Pieces.Low then
					seen[piece.Role] = true
				end
			end
			t.truthy(seen.Body and seen.Tire)
		end
	end)

	t.test("pedaços da parede: enchem o volume, dentro dele, sem passar do teto", function()
		for _, count in { 1, 2, 6, 7, 10, 11 } do
			for id = 1, 20 do
				local list = Wreck.chunks(id, 12, 9, 8, count)
				t.truthy(#list >= 1 and #list <= count)
				local volume = 0
				for _, c in list do
					volume += c.W * c.H * c.D
					t.truthy(math.abs(c.X) + c.W / 2 <= 6 + 1e-6 and math.abs(c.Z) + c.D / 2 <= 4 + 1e-6)
					t.truthy(c.Y - c.H / 2 >= -1e-6 and c.Y + c.H / 2 <= 9 + 1e-6)
				end
				t.near(volume, 12 * 9 * 8)
			end
		end
	end)

	t.test("som e tremida pelo tamanho: pequeno agudo e leve, grande grave e forte", function()
		local cfg = Feedback.Tornado.BySize :: any
		local smallPitch, smallForce = Shake.bySize(1, cfg)
		local bigPitch, bigForce = Shake.bySize(500, cfg)
		t.near(smallPitch, cfg.Pitch[1])
		t.near(bigPitch, cfg.Pitch[2])
		t.truthy(smallPitch > bigPitch and smallForce < bigForce)
	end)
end

-- Fachadas das caixas de longe (LOD Far): desenha os 4 lados e o teto de cada modelo (blocos do Templates,
-- vista ortogonal de fora, cores da paleta do mapa 1) num atlas PNG pequeno por modelo.
-- Atlas: casas lado a lado (Logic/FacadeLayout: 4 lados + teto nas 4 rotações); cada casa tem Slot x Slot px
-- de desenho + Pad px de borda repetida (o filtro da textura não puxa cor da casa vizinha).
-- A parede ("Wall") sai BRANCA: o CityClient tinge a textura com a cor de parede do mapa/variante.
-- Fora do modelo fica transparente (a caixa é invisível, então o recorte do prédio aparece).
-- Uso: lune run facades [test]  ->  assets/facades/png/<Template>.png  (test: atlas de teste de orientação)
-- Depois: enviar os PNG ao Roblox e colar os ids em src/shared/Config/FacadeConfig.luau.
-- shortcut: cores (fora a parede) da variante 1 do mapa 1; se outro mapa destoar, gerar um atlas por mapa.

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")

local Templates = require("../src/shared/Buildings/Templates")
local MapConfig = require("../src/shared/Config/MapConfig")
local FacadeLayout = require("../src/shared/Logic/FacadeLayout")

local MIN_HEIGHT = 4 -- igual ao IMPOSTOR_MIN_HEIGHT do CityClient
local OUT = "assets/facades/png"
local SLOT, PAD, COUNT = FacadeLayout.Slot, FacadeLayout.Pad, FacadeLayout.Count

local VARIANT_GROUP = { RoofTop = "Roof", Leaves2 = "Leaves", Stripe = "Awning", CapSpot = "Cap" }

-- CRC32 e PNG RGBA mínimos
local crcTable = {}
for n = 0, 255 do
	local c = n
	for _ = 1, 8 do
		c = if bit32.band(c, 1) ~= 0 then bit32.bxor(0xEDB88320, bit32.rshift(c, 1)) else bit32.rshift(c, 1)
	end
	crcTable[n] = c
end
local function crc(s: string): number
	local c = 0xFFFFFFFF
	for i = 1, #s do
		c = bit32.bxor(crcTable[bit32.band(bit32.bxor(c, string.byte(s, i)), 0xFF)], bit32.rshift(c, 8))
	end
	return bit32.bxor(c, 0xFFFFFFFF)
end
local function chunk(kind: string, data: string): string
	return string.pack(">I4", #data) .. kind .. data .. string.pack(">I4", crc(kind .. data))
end
local function png(w: number, h: number, px: { { string } }): string
	local raw = {}
	for y = 1, h do
		table.insert(raw, "\0" .. table.concat(px[y]))
	end
	local ihdr = string.pack(">I4I4BBBBB", w, h, 8, 6, 0, 0, 0)
	return "\137PNG\r\n\26\n"
		.. chunk("IHDR", ihdr)
		.. chunk("IDAT", serde.compress("zlib", table.concat(raw)))
		.. chunk("IEND", "")
end

local CLEAR = "\0\0\0\0"
local function rgba(c: { number }): string
	return string.char(c[1], c[2], c[3], 255)
end

-- Monta o atlas: draw(slot, s, t) devolve o pixel no ponto (s, t) da casa, s e t de 0 a 1 (t = 0 em cima).
local function atlas(draw: (number, number, number) -> string): string
	local w, h = COUNT * (SLOT + 2 * PAD), SLOT + 2 * PAD
	local px = {}
	for y = 1, h do
		local row = table.create(w)
		local sy = math.clamp(y - PAD, 1, SLOT) -- borda: repete o pixel da beirada
		for slot = 1, COUNT do
			for x = 1, SLOT + 2 * PAD do
				local sx = math.clamp(x - PAD, 1, SLOT)
				table.insert(row, draw(slot, (sx - 0.5) / SLOT, (sy - 0.5) / SLOT))
			end
		end
		px[y] = row
	end
	return png(w, h, px)
end

fs.writeDir(OUT)

if process.args[1] == "test" then
	-- cada casa numa cor, com um quadrado preto no canto de cima à esquerda (mostra giro e espelho)
	local colors = {
		{ 220, 40, 40 },
		{ 40, 180, 40 },
		{ 40, 80, 220 },
		{ 230, 200, 30 },
		{ 200, 60, 200 },
		{ 40, 200, 200 },
		{ 120, 120, 120 },
		{ 255, 140, 0 },
	}
	fs.writeFile(
		`{OUT}/_test.png`,
		atlas(function(slot, s, t)
			return if s < 0.3 and t < 0.3 then rgba({ 0, 0, 0 }) else rgba(colors[slot])
		end)
	)
	print("ok _test.png")
	return
end

local palette = MapConfig[1].Palette
local count = 0
for name, t in Templates :: any do
	if type(t) ~= "table" or t.Boxes == nil then
		continue
	end
	local lo, hi = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
	for _, b in t.Boxes do
		for a = 1, 3 do
			lo[a] = math.min(lo[a], b.Pos[a] - b.Size[a] / 2)
			hi[a] = math.max(hi[a], b.Pos[a] + b.Size[a] / 2)
		end
	end
	if hi[2] - lo[2] < MIN_HEIGHT then
		continue
	end
	-- cor de cada bloco, igual ao Builder.build (sal +7 por grupo de papel, na ordem dos blocos)
	local roleVariant, salt, colors = {}, 0, {}
	for i, b in t.Boxes do
		local key = VARIANT_GROUP[b.Role] or b.Role
		if roleVariant[key] == nil then
			salt += 7
			roleVariant[key] = 1 + salt
		end
		local options = palette[b.Role]
		colors[i] = if b.Role == "Wall"
			then { 255, 255, 255 }
			elseif options then options[(roleVariant[key] % #options) + 1]
			else nil
	end
	-- o bloco mais "para fora" na direção `axis`/`sign` que cobre o ponto (a1, a2) dos outros dois eixos
	local function cast(axis: number, sign: number, ua: number, u: number, va: number, v: number): string
		local best, bestDepth = nil, -math.huge
		for i, b in t.Boxes do
			local p, z = b.Pos, b.Size
			if b.Role ~= "Light" and math.abs(u - p[ua]) <= z[ua] / 2 and math.abs(v - p[va]) <= z[va] / 2 then
				local depth = (p[axis] + z[axis] / 2 * sign) * sign
				if depth > bestDepth then
					best, bestDepth = i, depth
				end
			end
		end
		local c = best and colors[best]
		return if c then rgba(c) else CLEAR
	end
	local function lerp(a: number, b: number, s: number): number
		return a + (b - a) * s
	end
	fs.writeFile(
		`{OUT}/{name}.png`,
		atlas(function(slot, s, tt)
			local face = FacadeLayout.Faces[slot]
			if face then
				local ua = face.U
				local u = if face.USign > 0 then lerp(lo[ua], hi[ua], s) else lerp(hi[ua], lo[ua], s)
				return cast(face.Axis, face.Sign, ua, u, 2, lerp(hi[2], lo[2], tt))
			end
			-- teto: (s, tt) no mundo (footprint girado), volta para o modelo com a rotação inversa
			local r = math.rad((slot - 5) * 90)
			local c, sn = math.cos(r), math.sin(r)
			local wlo, whi = { math.huge, math.huge }, { -math.huge, -math.huge }
			for _, px in { lo[1], hi[1] } do
				for _, pz in { lo[3], hi[3] } do
					local wx, wz = px * c + pz * sn, -px * sn + pz * c
					wlo[1], whi[1] = math.min(wlo[1], wx), math.max(whi[1], wx)
					wlo[2], whi[2] = math.min(wlo[2], wz), math.max(whi[2], wz)
				end
			end
			local wx = if FacadeLayout.TopUSign > 0 then lerp(wlo[1], whi[1], s) else lerp(whi[1], wlo[1], s)
			local wz = if FacadeLayout.TopVSign > 0 then lerp(wlo[2], whi[2], tt) else lerp(whi[2], wlo[2], tt)
			local mx, mz = wx * c - wz * sn, wx * sn + wz * c -- inversa do giro acima
			return cast(2, 1, 1, mx, 3, mz)
		end)
	)
	count += 1
end
print(`{count} atlas em {OUT}`)

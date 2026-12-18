--!strict
-- Eixo continuo para acabamento visual. Nao altera a grade de colisao nem a geracao de alvos.
local RoadGeometry = {}

export type Point = { number }
local function at(a: Point, b: Point, t: number): Point
	return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t }
end

function RoadGeometry.distance(a: Point, b: Point): number
	return math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
end

function RoadGeometry.round(points: { Point }, radius: number, steps: number): { Point }
	if #points < 3 then
		return points
	end
	local out = { points[1] }
	for i = 2, #points - 1 do
		local a, b, c = points[i - 1], points[i], points[i + 1]
		local ab, bc = RoadGeometry.distance(a, b), RoadGeometry.distance(b, c)
		if ab > 0.01 and bc > 0.01 then
			local amount = math.min(radius, ab * 0.45, bc * 0.45)
			local from, to = at(b, a, amount / ab), at(b, c, amount / bc)
			for s = 0, steps do
				local t = s / steps
				table.insert(out, at(at(from, b, t), at(b, to, t), t))
			end
		else
			table.insert(out, b)
		end
	end
	table.insert(out, points[#points])
	return out
end

export type Strip = { Name: string, A: Point, B: Point, Width: number }

-- Centro, bordas e pintura usam o mesmo eixo em studs. A == B é o disco de união.
function RoadGeometry.finish(layout: any, cfg: any): { Strip }
	local grid, size, style = layout.Grid, cfg.CellSize, cfg.AvenueArt
	local out: { Strip } = {}
	local function cell(x: number, z: number): number
		return math.floor(z / size + grid.Depth / 2) * grid.Width + math.floor(x / size + grid.Width / 2) + 1
	end
	local function strip(name: string, a: Point, b: Point, width: number)
		table.insert(out, { Name = name, A = a, B = b, Width = width })
	end
	for _, route in layout.SmoothAvenues or {} do
		local points = {}
		for _, p in route.Points do
			table.insert(points, { (p[1] - grid.Width / 2) * size, (p[2] - grid.Depth / 2) * size })
		end
		local curve = RoadGeometry.round(points, style.Corner, style.Segments)
		local width = route.Width * size
		local dash = if route.Width > 4 then style.MarkLength else style.CollectorDash
		local phase, pitch = 0, dash + style.MarkGap
		local normals = {}
		for i = 1, #curve - 1 do
			local a, b = curve[i], curve[i + 1]
			local len = RoadGeometry.distance(a, b)
			normals[i] = { (b[2] - a[2]) / len, (a[1] - b[1]) / len }
		end
		-- Interseção das paralelas: os dois trechos compartilham a mesma ponta de meio-fio.
		local function edge(i: number, side: number): Point
			local a, b = normals[i - 1] or normals[i], normals[i] or normals[i - 1]
			local k = side * (width / 2 + style.CurbWidth / 2) / (1 + a[1] * b[1] + a[2] * b[2])
			return { curve[i][1] + (a[1] + b[1]) * k, curve[i][2] + (a[2] + b[2]) * k }
		end
		for i = 1, #curve - 1 do
			local a, b, n = curve[i], curve[i + 1], normals[i]
			local len = RoadGeometry.distance(a, b)
			strip("Avenue", a, b, width)
			if i > 1 then
				strip("AvenueJoin", a, a, width)
			end
			local function crossing(t: number, side: number): boolean
				local p = at(a, b, t)
				local reach = side * (width / 2 + style.ShoulderProbe)
				return grid.Kind[cell(p[1] + reach * n[1], p[2] + reach * n[2])] == "Road"
			end
			local steps = math.ceil(len / style.ProbeStep)
			for _, side in { -1, 1 } do
				local left, right = edge(i, side), edge(i + 1, side)
				local start = nil
				for j = 0, steps do
					if j == steps or crossing((j + 0.5) / steps, side) then
						if start then
							-- O canto externo precisa da pequena sobra da meia-esquadria.
							local pad = style.CurbWidth / (4 * RoadGeometry.distance(left, right))
							strip(
								"Curb",
								at(left, right, start - pad),
								at(left, right, j / steps + pad),
								style.CurbWidth
							)
							start = nil
						end
					elseif not start then
						start = j / steps
					end
				end
			end
			local mark = -phase
			while mark < len do
				local m0, m1 = math.max(0, mark), math.min(len, mark + dash)
				local clear = m1 - m0 > 0.05
				local count = math.max(1, math.ceil((m1 - m0) / style.ProbeStep))
				for j = 0, count do
					local t = (m0 + (m1 - m0) * j / count) / len
					local p = at(a, b, t)
					local slot = cell(p[1], p[2])
					if grid.Occupied[slot] or grid.Kind[slot] ~= "Road" or crossing(t, 1) or crossing(t, -1) then
						clear = false
						break
					end
				end
				if clear then
					strip("TwoWayDivider", at(a, b, m0 / len), at(a, b, m1 / len), style.MarkWidth)
				end
				mark += pitch
			end
			phase = (phase + len) % pitch
		end
	end
	return out
end

return RoadGeometry

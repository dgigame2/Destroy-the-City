--!strict
-- Cone que contém a tela inteira: o que está fora dele não aparece, então não precisa se mexer neste frame.
local ViewCone = {}

-- Cosseno da metade do ângulo da diagonal da tela + folga (graus). fov = vertical, em graus.
function ViewCone.cos(fov: number, width: number, height: number, margin: number): number
	local aspect = width / math.max(height, 1)
	local half = math.atan(math.tan(math.rad(fov / 2)) * math.sqrt(1 + aspect * aspect)) + math.rad(margin)
	return math.cos(math.min(half, math.pi / 2)) -- nunca mais aberto que "à frente da câmera"
end

-- depth = distância ao longo do olhar; distance = distância até a câmera; size = raio do que é desenhado.
function ViewCone.outside(cos: number, depth: number, distance: number, size: number): boolean
	return distance > size and depth + size < distance * cos
end

-- A esfera (center, radius) está toda fora da tela desta câmera? (10 graus de folga)
function ViewCone.hides(camera: Camera, center: Vector3, radius: number): boolean
	local to = center - camera.CFrame.Position
	local view = camera.ViewportSize
	local cone = ViewCone.cos(camera.FieldOfView, view.X, view.Y, 10)
	return ViewCone.outside(cone, to:Dot(camera.CFrame.LookVector), to.Magnitude, radius)
end

return ViewCone

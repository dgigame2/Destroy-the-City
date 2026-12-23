-- Chão simples com riscas (referência de velocidade) e jogador fora da cena.
game.Players.CharacterAutoLoads = false
local function piece(size: Vector3, at: Vector3, color: Color3)
	local p = Instance.new("Part")
	p.Anchored, p.Size, p.Position, p.Color, p.Material = true, size, at, color, Enum.Material.SmoothPlastic
	p.Parent = workspace
end
piece(Vector3.new(900, 2, 900), Vector3.new(0, -1, 0), Color3.fromRGB(108, 142, 84))
for i = -14, 14 do
	piece(Vector3.new(1, 0.1, 900), Vector3.new(i * 25, 0.05, 0), Color3.fromRGB(92, 124, 72))
end

--!strict
-- Malhas 3D dos efeitos das skills 9–14 (Blender: assets/blender/SkillVfx/skillvfx.py; subidas na conta do jogo em 08/12).
-- MeshId = malha já enviada; Size = tamanho em studs (Y para cima) com que a malha foi exportada.
-- O cliente cria a MeshPart com AssetService:CreateMeshPartAsync (client/City/SkillLooks) e pinta/escala no código.

return table.freeze({
	ObsidianFang = table.freeze({ MeshId = "rbxassetid://130999702888717", Size = { 4.69, 2.135, 1.116 } }), -- ponta para +X
	AshCloud = table.freeze({ MeshId = "rbxassetid://140385554568317", Size = { 5.031, 1.936, 2.139 } }),
	MaelstromSpiral = table.freeze({ MeshId = "rbxassetid://103252629546655", Size = { 5.16, 0.29, 4.54 } }),
	CoralCluster = table.freeze({ MeshId = "rbxassetid://126411934023469", Size = { 4.604, 3.83, 3.36 } }),
	WindRibbon = table.freeze({ MeshId = "rbxassetid://108894351440844", Size = { 5.14, 1.42, 2.44 } }),
	MagmaFissure = table.freeze({ MeshId = "rbxassetid://78612746059596", Size = { 5.67, 0.05, 5.25 } }),
	WindBurstArc = table.freeze({ MeshId = "rbxassetid://126164132944383", Size = { 4.66, 0.599, 2.687 } }), -- Breeze: ponta para +X
	WindLeaf = table.freeze({ MeshId = "rbxassetid://130079959276154", Size = { 0.66, 0.092, 0.289 } }),
	WindSwirlRing = table.freeze({ MeshId = "rbxassetid://87059615415691", Size = { 3.998, 0.12, 3.951 } }),
	MagmaRock = table.freeze({ MeshId = "rbxassetid://115772636245174", Size = { 3.64, 2.42, 3.03 } }),
})

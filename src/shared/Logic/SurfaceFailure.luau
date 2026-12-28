--!strict
-- O Roblox pode agrupar o aviso e omitir o caminho. Nesse caso não trocamos nenhuma peça.
return function(message: string): string?
	return string.match(
		message,
		"^Failed to load (Workspace%..-%.SurfaceAppearance)%. PBR textures may not be visible in game%.$"
	)
end

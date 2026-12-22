--!strict
local TornadoSkins = {}

type Config = {
	Default: string,
	Form: string,
	Models: { [string]: string },
	FormModels: { [string]: { [string]: string } }?,
}
type Bundle = { Key: string, Skin: string }

function TornadoSkins.canEquip(
	config: Config,
	bundles: { Bundle },
	owned: { [string]: boolean },
	requested: unknown,
	freeOwned: { [string]: boolean }?
): boolean
	if requested == config.Default then
		return true
	end
	if type(requested) ~= "string" or config.Models[requested] == nil then
		return false
	end
	if requested == "Paintball" then
		return freeOwned ~= nil and freeOwned.Paintball == true
	end
	for _, bundle in bundles do
		if bundle.Skin == requested then
			return owned[bundle.Key] == true
		end
	end
	return false
end

function TornadoSkins.modelName(config: Config, form: string, equipped: unknown): string?
	if type(equipped) ~= "string" then
		return nil
	end
	local family = if config.FormModels then config.FormModels[equipped] else nil
	local preferred = if family then family[form] else nil
	return preferred or (if form == config.Form then config.Models[equipped] else nil)
end

function TornadoSkins.fallbackModelName(config: Config, form: string, equipped: unknown): string?
	if type(equipped) ~= "string" or form ~= config.Form then
		return nil
	end
	local legacy = config.Models[equipped]
	return if legacy ~= TornadoSkins.modelName(config, form, equipped) then legacy else nil
end

return TornadoSkins

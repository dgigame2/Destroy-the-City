--!strict
-- Keyboard hints use Roblox's culture-specific text with the player's selected key preserved.
local LocalizationService = game:GetService("LocalizationService")

local TutorialLocalization = {}
local translator: Translator? = nil
local cachedKey: string? = nil
local cachedInput: string? = nil
local cachedLocale: string? = nil
local cachedText: string? = nil

function TutorialLocalization.init(player: Player)
	task.spawn(function()
		local ok, result = pcall(LocalizationService.GetTranslatorForPlayerAsync, LocalizationService, player)
		if ok then
			translator = result
		end
	end)
end

function TutorialLocalization.format(key: string, args: { [string]: string | number }, fallback: string): string
	local current = translator
	if not current then
		return fallback
	end
	local ok, text = pcall(current.FormatByKey, current, key, args)
	return if ok and text ~= "" then text else fallback
end

function TutorialLocalization.keyboard(key: string, fallback: string, input: string): string
	local current = translator
	if not current then
		return string.format(fallback, input)
	end
	local locale = current.LocaleId
	if key == cachedKey and input == cachedInput and locale == cachedLocale and cachedText then
		return cachedText
	end
	local english = string.format(fallback, input)
	local text = TutorialLocalization.format(key, { keycap = input }, english)
	local shown = if string.find(text, input, 1, true) then text else english
	cachedKey, cachedInput, cachedLocale, cachedText = key, input, locale, shown
	return shown
end

return TutorialLocalization

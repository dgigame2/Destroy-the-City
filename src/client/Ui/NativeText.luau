--!strict
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")

type Args = { [string]: string | number }
type Binding = { Key: string, Args: Args, Fallback: string }

local NativeText = {}
local translator: Translator? = nil
local requested = false
local waiting: { [TextLabel]: Binding }? = setmetatable({}, { __mode = "k" })

local function apply(label: TextLabel, current: Translator, row: Binding)
	local ok, result = pcall(current.FormatByKey, current, row.Key, row.Args)
	local translated = ok and type(result) == "string" and result ~= "" and result ~= row.Fallback
	label.AutoLocalize = not translated
	label.Text = if translated then result else row.Fallback
end

local function request()
	if requested then
		return
	end
	requested = true
	task.spawn(function()
		local ok, current =
			pcall(LocalizationService.GetTranslatorForPlayerAsync, LocalizationService, Players.LocalPlayer)
		local pending = waiting
		waiting = nil
		if ok and current then
			translator = current
			if pending then
				for label, row in pending do
					if label.Parent and label.Text == row.Fallback then
						apply(label, current, row)
					end
				end
			end
		end
	end)
end

function NativeText.plain(label: TextLabel, fallback: string)
	local pending = waiting
	if pending then
		pending[label] = nil
	end
	label.AutoLocalize = true
	label.Text = fallback
end

function NativeText.set(label: TextLabel, key: string, args: Args, fallback: string)
	local row = { Key = key, Args = args, Fallback = fallback }
	local current = translator
	if current then
		apply(label, current, row)
	else
		NativeText.plain(label, fallback)
		local pending = waiting
		if pending then
			pending[label] = row
		end
		request()
	end
end

return NativeText

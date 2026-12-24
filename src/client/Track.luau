--!strict
-- Só métrica: avisa o servidor (Analytics) do que acontece apenas no cliente.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local Track = {}

function Track.send(name: string, detail: string)
	local clean = string.sub((string.gsub(detail, "[^%w _%-]", "")), 1, 40)
	Remotes.event(Remotes.Names.Events.Track):FireServer(name, clean)
end

-- Nome estável de um botão: tela + nome (ou o texto, sem números, quando o nome é genérico).
local GENERIC = { TextButton = true, ImageButton = true, Button = true, Face = true }
local function label(button: GuiButton): string
	local screen = button:FindFirstAncestorWhichIsA("LayerCollector")
	local name = button.Name
	if GENERIC[name] then
		local text = button:FindFirstChildWhichIsA("TextLabel", true)
		if text then
			name = (string.gsub(text.Text, "[%d%p]", ""))
		end
	end
	return `{if screen then screen.Name else "?"} {name}`
end

-- Todo botão clicado, de qualquer tela (as novas também).
function Track.clicks()
	local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local function watch(item: Instance)
		if item:IsA("GuiButton") then
			item.Activated:Connect(function()
				Track.send("Click", label(item))
			end)
		end
	end
	playerGui.DescendantAdded:Connect(watch)
	for _, item in playerGui:GetDescendants() do
		watch(item)
	end
end

-- Toda compra com Robux passa por aqui, comprada ou fechada (" ok" / " no").
function Track.purchases()
	local function done(kind: string, id: number, bought: boolean)
		Track.send("Prompt", `{kind} {id} {if bought then "ok" else "no"}`)
	end
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(_, id, bought)
		done("Product", id, bought)
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(_, id, bought)
		done("Pass", id, bought)
	end)
end

return Track

--!strict
-- Títulos (name tags) do jogador: quais existem, quais ele tem e qual aparece (puro, testável no Lune).
-- Mesmas regras de Logic/Perks.compute; o jogador pode escolher qualquer um que tenha (Settings.Title).

export type Title = { Key: string, Label: string, How: string, Priority: number, Owned: boolean }

local Titles = {}

-- Todos, na ordem da lista. perks = Perks.Data (Bundles, Starter); passes = game passes que o jogador tem.
function Titles.list(cfg: any, perks: any, passes: { [string]: boolean }): { Title }
	local bundles: { [string]: boolean } = perks.Bundles or {}
	local out: { Title } = {
		{
			Key = cfg.Starter.Key,
			Label = cfg.Starter.Label,
			How = "STARTER PACK",
			Priority = 1,
			Owned = perks.Starter == true,
		},
		{ Key = "VIP", Label = "VIP", How = "VIP PASS", Priority = 0.5, Owned = passes.VIP == true },
	}
	local top = 0
	for _, bundle in cfg.Bundles do
		top = math.max(top, bundle.Priority)
		table.insert(out, {
			Key = bundle.Key,
			Label = bundle.Label,
			How = `{bundle.Name} BUNDLE`,
			Priority = bundle.Priority,
			Owned = bundles[bundle.Key] == true,
		})
	end
	table.insert(out, {
		Key = "Combined",
		Label = cfg.CombinedBundleTag,
		How = "OWN BOTH BUNDLES",
		Priority = top + 1,
		Owned = bundles.BundleCandy == true and bundles.BundleDragon == true,
	})
	return out
end

-- Texto que aparece em cima do tornado: o escolhido se o jogador o tem; senão o de maior prioridade; "" = nenhum.
function Titles.resolve(list: { Title }, chosen: any): string
	local best: Title? = nil
	for _, title in list do
		if title.Owned then
			if title.Key == chosen then
				return title.Label
			end
			if best == nil or title.Priority > best.Priority then
				best = title
			end
		end
	end
	return if best then best.Label else ""
end

return Titles

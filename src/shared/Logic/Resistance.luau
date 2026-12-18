--!strict
-- Resistência das construções (pura): classe, vida e XP de cada objeto, e quanto do dano entra.
-- A classe c abre na forma c do tornado. Cada classe acima da forma deixa passar só PerClass do dano: dá para bater
-- e ver a barra descer, mas compensa quebrar o que é do seu tamanho. Números em MatchConfig.Resistance.

local Resistance = {}

-- Min = limite automático (crescente). Ref = valor de referência da escala de vida/XP (opcional, senão Min).
export type Class = { Min: number, Hp: number, Xp: number, Ref: number? }
export type Config = {
	Classes: { Class },
	Override: { [string]: number },
	Scale: { [string]: number }?, -- multiplicador fixo de vida/XP por modelo (megaconstruções); vence a escala por volume
	MaxScale: number,
	PerClass: number,
	MinLevel: { ByTemplate: { [string]: number }, ByCategory: { [string]: number } },
	Prop: {
		HpPerXp: number,
		Default: number,
		ByTemplate: { [string]: number },
		ByCategory: { [string]: number },
	},
}

-- Classe pelo valor da construção. 0 = objeto pequeno (todo mundo quebra).
function Resistance.classOf(cfg: Config, template: string, value: number): number
	local class = 0
	for i, c in cfg.Classes do
		if value >= c.Min then
			class = i
		end
	end
	return cfg.Override[template] or class
end

-- (classe, vida, XP). Dentro da classe, quem vale mais tem mais vida e paga mais, até MaxScale vezes.
function Resistance.stats(cfg: Config, template: string, category: string, value: number): (number, number, number)
	local class = Resistance.classOf(cfg, template, value)
	if class == 0 then
		local prop = cfg.Prop
		local xp = prop.ByTemplate[template] or prop.ByCategory[category] or prop.Default
		return 0, xp * prop.HpPerXp, xp
	end
	local c = cfg.Classes[class]
	local fixed = if cfg.Scale then cfg.Scale[template] else nil
	local scale = fixed or math.clamp(math.sqrt(value / (c.Ref or c.Min)), 1, cfg.MaxScale)
	return class, c.Hp * scale, math.floor(c.Xp * scale + 0.5)
end

-- Nível mínimo do tornado para ferir o objeto (0 = sem trava). Por modelo, senão por categoria.
function Resistance.minLevel(cfg: Config, template: string, category: string): number
	local m = cfg.MinLevel
	return m.ByTemplate[template] or m.ByCategory[category] or 0
end

-- Fração do dano que entra numa construção desta classe. Abaixo do nível mínimo do objeto: só PerClass entra
-- (como uma classe acima), e a barra mostra o LVL que ele pede.
function Resistance.factor(cfg: Config, class: number, form: number, level: number?, minLevel: number?): number
	local steps = math.max(class - form, 0)
	if level and minLevel and level < minLevel then
		steps = math.max(steps, 1)
	end
	return cfg.PerClass ^ steps
end

return Resistance

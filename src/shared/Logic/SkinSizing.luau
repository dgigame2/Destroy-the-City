--!strict
-- A skin tem o tamanho do modelo sem skin da mesma forma: o funil fica igual e o enfeite se ajusta a ele.
local SkinSizing = {}

-- Escala do modelo por stud de altura da forma, para o funil da skin ficar igual ao funil normal.
function SkinSizing.perHeight(native: number, funnel: number, normalFunnel: number, normalHeight: number): number
	return native * normalFunnel / (funnel * normalHeight)
end

-- Fator de largura do enfeite (dragão enrolado) para caber na largura do modelo normal; nunca aumenta.
-- minFit: menos que isso o corpo do dragão entra no funil e some.
function SkinSizing.ornamentFit(width: number, normalWidth: number, minFit: number): number
	return math.clamp(normalWidth / width, minFit, 1)
end

-- Distância da câmera do preview: a altura visível é `span` vezes o tamanho do modelo sem skin, em qualquer FOV.
function SkinSizing.previewDistance(normalSize: number, span: number, fieldOfView: number): number
	return normalSize * span / (2 * math.tan(math.rad(fieldOfView / 2)))
end

return SkinSizing

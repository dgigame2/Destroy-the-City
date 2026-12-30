--!strict
-- INDEX > SKINS e TITLES: uma fileira de opções sem caixa (só a escolhida ganha um fundo claro) e, embaixo, uma faixa
-- lisa com o nome, uma linha de explicação e o botão que faz tudo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local IndexConfig = require(ReplicatedStorage:WaitForChild("Shared").Config.IndexConfig)
local Menu = require(script.Parent.Menu)
local WindowFx = require(script.Parent.WindowFx)

local IndexShelf = {}
local look = IndexConfig.Shelf
local YELLOW = Color3.fromHex("#FFD36E")
local MUTED = Color3.fromRGB(190, 205, 230)

export type Cell = { Button: TextButton, Stage: Frame, State: TextLabel }
export type Shelf = {
	Cells: { Cell },
	Mark: (index: number, state: string, on: boolean) -> (), -- on = é o que está em uso (amarelo)
	Show: (index: number, heading: string, sub: string, action: string, theme: string) -> (),
	Action: TextButton,
}

-- shortcut: uma fileira só; com mais de 6 opções as colunas ficam estreitas e ela precisa rolar.
function IndexShelf.build(parent: Frame, names: { string }, onPick: (number) -> (), onAction: () -> ()): Shelf
	local W, H = IndexConfig.Width, IndexConfig.Height
	local rowH = H - look.InfoH - look.Gap
	local cellW = (W - look.CellGap * (#names - 1)) / #names
	local cells: { Cell } = {}
	for i, name in names do
		local button = Menu.clean(parent, 6 + (i - 1) * (cellW + look.CellGap), 0, cellW, rowH, look.Radius, function()
			onPick(i)
		end)
		button.Name = name
		local stage = Menu.frame(button, 4, 6, cellW - 8, rowH - look.TextH - 6)
		stage.Name = "Stage"
		local label = Menu.label(button, cellW / 2, rowH - look.TextH + 10, name, 12)
		Menu.scaleText(label, cellW - 10, 18)
		local state = Menu.label(button, cellW / 2, rowH - 14, "", 9)
		Menu.scaleText(state, cellW - 10, 14)
		WindowFx.card(button, i)
		cells[i] = { Button = button, Stage = stage, State = state }
	end

	local strip = Menu.soft(parent, 6, H - look.InfoH, W, look.InfoH, look.Radius)
	local textW = W - look.ActionW - 44
	local heading = Menu.label(strip, 16, look.InfoH / 2 - 12, "", 17, "l")
	Menu.scaleText(heading, textW, 24)
	heading.TextXAlignment = Enum.TextXAlignment.Left
	local sub = Menu.label(strip, 16, look.InfoH / 2 + 14, "", 11, "l", MUTED)
	Menu.scaleText(sub, textW, 16)
	sub.TextXAlignment = Enum.TextXAlignment.Left
	local action = Menu.button(
		strip,
		"cyan",
		W - look.ActionW - 12,
		(look.InfoH - look.ActionH) / 2,
		look.ActionW,
		look.ActionH,
		12,
		onAction
	)
	action.Name = "Action"
	local actionText = Menu.label(action, look.ActionW / 2, Menu.mid(look.ActionH), "", 15)
	Menu.scaleText(actionText, look.ActionW - 26, 22)

	return {
		Cells = cells,
		Action = action,
		Mark = function(index, state, on)
			local label = cells[index].State
			label.Text = state
			label.TextColor3 = if on then YELLOW else MUTED
		end,
		Show = function(index, title, text, button, theme)
			for i, cell in cells do
				cell.Button.BackgroundTransparency = if i == index then IndexConfig.SelectAlpha else 1
			end
			heading.Text = title
			sub.Text = text
			actionText.Text = button
			Menu.repaint(action, theme, 12)
		end,
	}
end

return IndexShelf

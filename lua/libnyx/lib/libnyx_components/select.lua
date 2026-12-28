local ui = libNyx.ui.glass
local base = vgui.GetControlTable("libNyxButton")
local spring, line = ui.spring, ui.line

local PANEL = {}

function PANEL:Configure(opt)
    opt.select = true
    local item = opt.items and opt.items[opt.value]
    opt.text = item and item.text or opt.placeholder or "Select"
    opt.opening = opt.opening or "stretch"
    opt.offset = -9
    opt.icon = function(self, x, y)
        local right = x + self:GetWide() * 0.5 - 34
        local a = spring(self, "chevron", IsValid(self.popup) and not self.popup.closing and -1 or 1, 19, 0.9)
        line(right - 5, y - 2 * a, right, y + 3 * a, 2)
        line(right, y + 3 * a, right + 5, y - 2 * a, 2)
    end
    return base.Configure(self, opt)
end

function PANEL:DoClick() ui.popup(self, self.options) end

vgui.Register("libNyxSelect", PANEL, "libNyxButton")

function ui.select(parent, opt)
    return vgui.Create("libNyxSelect", parent):Configure(opt or {})
end

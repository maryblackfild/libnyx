local ui = libNyx.ui.glass
local base = vgui.GetControlTable("libNyxButton")

local PANEL = {}

function PANEL:Configure(opt)
    opt.opening = opt.opening or "grow"
    return base.Configure(self, opt)
end

function PANEL:DoClick() ui.popup(self, self.options) end

vgui.Register("libNyxMenu", PANEL, "libNyxButton")

function ui.menu(parent, opt)
    return vgui.Create("libNyxMenu", parent):Configure(opt or {})
end

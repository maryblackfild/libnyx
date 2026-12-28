local ui = libNyx.ui.glass
local base = vgui.GetControlTable("libNyxButton")

local PANEL = {}

function PANEL:Configure(opt)
    opt.opening = opt.opening or "stretch"
    return base.Configure(self, opt)
end

function PANEL:DoClick() ui.popup(self, self.options) end

vgui.Register("libNyxDropdownMenu", PANEL, "libNyxButton")

function ui.dropdownMenu(parent, opt)
    return vgui.Create("libNyxDropdownMenu", parent):Configure(opt or {})
end

local ui = libNyx.ui.glass
local base = vgui.GetControlTable("libNyxInput")

local PANEL = {}

function PANEL:Configure(opt)
    opt.search = true
    return base.Configure(self, opt)
end

vgui.Register("libNyxSearch", PANEL, "libNyxInput")

function ui.search(parent, opt)
    return vgui.Create("libNyxSearch", parent):Configure(opt or {})
end

local ui = libNyx.ui.glass
local base = vgui.GetControlTable("libNyxButton")

local PANEL = {}

function PANEL:Configure(opt)
    opt.kind = "popover"
    opt.width = opt.width or 296
    opt.opening = opt.opening or "morph"
    return base.Configure(self, opt)
end

function PANEL:DoClick() ui.popup(self, self.options) end

vgui.Register("libNyxPopover", PANEL, "libNyxButton")

function ui.popover(parent, opt)
    return vgui.Create("libNyxPopover", parent):Configure(opt or {})
end

local ui = libNyx.ui.glass

local PANEL = {}

function PANEL:Configure(opt)
    self:ApplyOptions(opt, 172, 172)
    self:SetCursor("arrow")
    opt.radius = opt.radius or 24
    return self
end

function PANEL:Paint(w, h)
    local opt = self.options
    ui.layer(0, 0, w, h, opt)
    if opt.paint then opt.paint(self, w, h) end
end

vgui.Register("libNyxCard", PANEL, "libNyxPanel")

function ui.card(parent, opt)
    return vgui.Create("libNyxCard", parent):Configure(opt or {})
end

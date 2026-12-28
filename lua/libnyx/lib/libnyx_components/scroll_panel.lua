local ui, gfx = libNyx.ui.glass, libNyx.graphics

local PANEL = {}

function PANEL:Init()
    local bar = self:GetVBar()
    bar:SetWide(6)
    bar:SetHideButtons(true)
    bar.Paint = function() end
    bar.btnGrip.Paint = function(self, bw, bh) gfx.draw(2, 1, 0, 4, bh, Color(142, 143, 152)) end
end

vgui.Register("libNyxScrollPanel", PANEL, "DScrollPanel")

function ui.scrollPanel(parent, x, y, w, h)
    local p = vgui.Create("libNyxScrollPanel", parent)
    p:SetPos(x, y)
    p:SetSize(w, h)
    return p
end

local ui, gfx = libNyx.ui.glass, libNyx.graphics
local label, spring = ui.label, ui.spring
local white, blue = ui.white, ui.blue
local min = math.min

local PANEL = {}

function PANEL:Configure(opt)
    self:ApplyOptions(opt, 80, 28)
    self:SetMouseInputEnabled(false)
    self.value = opt.text or "New"
    self.offset = 0
    self.fontSize = opt.size or 14
    self.mask = { shape = gfx.SHAPE_CIRCLE }
    return self
end

function PANEL:Paint(w, h)
    local opt = self.options
    local alpha = opt.alpha or 1
    if alpha <= 0 or w < 5 or h < 5 then return end
    local radius = min(w, h) * 0.5
    ui.layer(0, 0, w, h, {
        radius = radius,
        color = opt.color or blue,
        tint = opt.tint or 0.82,
        frost = opt.frost or 0.45,
        blur = opt.blur or 2,
        shine = 0,
        alpha = alpha,
    })
    if self.lastText ~= self.value then
        surface.SetFont(libNyx.ui.font(self.fontSize))
        self.span = surface.GetTextSize(self.value) + 16
        self.lastText = self.value
    end
    local span = self.span
    local speed = spring(self, "flow", IsValid(self:GetParent()) and self:GetParent():IsHovered() and 3.5 or 1, 5, 1, 1)
    self.offset = (self.offset + RealFrameTime() * (opt.rate or span * 0.4) * ui.tempo * speed) % span
    local c = opt.textColor or white
    local dot = opt.dotColor or c
    self.mask.radius = radius - 2
    libNyx.ui.draw.beginMask(2, 2, w - 4, h - 4, self.mask)
    local old = surface.GetAlphaMultiplier()
    surface.SetAlphaMultiplier(old * alpha)
    for x = -self.offset, w + 2, span do
        label(self.value, self.fontSize, x + 8, h * 0.5, c, TEXT_ALIGN_LEFT)
        gfx.draw(1, x - 2, h * 0.5 - 2, 4, 4, dot)
    end
    surface.SetAlphaMultiplier(old)
    libNyx.ui.draw.endMask()
    gfx.ensureFb(true)
    ui.layer(0, 0, w, h, {
        radius = radius,
        tint = 0,
        refraction = opt.refraction or h * 0.27,
        depth = 0.82,
        dispersion = 0.12,
        frost = 0.07,
        blur = 0.8,
        shine = opt.shine or 1,
        alpha = alpha,
    })
end

vgui.Register("libNyxBadge", PANEL, "libNyxPanel")

function ui.badge(parent, opt)
    return vgui.Create("libNyxBadge", parent):Configure(opt or {})
end

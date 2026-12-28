local ui, gfx = libNyx.ui.glass, libNyx.graphics
local label, spring = ui.label, ui.spring
local white, blue = ui.white, ui.blue
local clamp = math.Clamp

local PANEL = {}

function PANEL:Configure(opt)
    self:ApplyOptions(opt, 280, 46)
    self.value = opt.value == true
    return self
end

function PANEL:DoClick() self:SetValue(not self.value) end

function PANEL:Paint(w, h)
    local opt = self.options
    local t = spring(self, "tick", self.value and 1 or 0, 19, 0.63)
    local s = (opt.size or 26)
        + spring(self, "grow", self.down and 6 or self:IsHovered() and 2 or 0, 18, 0.6, 0)
        + math.sin(t * math.pi) * 3
    local c = opt.color or blue
    local radius = opt.circle and s * 0.5 or 7
    gfx.liquid(18 - s * 0.5, (h - s) * 0.5, s, s)
        :Rad(radius)
        :Tint(c)
        :TintStrength(0.08 + 0.85 * clamp(t, 0, 1))
        :Shape(gfx.SHAPE_CIRCLE)
        :Shimmer(0.8)
        :Refraction(9)
        :EdgeSmooth(1.6)
        :Draw()
    if t > 0 then ui.icon("check", 18, h * 0.5, 20, Color(255, 255, 255, 255 * clamp(t, 0, 1))) end
    label(opt.text or "", 16, 45, h * 0.5, white, 0)
end

vgui.Register("libNyxCheckbox", PANEL, "libNyxPanel")

function ui.checkbox(parent, opt)
    return vgui.Create("libNyxCheckbox", parent):Configure(opt or {})
end

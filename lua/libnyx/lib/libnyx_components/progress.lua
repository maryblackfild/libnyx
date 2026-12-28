local ui, gfx = libNyx.ui.glass, libNyx.graphics
local base = vgui.GetControlTable("libNyxPanel")
local label, spring = ui.label, ui.spring
local white, dim, blue, track = ui.white, ui.dim, ui.blue, ui.track
local clamp, min, max = math.Clamp, math.min, math.max

local PANEL = {}

function PANEL:Configure(opt)
    self:ApplyOptions(opt, 300, 64)
    self.low = opt.min or 0
    self.high = max(self.low + 0.000001, opt.max or 100)
    if not opt.onClick then self:SetMouseInputEnabled(false) end
    self:SetValue(opt.value or self.low, true)
    return self
end

function PANEL:SetValue(value, silent)
    base.SetValue(self, clamp(tonumber(value) or self.low, self.low, self.high), silent)
end

function PANEL:Paint(w, h)
    local opt = self.options
    local fraction = (self.value - self.low) / (self.high - self.low)
    local t = clamp(spring(self, "progress", fraction, 16, 1), 0, 1)
    local bar = clamp(opt.thickness or 12, 1, min(w, h))
    local y = h - bar - 4
    if h >= bar + 30 then
        if opt.text then label(opt.text, 16, 0, 14, white, TEXT_ALIGN_LEFT) end
        if not opt.indeterminate then label(math.Round(t * 100) .. "%", 16, w, 14, dim, TEXT_ALIGN_RIGHT) end
    else
        y = (h - bar) * 0.5
    end
    local width, x = w * t, 0
    if opt.indeterminate then
        local phase = RealTime() * 3 * ui.tempo
        width = max(bar, w * (0.26 + 0.16 * math.sin(phase) ^ 2))
        x = (w - width) * (0.5 - 0.5 * math.cos(phase))
    end
    gfx.draw(bar * 0.5, 0, y, w, bar, track, gfx.SHAPE_CIRCLE)
    if width <= 0 then return end
    local length = min(w - x, max(bar, width))
    local fill = opt.color or blue
    if width < bar then fill = ColorAlpha(fill, fill.a * width / bar) end
    gfx.draw(bar * 0.5, x, y, length, bar, fill, gfx.SHAPE_CIRCLE)
    if opt.spectrum and opt.spectrum > 0 then
        gfx.effect("aurora", x, y, length, bar, length, bar, bar * 0.5, opt.spectrum * width / length, 0, 0, RealTime(), 0)
    end
end

vgui.Register("libNyxProgress", PANEL, "libNyxPanel")

function ui.progress(parent, opt)
    return vgui.Create("libNyxProgress", parent):Configure(opt or {})
end

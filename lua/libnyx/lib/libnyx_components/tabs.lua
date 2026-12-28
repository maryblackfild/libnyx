local ui, gfx = libNyx.ui.glass, libNyx.graphics
local label, spring = ui.label, ui.spring
local white, dim = ui.white, ui.dim
local clamp, abs, floor, min, max = math.Clamp, math.abs, math.floor, math.min, math.max

local PANEL = {}

function PANEL:Configure(opt)
    opt.items = opt.items or {}
    self:ApplyOptions(opt, 308, 62)
    self.items = opt.items
    if #self.items == 0 then self.disabled = true end
    self.value = opt.value or 1
    self.motion.slide = { x = max(1, self.value), v = 0 }
    return self
end

function PANEL:Drag(x, y)
    local opt = self.options
    local pos = opt.vertical and y or x
    local span = opt.vertical and self:GetTall() or self:GetWide()
    self.goal = clamp((pos - 8) / (span - 16) * #self.items + 0.5, 1, #self.items)
end

PANEL.Begin = PANEL.Drag

function PANEL:Finish(x, y)
    local opt = self.options
    self:Drag(x, y)
    local index = floor(self.goal + 0.5)
    self.goal = nil
    if index == self.value and opt.onReselect then
        opt.onReselect(self, index)
        return
    end
    self:SetValue(index)
end

function PANEL:Key(key)
    local dir = (key == KEY_LEFT or key == KEY_UP) and -1 or (key == KEY_RIGHT or key == KEY_DOWN) and 1
    if not dir then return end
    self:SetValue((self.value - 1 + dir) % #self.items + 1)
    return true
end

function PANEL:Paint(w, h)
    if #self.items == 0 then return end
    local opt = self.options
    local target = self.goal or max(self.value, 1)
    local pos, v = spring(self, "slide", target, self.down and 40 or 16, self.down and 0.999 or 0.76)
    local active = self.down or abs(v) > 0.12 or abs(pos - target) > 0.02
    local t = clamp(spring(self, "lens", active and 1 or 0, active and 29 or 14, 0.72, 0), 0, 1)
    local vertical = opt.vertical
    local bw, bh = (w - 16) / (vertical and 1 or #self.items), (h - 16) / (vertical and #self.items or 1)
    gfx.draw(min(w, h) * 0.5 - 3, 3, 3, w - 6, h - 6, Color(36, 37, 39), gfx.SHAPE_CIRCLE)
    for k, title in ipairs(self.items) do
        local x = vertical and w * 0.5 or 8 + bw * (k - 0.5)
        local y = vertical and 8 + bh * (k - 0.5) or h * 0.5
        label(title, opt.size or 15, x, y, k == self.value and white or dim)
    end
    if self.value == 0 and not self.down then return end
    local x = vertical and w * 0.5 or 8 + bw * (pos - 0.5)
    local y = vertical and 8 + bh * (pos - 0.5) or h * 0.5
    local stretch = min(9, abs(v) * 0.65)
    local lw = min(w - 2, bw + 11 * t + (vertical and 0 or stretch))
    local lh = min(h - 2, bh + 11 * t + (vertical and stretch or 0))
    x = clamp(x, 1 + lw * 0.5, w - 1 - lw * 0.5)
    y = clamp(y, 1 + lh * 0.5, h - 1 - lh * 0.5)
    if t < 0.995 then
        gfx.draw(
            min(lw, lh) * 0.5,
            x - lw * 0.5,
            y - lh * 0.5,
            lw,
            lh,
            Color(255, 255, 255, 35 * (1 - t)),
            gfx.SHAPE_CIRCLE
        )
    end
    if t > 0.005 then
        gfx.ensureFb(true)
        local bend = min(opt.refraction or 12, min(lw, lh) * 0.23)
        gfx.liquid(x - lw * 0.5, y - lh * 0.5, lw, lh)
            :Rad(min(lh, lw) * 0.5)
            :Shape(gfx.SHAPE_CIRCLE)
            :Tint(white)
            :TintStrength(0.082)
            :Alpha(t)
            :Refraction(bend * t)
            :Depth(0.88 * t)
            :Dispersion(clamp(opt.dispersion or 0.48, 0, 1) * t)
            :Shimmer(1.38)
            :GlassBlur(0.08, 0.9)
            :EdgeSmooth(1.6)
            :Draw()
    end
end

vgui.Register("libNyxTabs", PANEL, "libNyxPanel")

function ui.tabs(parent, opt)
    return vgui.Create("libNyxTabs", parent):Configure(opt or {})
end

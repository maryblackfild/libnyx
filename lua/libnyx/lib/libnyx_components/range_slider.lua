local ui, gfx = libNyx.ui.glass, libNyx.graphics
local spring = ui.spring
local white, blue = ui.white, ui.blue
local clamp, abs, floor, min, max = math.Clamp, math.abs, math.floor, math.min, math.max

local PANEL = {}

function PANEL:Configure(opt)
    self:ApplyOptions(opt, 280, 48)
    self.inset = opt.compact and 10 or 11
    self.low, self.high, self.step = opt.min or 0, opt.max or 100, max(0.000001, opt.step or 1)
    self.range = max(0.000001, self.high - self.low)
    self.value = clamp(opt.value or self.low, self.low, self.high)
    self.motion.slide = { x = (self.value - self.low) / self.range, v = 0 }
    self.stretch = 0
    return self
end

function PANEL:Begin(x)
    if self.center and abs(x - self.center) <= self.half + 3 then
        self.grab = (self.value - self.low) / self.range
        self.startX = x
        return
    end
    self:Drag(x)
end

function PANEL:Drag(x)
    local right = self:GetWide() - self.inset
    local f
    if not self.grab then
        f = (x - self.inset) / max(1, right - self.inset)
    elseif x < self.startX then
        f = self.grab * (x - self.inset) / max(1, self.startX - self.inset)
    else
        f = self.grab + (1 - self.grab) * (x - self.startX) / max(1, right - self.startX)
    end
    f = clamp(f, 0, 1)
    self:SetValue(f == 1 and self.high or clamp(self.low + floor(f * self.range / self.step + 0.5) * self.step, self.low, self.high))
end

function PANEL:Finish(x)
    self:Drag(x)
    self.grab = nil
end

function PANEL:Key(key)
    local dir = key == KEY_LEFT and -1 or key == KEY_RIGHT and 1
    if not dir then return end
    self:SetValue(clamp(self.value + self.step * dir, self.low, self.high))
    return true
end

function PANEL:Paint(w, h)
    local opt = self.options
    local width = max(1, w - self.inset * 2)
    local unit = max(0.001, min(opt.compact and 0.235 or 0.375, (h - 1) / 125, width / 245))
    local f, v = spring(self, "slide", (self.value - self.low) / self.range, 30, 1)
    local t = clamp(spring(self, "lens", self.down and 1 or 0, 16, 0.6, 0), -0.12, 1.15)
    local pc = clamp(t, 0, 1)
    local stretch = clamp(v * width / unit * 0.00009, -0.04, 0.04)
    self.stretch = Lerp(min(1, RealFrameTime() * ui.tempo * 18), self.stretch, stretch)
    local rest = opt.thumb or unit * 132
    local bw = rest + (245 * unit - rest) * t
    local bh = (68 + 52 * t) * unit * (1 - abs(self.stretch) * 0.45)
    local pad = bw * 0.5 * (1 - 0.44 * pc)
    bw = bw * (1 + abs(self.stretch))
    local x = self.inset + clamp(f * width - 22 * unit * pc, pad, width - pad) - 60 * unit * self.stretch
    local y, r = h * 0.5, unit * (opt.compact and 10 or 16)
    self.center, self.half = x, bw * 0.5
    local fill = opt.color or blue
    local progress = f <= 0 and -1 or f >= 1 and width + 1 or f * width
    gfx.effect(
        "track",
        self.inset,
        y - r,
        width,
        2 * r,
        width,
        2 * r,
        r,
        progress,
        61 / 255,
        62 / 255,
        69 / 255,
        1,
        fill.r / 255,
        fill.g / 255,
        fill.b / 255,
        fill.a / 255
    )
    if pc > 0 then gfx.ensureFb(true) end
    local clip
    if x < bw * 0.5 or x + bw * 0.5 > w then clip = DisableClipping(true) end
    ui.lens(x - bw * 0.5, y - bh * 0.5, bw, bh, pc, white, nil, unit)
    if clip ~= nil then DisableClipping(clip) end
end

vgui.Register("libNyxRangeSlider", PANEL, "libNyxPanel")

function ui.rangeSlider(parent, opt)
    return vgui.Create("libNyxRangeSlider", parent):Configure(opt or {})
end

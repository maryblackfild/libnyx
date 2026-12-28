local ui, gfx = libNyx.ui.glass, libNyx.graphics
local label, spring = ui.label, ui.spring
local white, dim, blue = ui.white, ui.dim, ui.blue
local clamp, abs, min, max = math.Clamp, math.abs, math.min, math.max

local PANEL = {}

function PANEL:Configure(opt)
    self:ApplyOptions(opt, 284, 60)
    self.value = opt.value == true
    self.motion.switch = { x = self.value and 1 or 0, v = 0 }
    return self
end

function PANEL:TrackScale()
    return max(0.01, min((self:GetWide() - 26) / 137, (self:GetTall() - 2) / 82, (self.options.trackWidth or 80) / 137))
end

function PANEL:DoClick() self:SetValue(not self.value) end

function PANEL:Begin(x)
    self.start = self.value and 1 or 0
    self.trail = { { x = x, t = RealTime() } }
end

function PANEL:Drag(x)
    if not self.drag and abs(self.px - x) < 3 then return end
    local now = RealTime()
    local trail = self.trail
    while #trail > 1 and (now - trail[1].t > 0.08 or #trail >= 16) do
        table.remove(trail, 1)
    end
    trail[#trail + 1] = { x = x, t = now }
    self.drag = clamp(self.start + (x - self.px) / max(1, 47 * self:TrackScale()), 0, 1)
end

function PANEL:Finish(x, y)
    local first = self.trail[1]
    local dt = RealTime() - first.t
    local speed = dt > 0 and dt <= 0.16 and (x - first.x) / dt or 0
    local drag = self.drag
    self.drag, self.trail = nil, nil
    if drag then
        if abs(speed) >= 110 then
            self:SetValue(speed > 0)
        else
            self:SetValue(drag > 0.5)
        end
    elseif x >= 0 and x <= self:GetWide() and y >= 0 and y <= self:GetTall() then
        self:DoClick()
    end
end

function PANEL:Paint(w, h)
    local opt = self.options
    local u = self:TrackScale()
    local target = self.drag or (self.value and 1 or 0)
    local moving = not self.drag and abs(self.motion.switch.x - target) > 0.08
    local pos = spring(self, "switch", target, self.drag and 40 or 15, self.drag and 1 or 0.7)
    local t = clamp(spring(self, "lens", (self.down or moving) and 1 or 0, 16, 0.6, 0), -0.12, 1.15)
    local y, left = h * 0.5, w - 14 - 137 * u
    label(opt.text or "", 17, 0, y - (opt.description and 10 or 0), white, 0)
    if opt.description then label(opt.description, 14, 0, y + 11, dim, 0) end
    local c = opt.color or blue
    local f = clamp(pos, 0, 1)
    local track = Color(Lerp(f, 59, c.r), Lerp(f, 60, c.g), Lerp(f, 67, c.b))
    gfx.draw(30 * u, left, y - 30 * u, 137 * u, 60 * u, track, gfx.SHAPE_CIRCLE)
    if t > 0 then gfx.ensureFb(true) end
    local scale = u * (1 + 0.55 * t)
    local x = left + (45 + 47 * pos) * u
    ui.lens(
        x - 40.5 * scale,
        y - 25.5 * scale,
        81 * scale,
        51 * scale,
        t,
        white,
        nil,
        51 * 1.55 * u / 120,
        opt.refraction or 26
    )
end

vgui.Register("libNyxSwitch", PANEL, "libNyxPanel")

function ui.switch(parent, opt)
    return vgui.Create("libNyxSwitch", parent):Configure(opt or {})
end

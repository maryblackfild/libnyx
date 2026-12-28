local ui, gfx = libNyx.ui.glass, libNyx.graphics
local label, spring, line = ui.label, ui.spring, ui.line
local white, dim, blue = ui.white, ui.dim, ui.blue
local clamp, abs, floor, min, max = math.Clamp, math.abs, math.floor, math.min, math.max

local PANEL = {}

function PANEL:Configure(opt)
    opt.items = opt.items or {}
    self:ApplyOptions(opt, opt.picture and 384 or 304, opt.picture and 438 or 168)
    self.count = #opt.items
    self.vertical = opt.vertical
    self.value = clamp(opt.value or 1, 1, self.count)
    self.goal = self.value
    self.motion.slide = { x = self.value, v = 0 }
    self.dots = {}
    return self
end

function PANEL:OnMouseWheeled(delta)
    if not self.down then self:Snap(math.Round(self.goal) - delta) end
    return true
end

function PANEL:Snap(i)
    if self.count == 0 then return end
    self.goal = self.options.loop and math.Round(i) or clamp(math.Round(i), 1, self.count)
    local value = (self.goal - 1) % self.count + 1
    if value == self.value then return end
    for i, hit in ipairs(self.dots) do
        hit.start = hit.amount
    end
    self.changed = RealTime()
    self:SetValue(value)
end

function PANEL:Begin(x, y)
    if self.count == 0 then return false end
    self.baseGoal = math.Round(self.goal)
    self.origin, self.start = self.vertical and y or x, self.motion.slide.x
    self.nav = nil
    if self.cy and math.abs(y - self.cy) <= self.button * 0.5 then
        if math.abs(x - self.prev) <= self.button * 0.5 then
            self.nav = self.baseGoal - 1
        elseif math.abs(x - self.next) <= self.button * 0.5 then
            self.nav = self.baseGoal + 1
        else
            for i, edge in ipairs(self.dots) do
                if x >= edge.left and x < edge.right then
                    local jump = i - self.value
                    if self.options.loop then jump = (jump + self.count * 0.5) % self.count - self.count * 0.5 end
                    self.nav = self.baseGoal + jump
                    break
                end
            end
        end
        return self.nav ~= nil
    end
    self.goal, self.at, self.velocity = self.start, RealTime(), 0
end

function PANEL:Drag(x, y)
    if self.nav then return end
    local now = RealTime()
    local delta = (self.origin - (self.vertical and y or x)) / (self.stride or 1)
    local nextGoal = self.start + delta
    if now > self.at then
        self.velocity = Lerp(0.55, self.velocity, clamp((nextGoal - self.goal) / (now - self.at), -5, 5))
    end
    self.at, self.goal = now, self.options.loop and nextGoal or clamp(nextGoal, 0.82, self.count + 0.18)
end

function PANEL:Finish(x, y)
    if self.nav then
        if abs(x - self.px) < 6 and abs(y - self.py) < 6 then self:Snap(self.nav) end
        self.nav = nil
        return
    end
    local pos = self.vertical and y or x
    local drift = RealTime() - self.at < 0.09 and self.velocity * 0.12 or 0
    if abs(pos - self.origin) < 6 then
        local center = (self.vertical and (self.area or self:GetTall()) or self:GetWide()) * 0.5
        self:Snap(self.baseGoal + (pos > center and 1 or -1))
        return
    end
    local delta = (self.origin - pos) / (self.stride or 1)
    self.goal = self.start + delta
    if abs(delta) > 0.16 and abs(delta + drift) < 0.51 then drift = (delta > 0 and 0.51 or -0.51) - delta end
    self.snap = true
    self:Snap(math.Round(self.goal + drift))
end

function PANEL:Key(key)
    if key == KEY_LEFT or key == KEY_UP then
        self:Snap(self.goal - 1)
    elseif key == KEY_RIGHT or key == KEY_DOWN then
        self:Snap(self.goal + 1)
    else
        return
    end
    return true
end

function PANEL:Paint(w, h)
    if self.count == 0 then return end
    local opt = self.options
    local button = clamp(math.floor(w / 8), 32, 48)
    local controls = opt.controls ~= false and self.count > 1 and h > button + 66 and w > 150
    local area = controls and h - button - 20 or h
    local dragging = self.down and not self.nav
    local pos = spring(self, "slide", self.goal, dragging and 40 or self.snap and 12 or 5, 1)
    if pos == self.goal then self.snap = nil end
    local span = min((self.vertical and area or w) * (self.vertical and 0.6 or opt.picture and 0.655 or 0.72), 308)
    if opt.picture and not self.vertical then span = min(span, max(1, area - 68)) end
    local stride = span + (opt.picture and 12 or 16)
    self.stride, self.area = stride, area
    local extent = self.vertical and area or w
    local fade = min(240, extent * 0.2, (extent - span) * 0.5 - 3)
    if self.vertical and controls then libNyx.ui.draw.beginMask(0, 0, w, area, { radius = 0 }) end
    local count = math.ceil(extent / (2 * stride) + 0.5)
    for i = floor(pos) - count + 1, floor(pos) + count do
        local delta = i - pos
        if abs(delta) * stride < (extent + span) * 0.5 and (opt.loop or i >= 1 and i <= self.count) then
            local item = opt.items[(i - 1) % self.count + 1]
            local shrink = ui.smooth(0, 1, abs(delta)) * (opt.shrink or (opt.picture and 16 or 0))
            local bw, bh = max(1, (self.vertical and w or span) - shrink), max(1, (self.vertical and span or area) - shrink)
            local x, y =
                (w - bw) * 0.5 + (self.vertical and 0 or delta * stride), (area - bh) * 0.5 + (self.vertical and delta * stride or 0)
            if opt.paint then
                opt.paint(self, item, x, y, bw, bh)
            elseif opt.picture then
                local size = max(1, min(bw, bh - 60))
                if not self.vertical then y = y + max(0, (bh - size - 60) * 0.5) end
                x = x + (bw - size) * 0.5
                gfx.draw(20, x, y, size, size, item[3])
                gfx.rect(x, y + size * 0.68, size, size * 0.32):Radii(0, 0, 20, 20):Color(item[5]):Draw()
                gfx.drawCircle(x + size * 0.5, y + size * 0.5, size * 0.64, item[4])
                local alpha = 255 * (1 - ui.smooth(0.35, 0.95, abs(delta)))
                if alpha > 0 then
                    label(item[1], 16, x + 4, y + size + 21, ColorAlpha(white, alpha), 0)
                    label(item[2], 14, x + 4, y + size + 44, ColorAlpha(dim, alpha), 0)
                end
            else
                gfx.draw(21, x, y, bw, bh, item.color or blue)
                label(item.text, 22, x + bw * 0.5, y + bh * 0.5)
            end
        end
    end
    if opt.blur ~= false and fade > 0 then
        gfx.edges(
            self,
            w,
            area,
            self.vertical,
            fade,
            1,
            1,
            opt.warp or 12,
            opt.edgeBlur or 16,
            opt.background and 0.86 or 0.16,
            opt.background
        )
    end
    if self.vertical and controls then libNyx.ui.draw.endMask() end
    if not controls then
        self.cy = nil
        return
    end
    local dot = min(8, (w - 2.74 * button - 34) / (2 * self.count + 1))
    local bw = (2 * self.count + 1) * dot + button * 0.74
    local wide = min(w - 10, max(span, bw + 2 * button + 24))
    local x, y = (w - wide) * 0.5, h - 4 - button * 0.5
    if opt.picture and not self.vertical then y = y - max(0, area - span - 60) * 0.5 end
    self.cy, self.button = y, button
    self.next, self.prev = x + wide - button * 0.5, x + wide - 1.5 * button - 8
    local color = opt.controlColor or Color(5, 6, 9)
    gfx.ensureFb(true)
    ui.layer(x, y - button * 0.5, bw, button, { color = color, tint = 0.55, shine = 1.04, refraction = 12 })
    local at = x + button * 0.37
    local mix = 1
    if self.changed then
        local t = (RealTime() - self.changed) * ui.tempo / 0.4
        if t >= 1 then
            self.changed = nil
        else
            local lo, hi = 0, 1
            for j = 1, 9 do
                local u = (lo + hi) * 0.5
                local f = 3 * u * (1 - u) * (0.645 - 0.29 * u) + u ^ 3
                if f < t then
                    lo = u
                else
                    hi = u
                end
            end
            mix = 3 * lo * (1 - lo) * (0.045 + 0.955 * lo) + lo ^ 3
        end
    end
    for i = 1, self.count do
        local target = i == self.value and 1 or 0
        local hit = self.dots[i] or { start = target }
        local amount = Lerp(mix, hit.start, target)
        local length = dot * (1 + 2 * amount)
        hit.amount = amount
        self.dots[i] = hit
        hit.left, hit.right = at - dot * 0.5, at + length + dot * 0.5
        gfx.draw(dot * 0.5, at, y - dot * 0.5, length, dot, ColorAlpha(white, 115 + 140 * amount), gfx.SHAPE_CIRCLE)
        at = at + length + dot
    end
    local mx, my = self:CursorPos()
    for dir = -1, 1, 2 do
        local cx = dir < 0 and self.prev or self.next
        local hot = self:IsHovered() and (mx - cx) ^ 2 + (my - y) ^ 2 <= button * button * 0.25
        local grow = spring(self, dir, hot and (self.down and -1.5 or 1.4) or 0, 16, 0.6, 0)
        local r = button * 0.5 + grow
        ui.layer(
            cx - r,
            y - r,
            2 * r,
            2 * r,
            { color = color, tint = hot and 0.24 or 0.55, shine = hot and 1.28 or 1.04, refraction = 12 }
        )
        local ink = opt.loop or self.value + dir >= 1 and self.value + dir <= self.count
        local col = ink and white or dim
        local d = r * 0.32
        line(cx - dir * d * 0.5, y - d, cx + dir * d * 0.5, y, 1.8, col)
        line(cx + dir * d * 0.5, y, cx - dir * d * 0.5, y + d, 1.8, col)
    end
end

vgui.Register("libNyxCarousel", PANEL, "libNyxPanel")

function ui.carousel(parent, opt)
    return vgui.Create("libNyxCarousel", parent):Configure(opt or {})
end

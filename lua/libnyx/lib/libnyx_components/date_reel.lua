local ui, gfx = libNyx.ui.glass, libNyx.graphics
local label, spring = ui.label, ui.spring
local blue = ui.blue
local clamp, abs, floor, min, max = math.Clamp, math.abs, math.floor, math.min, math.max

local maxDay = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
local widths = { 0.17, 0.17, 0.29, 0.18, 0.19 }

local PANEL = {}

function PANEL:Configure(opt)
    self:ApplyOptions(opt, 308, 148)
    self.step = clamp(floor(opt.minuteStep or 5), 1, 60)
    if 60 % self.step ~= 0 then self.step = 1 end
    self.limits = { 31, 12, 9999, 24, 60 / self.step }
    if
        not self:SetValue(opt.value, true)
        and not self:SetValue(os.date("%Y-%m-%dT%H:%M"), true)
        and not self:SetValue(opt.min, true)
        and not self:SetValue(opt.max, true)
    then
        self:Remove()
        error("DateReel needs an available value in YYYY-MM-DDTHH:MM format", 2)
    end
    return self
end

function PANEL:Allowed(iso)
    local opt = self.options
    if opt.min and iso < opt.min or opt.max and iso > opt.max then return false end
    return not opt.unavailable or not opt.unavailable(iso)
end

function PANEL:LimitDay()
    local d, m, y = unpack(self.parts)
    local leap = y % 4 == 0 and (y % 100 ~= 0 or y % 400 == 0)
    self.limits[1] = maxDay[m] + ((m == 2 and leap) and 1 or 0)
    self.parts[1] = min(d, self.limits[1])
end

function PANEL:SetValue(value, silent)
    local year, month, day, hour, minute = tostring(value):match("^(%d%d%d%d)%-(%d%d)%-(%d%d)T(%d%d):(%d%d)")
    if
        not year
        or tonumber(year) < 1
        or tonumber(month) < 1
        or tonumber(month) > 12
        or tonumber(day) < 1
        or tonumber(hour) > 23
        or tonumber(minute) > 59
    then
        return false
    end
    local iso = string.format("%s-%s-%sT%s:%02d", year, month, day, hour, floor(tonumber(minute) / self.step) * self.step)
    if not self:Allowed(iso) then return false end
    local before = self.parts
    self.parts = { tonumber(day), tonumber(month), tonumber(year), tonumber(hour), floor(tonumber(minute) / self.step) }
    self:LimitDay()
    if self.parts[1] ~= tonumber(day) then
        self.parts = before
        if before then self:LimitDay() end
        return false
    end
    self.pos = { 0, 0, 0, 0, 0 }
    self.motion = {}
    self.value = string.format(
        "%04d-%02d-%02dT%02d:%02d",
        self.parts[3],
        self.parts[2],
        self.parts[1],
        self.parts[4],
        self.parts[5] * self.step
    )
    if not silent and self.OnChange then self:OnChange(self.value) end
    return true
end

function PANEL:Column(x)
    local edge = 0
    for i, v in ipairs(widths) do
        edge = edge + v * self:GetWide()
        if x < edge then return i end
    end
    return 5
end

function PANEL:Advance(i, n)
    if n == 0 then return end
    local first = i <= 3 and 1 or 0
    local value = (self.parts[i] - first + n) % self.limits[i] + first
    if i == 3 then value = clamp(self.parts[i] + n, 1, 9999) end
    local old, day = self.parts[i], self.parts[1]
    self.parts[i] = value
    self:LimitDay()
    local nextValue = string.format(
        "%04d-%02d-%02dT%02d:%02d",
        self.parts[3],
        self.parts[2],
        self.parts[1],
        self.parts[4],
        self.parts[5] * self.step
    )
    if not self:Allowed(nextValue) then
        self.parts[i], self.parts[1] = old, day
        self:LimitDay()
        return
    end
    self.pos[i] = self.pos[i] + n
    self.value = nextValue
    if self.OnChange then self:OnChange(self.value) end
end

function PANEL:OnMouseWheeled(delta)
    self.index = self:Column(self:CursorPos())
    self:Advance(self.index, -delta)
    return true
end

function PANEL:Begin(x, y)
    self.index, self.origin, self.offset = self:Column(x), y, 0
end

function PANEL:Drag(x, y) self.offset = (self.origin - y) / 38 end

function PANEL:Finish(x, y)
    self:Drag(x, y)
    local n = math.Round(self.offset)
    if abs(y - self.origin) < 4 then n = math.Round((y - self:GetTall() * 0.5) / 38) end
    self.offset = 0
    self:Advance(self.index, n)
end

function PANEL:Key(key)
    local i = self.index or 1
    if key == KEY_LEFT then
        self.index = (i - 2) % 5 + 1
    elseif key == KEY_RIGHT then
        self.index = i % 5 + 1
    elseif key == KEY_UP or key == KEY_DOWN then
        self:Advance(i, key == KEY_UP and -1 or 1)
    elseif key >= KEY_0 and key <= KEY_9 then
        local now = RealTime()
        if self.typedAt and now - self.typedAt < 1 and i == self.typedIndex then
            self.buffer = self.buffer .. (key - KEY_0)
        else
            self.buffer = tostring(key - KEY_0)
        end
        self.typedAt, self.typedIndex = now, i
        local digits = i == 3 and 4 or 2
        local value = tonumber(self.buffer:sub(-digits))
        if i == 5 then value = floor(value / self.step) end
        if
            value >= (i <= 3 and 1 or 0)
            and value < (i <= 3 and 1 or 0) + self.limits[i]
            and (i ~= 3 or #self.buffer >= 4)
        then
            self:Advance(i, value - self.parts[i])
        end
    else
        return
    end
    return true
end

function PANEL:Paint(w, h)
    local x = 0
    local moving, speed = self.down, 0
    for i, portion in ipairs(widths) do
        local width = w * portion
        local drag = self.down and self.index == i
        local pos = spring(self, i, self.pos[i] + (drag and self.offset or 0), drag and 45 or 20, 0.82, 0)
            - self.pos[i]
        speed = max(speed, abs(self.motion[i].v))
        if abs(pos) > 0.01 then moving = true end
        local first = i <= 3 and 1 or 0
        for j = math.floor(pos) - 2, math.floor(pos) + 3 do
            local dist = j - pos
            local n = (self.parts[i] + j - first) % self.limits[i] + first
            if i == 5 then n = n * self.step end
            local alpha = clamp(1 - abs(dist) * 0.51, 0, 1)
            if alpha > 0 then
                label(
                    string.format(i == 3 and "%04d" or "%02d", n),
                    20,
                    x + width * 0.5,
                    h * 0.5 + dist * 38,
                    Color(248, 249, 252, 255 * alpha)
                )
            end
        end
        if self:HasFocus() and i == self.index then gfx.draw(1, x + 10, h * 0.5 + 17, width - 20, 2, blue) end
        x = x + width
    end
    label(":", 20, w * 0.81, h * 0.5)
    local t = clamp(spring(self, "lens", moving and 1 or 0, 23, 0.83, 0), 0, 1)
    if speed > 0.16 then
        local width = widths[self.index or 1] * w
        local ox = 0
        for i = 1, (self.index or 1) - 1 do
            ox = ox + widths[i] * w
        end
        gfx.effect("motion", ox, 0, width, h, width, h, 0, min(1, speed / 10), 0, 9, 0, 0)
    end
    if t > 0.001 then gfx.ensureFb(true) end
    gfx.liquid(0, h * 0.5 - 21, w, 42)
        :Rad(13)
        :TintStrength(0.13)
        :Refraction((self.options.refraction or 17) * t)
        :Depth(0.88 * t)
        :Dispersion(0.2 * t)
        :GlassBlur(0.13, 1.4)
        :Shimmer(0.98)
        :Alpha(t)
        :Draw()
    if t < 1 then gfx.draw(13, 0, h * 0.5 - 21, w, 42, Color(255, 255, 255, 25 * (1 - t))) end
end

vgui.Register("libNyxDateReel", PANEL, "libNyxPanel")

function ui.dateReel(parent, opt)
    return vgui.Create("libNyxDateReel", parent):Configure(opt or {})
end

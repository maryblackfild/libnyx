local ui, gfx = libNyx.ui.glass, libNyx.graphics
local base = vgui.GetControlTable("libNyxPanel")
local spring = ui.spring
local white, dim = ui.white, ui.dim
local clamp, abs, min, max = math.Clamp, math.abs, math.min, math.max

local PANEL = {}

function PANEL:Configure(opt)
    self:ApplyOptions(opt, 204, 58)
    self.low = opt.min or 0
    self.high = max(self.low, opt.max or 99)
    self.step = max(0.000001, opt.step or 1)
    self.value = clamp(tonumber(opt.value) or self.low, self.low, self.high)
    self.counter = ui.counter(self, { size = 22, value = string.format("%g", self.value) })
    self.counter:SetKeyboardInputEnabled(false)
    return self
end

function PANEL:PerformLayout(w, h)
    if not IsValid(self.counter) then return end
    local inset = math.floor(min(h, w / 3))
    local height = min(32, max(1, h - 12))
    self.counter:SetSize(w - inset * 2, height)
    self.counter:SetPos(inset, math.floor((h - height) * 0.5))
end

function PANEL:SetValue(value, silent)
    local nextValue = clamp(tonumber(value) or self.low, self.low, self.high)
    if nextValue == self.value then return end
    self.counter:SetValue(string.format("%g", nextValue), silent)
    base.SetValue(self, nextValue, silent)
end

function PANEL:Step(dir)
    self:SetValue(math.Round((self.value + dir * self.step) * 1e6) / 1e6)
end

function PANEL:Begin(x)
    local size = min(self:GetTall(), self:GetWide() / 3)
    if x > size and x < self:GetWide() - size then return false end
    self.direction = x <= size and -1 or 1
    self.repeatAt = RealTime() + 0.42
    self:Step(self.direction)
    return IsValid(self)
end

function PANEL:Think()
    if not self.down or self.disabled or RealTime() < self.repeatAt then return end
    self.repeatAt = RealTime() + 0.09
    local x, y = self:CursorPos()
    if y < 0 or y > self:GetTall() or x < 0 or x > self:GetWide() then return end
    if self.direction == 1 then x = self:GetWide() - x end
    if x <= min(self:GetTall(), self:GetWide() / 3) then self:Step(self.direction) end
end

function PANEL:Key(key)
    if key == KEY_LEFT or key == KEY_DOWN then
        self:Step(-1)
    elseif key == KEY_RIGHT or key == KEY_UP then
        self:Step(1)
    else
        return false
    end
    return true
end

function PANEL:OnMouseWheeled(delta)
    if self.disabled or delta == 0 then return end
    self:Step(delta > 0 and 1 or -1)
    return true
end

function PANEL:Paint(w, h)
    local size = min(h, w / 3)
    local mx = self:CursorPos()
    ui.layer(0, 0, w, h, self.options)
    self.counter.disabled = self.disabled
    for dir = -1, 1, 2 do
        local x = dir < 0 and size * 0.5 or w - size * 0.5
        local muted = self.disabled or (dir < 0 and self.value <= self.low) or (dir > 0 and self.value >= self.high)
        local hot = not muted and self:IsHovered() and abs(mx - x) <= size * 0.5
        local down = hot and self.down and self.direction == dir
        local pulse = spring(self, dir, down and -1 or hot and 0.65 or 0, 25, 0.56, 0)
        local r = size * (0.39 + 0.04 * pulse)
        gfx.drawCircle(x, h * 0.5, 2 * r, Color(255, 255, 255, muted and 9 or 23 + 16 * pulse))
        local c = muted and dim or white
        local span = math.Round(r * 0.35)
        gfx.draw(1, x - span, h * 0.5 - 1, 2 * span, 2, c)
        if dir > 0 then gfx.draw(1, x - 1, h * 0.5 - span, 2, 2 * span, c) end
    end
end

vgui.Register("libNyxStepper", PANEL, "libNyxPanel")

function ui.stepper(parent, opt)
    return vgui.Create("libNyxStepper", parent):Configure(opt or {})
end

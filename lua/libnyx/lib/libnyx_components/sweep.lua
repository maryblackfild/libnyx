local ui, gfx = libNyx.ui.glass, libNyx.graphics

local PANEL = {}
local colors = { 0x3394ff, 0x25ed76, 0xc063ff, 0xc8d1eb }

function PANEL:Configure(x, y, kind, reveal, strength, gather, speed)
    local parent = self:GetParent()
    self:SetSize(parent:GetWide(), parent:GetTall())
    self.originX, self.originY = x, y
    self.reveal, self.strength, self.gather = reveal, strength, gather
    parent.wave = self
    self:SetMouseInputEnabled(false)
    self:SetKeyboardInputEnabled(false)
    self:SetZPos(20000)
    self.start = RealTime()
    local custom = IsColor(kind)
    self.palette = reveal and 5 or custom and 6 or math.Clamp(kind or 0, 0, 4)
    self.rgb = custom and (math.Round(kind.r) * 65536 + math.Round(kind.g) * 256 + math.Round(kind.b)) or colors[self.palette] or 0
    self.tempo = ui.tempo * math.Clamp(tonumber(speed) or ui.rippleSpeed, 0.25, 2)
    return self
end

function PANEL:Paint(w, h)
    local elapsed = (RealTime() - self.start) * self.tempo
    local power = self.strength or 1
    local sx, sy = self:LocalToScreen(0, 0)
    local parent = self:GetParent()
    if self.source then
        if not IsValid(self.source) then
            self:Remove()
            return
        end
        local x, y = self.source:LocalToScreen(self.source:GetWide() * 0.5, self.source:GetTall() * 0.5)
        self.originX, self.originY = x - sx, y - sy
        self.gather = 1 - math.exp(-elapsed * 1.65)
        gfx.sweep(0, 0, w, h, x, y, 0, 0, 96, self.gather * power, 0, self.palette, sx, sy, parent.frameRadius)
        return
    end
    local delay = (self.reveal or self.gather) and 0 or 0.16
    local time = math.max(0, elapsed - delay)
    local t = time / 1.45
    if t >= 1 then
        self:Remove()
        return
    end
    local pull = self.gather or (self.reveal and 0 or ui.smooth(0, delay, elapsed))
    pull = pull * power * math.exp(-time * 5.1) * (math.cos(time * 18) + 5.1 / 18 * math.sin(time * 18))
    local width = math.Clamp(math.min(w, h) * 0.32, 36, 320)
    local x, y = math.max(self.originX, w - self.originX), math.max(self.originY, h - self.originY)
    local radius = math.sqrt(x * x + y * y)
    local front = (radius + width * 0.55) * (1 - (1 - t) ^ 2.45)
    if self.reveal then front = front - width * 0.4 * (1 - ui.smooth(0, 0.1, t)) end
    local energy = ui.smooth(0, 0.115, t) * (1 - ui.smooth(0.52, 1, t)) * power
    gfx.sweep(0, 0, w, h, sx + self.originX, sy + self.originY, front, energy,
        width, pull, t, self.palette, sx, sy, parent.frameRadius, self.reveal, self.reveal and 1.15 or 1, self.rgb)
end

function PANEL:OnRemove()
    local parent = self:GetParent()
    if IsValid(parent) and parent.wave == self then parent.wave = nil end
end

vgui.Register("libNyxSweep", PANEL, "libNyxPanel")

function ui.sweep(parent, x, y, kind, reveal, strength, gather, speed)
    if not IsValid(parent) then return end
    if IsValid(parent.wave) then parent.wave:Remove() end
    return vgui.Create("libNyxSweep", parent):Configure(x, y, kind, reveal, strength, gather, speed)
end

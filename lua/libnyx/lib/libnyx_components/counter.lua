local ui, gfx = libNyx.ui.glass, libNyx.graphics
local label, spring = ui.label, ui.spring
local white, dim = ui.white, ui.dim
local abs, floor, min, max = math.abs, math.floor, math.min, math.max

local PANEL = {}

function PANEL:Configure(opt)
    self:ApplyOptions(opt, 280, 64)
    self:SetMouseInputEnabled(false)
    self.fontSize = opt.size or 52
    surface.SetFont(libNyx.ui.font(self.fontSize))
    self.stride = max(self.fontSize * 0.59, (surface.GetTextSize("0")))
    self.digits, self.places = {}, {}
    self:OnChange(opt.value or 0)
    return self
end

function PANEL:SetValue(value, silent)
    if self.value == value then return end
    self.value = value
    self:OnChange(value, silent)
end

function PANEL:OnChange(value, silent)
    if silent then self.digits, self.motion = {}, {} end
    self.display = tostring(value)
    self.total = 0
    local point = self.display:find(".", 1, true)
    local k = point and point - #self.display or 0
    for i = #self.display, 1, -1 do
        local c = self.display:sub(i, i)
        local n = tonumber(c)
        if n then
            k = k + 1
            self.places[i] = k
            local prev = self.digits[k] or n
            self.digits[k] = prev + (n - prev + 5) % 10 - 5
            if not self.motion[k] then self.motion[k] = { x = prev, v = 0 } end
        end
        self.total = self.total + (n and self.stride or self.stride * 0.46)
    end
    if not silent and self.options.onChange then self.options.onChange(self, value) end
end

function PANEL:Paint(w, h)
    local opt = self.options
    local x = (w - spring(self, "width", self.total, 18, 0.89) - (opt.unit and 52 or 0)) * 0.5
    local color = self.disabled and dim or white
    local speed = 0
    for i = 1, #self.display do
        local c = self.display:sub(i, i)
        local k = self.places[i]
        if tonumber(c) then
            local n, v = spring(self, k, self.digits[k], 13 + i, 0.8)
            speed = max(speed, abs(v))
            for j = floor(n), floor(n) + 1 do
                local delta = j - n
                if abs(delta) < 1 then
                    label(
                        tostring(j % 10),
                        self.fontSize,
                        x + self.stride * 0.5,
                        h * 0.5 + delta * h,
                        ColorAlpha(color, 255 * (1 - abs(delta) ^ 2))
                    )
                end
            end
            x = x + self.stride
        else
            if c == "." then
                gfx.drawCircle(x + self.stride * 0.23, h * 0.5 + self.fontSize * 0.255, self.fontSize * 0.115, color)
            else
                label(c, self.fontSize, x + self.stride * 0.23, h * 0.5, color)
            end
            x = x + self.stride * 0.46
        end
    end
    if speed > 0.14 then
        local bw = w - (opt.unit and 52 or 0)
        gfx.effect("motion", 0, 0, bw, h, bw, h, 0, min(1, speed / 15), 0, 11, 0, 0)
    end
    if opt.unit then label(opt.unit, 20, x + 10, h * 0.5 + self.fontSize * 0.2, dim, TEXT_ALIGN_LEFT) end
end

vgui.Register("libNyxCounter", PANEL, "libNyxPanel")

function ui.counter(parent, opt)
    return vgui.Create("libNyxCounter", parent):Configure(opt or {})
end

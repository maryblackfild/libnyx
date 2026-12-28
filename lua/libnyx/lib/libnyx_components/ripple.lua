local ui, gfx = libNyx.ui.glass, libNyx.graphics
local base = vgui.GetControlTable("libNyxPanel")
local spring = ui.spring
local white, ink = ui.white, ui.ink
local clamp, floor, min, max = math.Clamp, math.floor, math.min, math.max

local PANEL = {}

function PANEL:Configure(opt)
    self:ApplyOptions(opt, 350, 436)
    self.paths = opt.images
        or {
            "libnyx/libnyx_ripple_1.png",
            "libnyx/libnyx_ripple_2.png",
            "libnyx/libnyx_ripple_3.png",
            "libnyx/libnyx_ripple_4.png",
        }
    self.value = clamp(floor(tonumber(opt.value) or 1), 1, max(1, #self.paths))
    self.index = self.value
    self:SetCursor("arrow")
    if not opt.onClick then self.DoClick = self.Next end
    return self
end

function PANEL:SetValue(index, silent)
    if not self.paths[index] then return end
    base.SetValue(self, index, silent)
end

function PANEL:Next()
    local count = #self.paths
    if count > 1 then self:SetValue(self.value % count + 1) end
end

function PANEL:Begin(x, y)
    return self.buttonY and (x - self:GetWide() * 0.5) ^ 2 + (y - self.buttonY) ^ 2 <= self.size ^ 2 * 0.25 or false
end

function PANEL:Finish(x, y)
    if self:Begin(x, y) then self:DoClick() end
end

function PANEL:Paint(w, h)
    local opt = self.options
    local back = ui.getWallpaper(self.paths[self.index])
    if not back then return end
    local size = min(opt.size or 56, w * 0.36, h * 0.25)
    local x, y = w * 0.5, h - size * 0.5 - min(h * 0.06, 24)
    self.size, self.buttonY = size, y
    local mx, my = self:CursorPos()
    local hot = not self.disabled and self:IsHovered() and self:Begin(mx, my)
    if self.hotButton ~= hot then
        self.hotButton = hot
        self:SetCursor(hot and "hand" or "arrow")
    end
    if not self.target and self.index ~= self.value and ui.getWallpaper(self.paths[self.value]) then
        self.target, self.progress = self.value, 0
    end
    local radius = opt.radius or 26
    if self.target then
        local speed = clamp(opt.rippleSpeed or ui.rippleSpeed, 0.1, 4)
        self.progress = min(1, self.progress + RealFrameTime() * speed * ui.tempo / 1.45)
        local t = self.progress
        local width = min(w, h) * 0.22
        local reach = math.sqrt(x * x + y * y)
        local pull = math.sin(math.pi * min(1, t * 3.6)) ^ 2 * min(w, h) / 540
        local travel = 1 - (1 - t) ^ 1.55
        local wave = -width + (reach + width * 2.15) * travel
        local energy = math.sin(math.pi * 0.5 * min(1, t * 5, (1 - t) * 3.2)) ^ 2
        gfx.wallpaper(self, w, h, ui.getWallpaper(self.paths[self.target]), back, radius, 0, wave, energy, pull, t, y)
        if t == 1 then
            self.index, self.target = self.target, nil
        end
    else
        gfx.wallpaper(self, w, h, back, back, radius, 0)
    end
    local press = spring(self, "button", self.down and -1 or hot and 0.45 or 0, 26, 0.62, 0)
    local d = size * (1 + press * 0.1)
    gfx.ensureFb(true)
    ui.layer(
        x - d * 0.5,
        y - d * 0.5,
        d,
        d,
        { color = ink, tint = 0.36 - press * 0.06, refraction = 12, blur = 2, frost = 0.22 }
    )
    ui.icon("layers_2", x, y, math.Round(d * 0.45), white)
end

vgui.Register("libNyxRipple", PANEL, "libNyxPanel")

function ui.ripple(parent, opt)
    return vgui.Create("libNyxRipple", parent):Configure(opt or {})
end

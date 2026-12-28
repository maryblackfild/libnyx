local ui, gfx = libNyx.ui.glass, libNyx.graphics
local label, spring = ui.label, ui.spring
local white = ui.white
local clamp, abs, min, max = math.Clamp, math.abs, math.min, math.max

local PANEL = {}

function PANEL:Configure(opt)
    self:ApplyOptions(opt, 160, 64)
    self.text = opt.text or ""
    return self
end

function PANEL:SetPending(state)
    self.pending, self.disabled = state, state or self.options.disabled
end

function PANEL:Paint(w, h)
    local opt = self.options
    local menu = IsValid(self.popup) and self.popup
    if menu and menu.unified then return end
    local hot = not self.disabled and not (menu and menu.sag)
        and (self.down or self:IsHovered() or self.settle and self.settle > RealTime())
    local hx = spring(self, "hx", hot and 1 or 0, 17, 0.42, 0)
    local hy = spring(self, "hy", hot and 1 or 0, 12, 0.34, 0)
    local press = spring(self, "press", self.down and 1 or 0, 16, 0.6, 0)
    local mx, my = self:CursorPos()
    local tx = self.down and clamp((mx - self.px) * 0.22, -9, 9) or 0
    local ty = self.down and clamp((my - self.py) * 0.22, -7, 7) or 0
    local x = w * 0.5 + spring(self, "x", tx, 24, 0.5, 0)
    local y = h * 0.5 + spring(self, "y", ty, 24, 0.5, 0)
    local bw = w - 22 + hx * 10 + press * 5 + abs(tx) * 0.5
    local bh = h - 18 + hy * 6 + press * 3 + abs(ty) * 0.5
    x = clamp(x, bw * 0.5, w - bw * 0.5)
    y = clamp(y, bh * 0.5, h - bh * 0.5)
    if menu and menu.sag then
        menu.growX, menu.growY = bw - w + 22, bh - h + 18
        y = y + menu.dir * menu.sag
        bw, bh = bw + 2 * menu.squeeze, bh + 2 * menu.swell
    end
    local left, top = x - bw * 0.5, y - bh * 0.5
    local tint = opt.color or white
    if self.reflector then
        self.lightX, self.lightY, self.lightW, self.lightH = x, y, bw, bh
        self.lightColor = tint
    end
    if self.flash then
        local phase = (RealTime() - self.flash) * ui.tempo
        local amount = min(phase * 14, 1) * math.exp(-max(phase - 0.16, 0) * 5.5)
        tint = Color(Lerp(amount, tint.r, 44), Lerp(amount, tint.g, 198), Lerp(amount, tint.b, 255))
        if phase > 1.3 then self.flash = nil end
    end
    local g = gfx.liquid(left, top, bw, bh)
        :Rad(opt.radius or bh * 0.5)
        :Shape(gfx.SHAPE_CIRCLE)
        :Tint(tint)
        :TintStrength((opt.tint or (opt.color and 0.94 or 0.035)) + hx * 0.025)
        :Refraction((opt.refraction or 22) + press * 4)
        :Depth(0.6 + press * 0.32)
        :Dispersion(0.22)
        :GlassBlur(0.12, 1.3)
        :Shimmer(0.88 + hx * 0.23 + press * 0.24)
        :Alpha(self.disabled and not self.pending and 0.5 or 1)
    if hot or self.down then g:CursorUV((mx - left) / bw, (my - top) / bh, bh * 1.6, 0.002 + press * 0.003, 1.5) end
    g:Draw()
    if opt.spectrum and opt.spectrum > 0 and not self.disabled then
        local r = min(bw * 0.5, bh * 0.5, opt.radius or bh * 0.5)
        gfx.effect("aurora", left, top, bw, bh, bw, bh, r, opt.spectrum * (0.7 + 0.3 * hx), 0, 0, RealTime(), 0)
    end
    if not opt.color and not self.disabled then
        local light = 18 + clamp(hx, 0, 1) * 19 + clamp(press, 0, 1) * 21
        gfx.drawOutlined(
            opt.radius or bh * 0.5,
            left,
            top,
            bw,
            bh,
            Color(255, 255, 255, light),
            1,
            gfx.SHAPE_CIRCLE
        )
    end
    if self.pending then
        ui.spinner(x, y)
        return
    end
    if menu and menu.sag then
        menu.press = press
        return
    end
    if opt.icon then opt.icon(self, x, y, press) end
    label(self.text, opt.size or 17, x + (opt.offset or 0), y, opt.textColor)
end

vgui.Register("libNyxButton", PANEL, "libNyxPanel")

function ui.button(parent, opt)
    return vgui.Create("libNyxButton", parent):Configure(opt or {})
end

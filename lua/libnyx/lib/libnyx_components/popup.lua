local ui, gfx = libNyx.ui.glass, libNyx.graphics
local label, spring, smooth = ui.label, ui.spring, ui.smooth
local white, dim, blue = ui.white, ui.dim, ui.blue

local danger = Color(255, 97, 100)

local PANEL = {}

function PANEL:Configure(anchor, opt)
    anchor.popup = self
    self.anchor, self.options = anchor, opt
    self.groupIndex = opt.groupIndex
    self.popover = opt.kind == "popover"
    self.stretch, self.morph = opt.opening == "stretch", opt.opening == "morph"
    self.unified = not self.stretch and not opt.keepAnchor
    self.anchorX, self.anchorY = anchor:LocalToScreen(0, 0)
    local w, h = anchor:GetSize()
    self.ax, self.ay = self.anchorX + w * 0.5, self.anchorY + h * 0.5
    self.aw = math.max(1, w - 22)
    self.ah = math.max(1, h - (self.groupIndex and 16 or 18))
    self.header = self.popover and 96 or opt.title and 48 or 9
    self.stride = (self.popover or opt.select) and 46 or 42
    self.fullW = math.min(ScrW() - 24, opt.width or (opt.select and self.aw or 242))
    self.fullH = self.header + self.stride * #opt.items + (self.popover and 13 or 9)

    local gap = self.ah * 0.5 + (self.morph and 0 or self.stretch and 12 or 8)
    local bottom = self.ay + gap
    local top = self.ay - gap - self.fullH
    self.above = bottom + self.fullH > ScrH() - 10 and top >= 10
    self.dir = self.above and -1 or 1
    self.top = math.Clamp(self.above and top or bottom, 10, math.max(10, ScrH() - self.fullH - 10))
    local width = (self.morph or self.stretch) and self.fullW or self.aw
    self.left = math.Clamp(self.ax - width * 0.5, 12, ScrW() - self.fullW - 12)

    local duration = self.morph and 0.48 or self.stretch and 0.52 or 0.46
    self.scale = duration / math.max(0.12, opt.duration or duration)
    self.mask = { shape = gfx.SHAPE_CIRCLE }
    self.progress, self.out, self.throw = 0, 0, 0
    if self.morph then
        self.zoom = Matrix()
        self.way = (opt.from or (self.popover and "bottom" or "top")) == "bottom" and -1 or 1
        self.waited, self.cross, self.calm, self.drop, self.glow = 0, 0, 0, 0, 0
        self.motion.recoil = { x = 0, v = 1 }
    end
    self:SetSize(ScrW(), ScrH())
    self:SetCursor("arrow")
    self:MakePopup()
    self.index = opt.select and anchor.value or 1
    self:RequestFocus()
    return self
end

function PANEL:Close() self.closing = true end

function PANEL:Pick(i)
    local anchor, opt = self.anchor, self.options
    local item = opt.items[i]
    if self.closing or not item or item.disabled then return end
    self:Close()
    if not IsValid(anchor) then return end
    if opt.select then
        anchor.text = item.text
        anchor:SetValue(i)
    end
    if item.onClick and IsValid(anchor) then item.onClick(anchor, i) end
    if opt.onSelect and IsValid(anchor) then opt.onSelect(anchor, i, item) end
end

function PANEL:OnCursorMoved(mx, my)
    if self.morph then my = my - (self.ride or 0) end
    local i = math.floor((my - self.top - self.header) / self.stride) + 1
    if mx >= self.left and mx < self.left + self.fullW and self.options.items[i] then self.index = i end
end

function PANEL:OnMousePressed(code)
    if code ~= MOUSE_LEFT then
        self:Close()
        return
    end
    local mx, my = self:CursorPos()
    if self.morph then my = my - (self.ride or 0) end
    if mx < self.left or mx >= self.left + self.fullW or my < self.top or my >= self.top + self.fullH then
        self:Close()
        if IsValid(libNyx.ui.window) and not libNyx.ui.window:Inside(mx, my) then libNyx.ui.window:Remove() end
        return
    end
    if self.progress < 0.9 then return end
    self:Pick(math.floor((my - self.top - self.header) / self.stride) + 1)
end

function PANEL:OnKeyCodePressed(key)
    if key == KEY_ESCAPE then
        self:Close()
    elseif key == KEY_ENTER or key == KEY_SPACE then
        self:Pick(self.index)
    elseif key == KEY_DOWN or key == KEY_UP or key == KEY_TAB then
        local dir = key == KEY_UP and -1 or 1
        for _ = 1, #self.options.items do
            self.index = (self.index - 1 + dir) % #self.options.items + 1
            if not self.options.items[self.index].disabled then break end
        end
    end
end

function PANEL:Think()
    local anchor, opt = self.anchor, self.options
    local fullW, fullH = self.fullW, self.fullH
    local groupIndex = self.groupIndex
    if not IsValid(anchor) or not anchor:IsVisible() then
        self:Remove()
        return
    end
    local sx, sy = anchor:LocalToScreen(0, 0)
    if sx ~= self.anchorX or sy ~= self.anchorY then
        local dx, dy = sx - self.anchorX, sy - self.anchorY
        self.anchorX, self.anchorY = sx, sy
        self.ax, self.ay = self.ax + dx, self.ay + dy
        self.left, self.top =
            math.Clamp(self.left + dx, 12, ScrW() - fullW - 12),
            math.Clamp(self.top + dy, 10, math.max(10, ScrH() - fullH - 10))
    end
    if groupIndex then
        local start = anchor.starts[groupIndex]
        self.aw = math.max(1, anchor.ends[groupIndex] - start)
        self.ax = sx + start + self.aw * 0.5
        self.left = math.Clamp(self.ax - fullW * 0.5, 12, ScrW() - fullW - 12)
    end
    local closing = self.closing
    local done
    if self.stretch then
        local gap = ((self.above and self.top + fullH or self.top) - self.ay) * self.dir - self.ah * 0.5
        done = ui.stretchFrame(self, self.aw, self.ah, fullW, fullH, gap, #opt.items, self.scale)
    else
        local dt = math.min(RealFrameTime(), 0.064) * self.scale * (ui.quick and 1 or ui.tempo)
        local target = closing and 0 or 1
        local alpha
        if self.morph then
            if ui.quick then dt = dt * (closing and 2.08 or 3.4) end
            local held = not closing and self.waited < 0.04
            self.waited = self.waited + dt
            if not held then
                self.progress = spring(self, "open", target, closing and 14 or 30, 1, 0, dt)
                self.cross = spring(self, "cross", target, closing and 14 or 16, closing and 1 or 0.58, 0, dt)
                self.calm = spring(self, "calm", target, closing and 14 or 12, 1, 0, dt)
            end
            if closing or self.waited >= 0.2 then
                self.drop = spring(self, "drop", target, closing and 14 or 9, 1, 0, dt)
            end
            local recoil, v =
                spring(self, "recoil", 0, closing and 14 or 17.5 / math.sqrt(8), closing and 1 or 0.6, 0, dt)
            if math.abs(recoil) < 0.006 and math.abs(v) < 0.02 then
                self.motion.recoil.x, self.motion.recoil.v, recoil = 0, 0, 0
            end
            self.throw = recoil * 60 * self.way
            local pulse = smooth(0, 0.16, self.waited) * (1 - smooth(0.16, 0.56, self.waited))
            self.glow = closing and self.glow * math.exp(-dt * 12) or pulse
            alpha = smooth(0, 0.75, self.calm)
            done = closing and math.max(self.progress, self.cross, self.calm) < 0.004
        else
            local period = closing and (ui.quick and 0.27 or 0.56) or (ui.quick and 0.4 or 0.94)
            local f, v = spring(self, "open", target, 2 * math.pi / period, closing and 0.9 or 0.82, 0, dt)
            self.progress = f
            alpha = smooth(0.4, 0.9, f)
            done = closing and f <= 0.012 and math.abs(v) <= 0.15
        end
        self.out = closing and math.min(alpha, math.max(0, self.out - dt / 0.12)) or alpha
    end
    if not done then return end
    if not self.morph and not self.stretch then anchor.settle = RealTime() + 0.16 end
    self:Remove()
    if IsValid(anchor) then anchor:RequestFocus() end
end

function PANEL:Paint()
    local anchor, opt = self.anchor, self.options
    local ax, ay, aw0, ah0 = self.ax, self.ay, self.aw, self.ah
    local left, top, fullW, fullH = self.left, self.top, self.fullW, self.fullH
    local dir, way, zoom = self.dir, self.way, self.zoom
    if not IsValid(anchor) then return end
    local f = self.progress
    local bx, by, bw, bh, radius
    local triggerY, triggerW, triggerH = ay, 0, 0
    local bridge, mode, neck, glow = 0, 0, 0, 0
    local frost, away
    if self.stretch then
        if not self.center then return end
        triggerY = ay + dir * self.sag
        triggerW = aw0 + 2 * self.squeeze + (self.growX or 0)
        triggerH = ah0 + 2 * self.swell + (self.growY or 0)
        bx, by = Lerp(f, ax, left + fullW * 0.5), ay + dir * self.center
        bw, bh = self.span, self.length
        radius, bridge, mode, neck = self.radius, self.bridge, -self.small, dir * self.neck
        frost = (1 - smooth(0, 0.35, self.pull)) * smooth(0.35, 0.8, f)
    else
        local fx, fy
        local startY = ay + self.throw
        if self.morph then
            local tall = math.abs(fullH - ah0) >= math.abs(fullW - aw0)
            fx, fy = tall and self.cross or f, tall and f or self.cross
            mode, neck, glow = 1, Lerp(smooth(0.04, 0.54, self.waited), -1.25, 1.25), self.glow
            frost = smooth(0, 0.05, self.calm)
            away = smooth(0, 0.02, f)
        else
            fx = f >= 1 and f or math.max(f, 0) ^ 1.4
            fy = f >= 1 and f or 1 - (1 - math.max(f, 0)) ^ 1.6
            frost = smooth(0, 0.3, f)
            away = smooth(0.02, 0.3, f)
        end
        bx, by = ax + (left + fullW * 0.5 - ax) * fx, startY + (top + fullH * 0.5 - startY) * fy
        bw, bh = aw0 + (fullW - aw0) * fx, ah0 + (fullH - ah0) * fy
        local half = math.min(bw, bh) * 0.5
        if self.morph then
            by = by - way * 60 * math.max(0, f - self.drop)
            self.ride = by - top - fullH * 0.5
            radius = math.min(half, Lerp(smooth(0.3, 1, self.calm), half, 26))
        else
            local own = Lerp(math.Clamp(f, 0, 1), math.min(aw0, ah0) * 0.5, math.min(24, half))
            radius = math.min(half, Lerp(smooth(0.35, 0.8, f), math.max(own, 0.68 * half), own))
        end
    end
    local l = math.min(ax - triggerW * 0.5, bx - bw * 0.5) - 20
    local u = math.min(triggerY - triggerH * 0.5, by - bh * 0.5) - 20
    local w = math.max(ax + triggerW * 0.5, bx + bw * 0.5) + 20 - l
    local h = math.max(triggerY + triggerH * 0.5, by + bh * 0.5) + 20 - u
    local old = surface.GetAlphaMultiplier()
    if self.groupIndex then surface.SetAlphaMultiplier(old * smooth(0, 0.2, self.phase)) end
    gfx.effect("popup", l, u, w, h,
        w, h, radius, bridge,
        ax - l, triggerY - u, triggerW * 0.5, triggerH * 0.5,
        bx - l, by - u, bw * 0.5, bh * 0.5,
        mode, neck, glow, Lerp(frost, self.stretch and 0.84 or 0.34, 0.92) - 0.24 * glow
    )
    if self.groupIndex then surface.SetAlphaMultiplier(old) end
    if self.stretch and self.press then
        if opt.icon then opt.icon(anchor, ax, triggerY, self.press) end
        label(anchor.text or "", opt.size or 17, ax + (opt.offset or 0), triggerY, opt.textColor)
    elseif self.unified and away < 1 then
        label(anchor.text or "", opt.size or 17, ax + (opt.offset or 0), by, Color(255, 255, 255, 255 * (1 - away)))
    end
    local alpha = self.out
    if alpha <= 0 or self.stretch and self.reveal == 0 then return end
    local clip = math.abs(bw - fullW) > 0.5 or math.abs(bh - fullH) > 0.5
    if clip then
        self.mask.radius = radius
        libNyx.ui.draw.beginMask(bx - bw * 0.5, by - bh * 0.5, bw, bh, self.mask)
    end
    local px, py = left, top
    if self.morph then
        px, py = bx - fullW * 0.5, by - fullH * 0.5
        if clip then
            local sx, sy = bw / fullW, bh / fullH
            local even = math.sqrt(sx * sy)
            sx = math.Clamp(sx, even / 1.06, even * 1.06)
            sy = math.Clamp(sy, even / 1.06, even * 1.06)
            local dx, dy = math.max(1, fullW * 0.5 - 15) * sx, (fullH * 0.5 - 13) * sy
            local x, y = bw * 0.5 - radius, bh * 0.5 - radius
            local fit = math.min(1, (bw * 0.5 + 0.5) / dx, (bh * 0.5 + 0.5) / dy)
            if dx * fit > x and dy * fit > y then
                local dot = dx * x + dy * y
                local len = dx * dx + dy * dy
                local root = dot * dot - len * (x * x + y * y - (radius + 0.5) ^ 2)
                fit = math.min(fit, (dot + math.sqrt(math.max(0, root))) / len)
            end
            sx, sy = sx * fit, sy * fit
            zoom:SetUnpacked(sx, 0, 0, bx * (1 - sx), 0, sy, 0, by * (1 - sy), 0, 0, 1, 0, 0, 0, 0, 1)
            cam.PushModelMatrix(zoom, true)
        end
    end
    surface.SetAlphaMultiplier(old * alpha)
    if opt.title then label(opt.title, 20, px + 21, py + 27, white, 0) end
    if self.popover then
        label(opt.description or "", 15, px + 21, py + 54, dim, 0)
        label(opt.second or "", 15, px + 21, py + 74, dim, 0)
    end
    local slot = spring(self, "row", self.index, 22, 0.82)
    local reverse = self.groupIndex and self.above
    local order = reverse and #opt.items - self.index or self.index - 1
    local selected = self.stretch and math.Clamp((self.reveal - 0.06 * order) / 0.22, 0, 1) or 1
    surface.SetAlphaMultiplier(old * alpha * selected)
    if not self.popover then
        gfx.draw(15, px + 9, py + (self.header + (slot - 1) * self.stride), fullW - 18, self.stride, Color(255, 255, 255, 25))
    end
    for i, item in ipairs(opt.items) do
        local delay = reverse and #opt.items - i or i - 1
        local show = self.stretch and smooth(0, 0.22, self.reveal - 0.06 * delay) or 1
        surface.SetAlphaMultiplier(old * alpha * show)
        local row = py + (self.header + (i - 0.5) * self.stride) + (1 - show) * (reverse and -6 or 6)
        local c = item.disabled and dim or item.danger and danger or white
        if self.popover then
            gfx.draw(21, px + 15, row - 20, fullW - 30, 40, Color(255, 255, 255, self.index == i and 54 or 25))
        end
        local ix = px + (self.popover and 40 or 29)
        if item.icon then ui.icon(item.icon, ix, row, 17, c) end
        label(item.text, self.popover and 17 or 16, item.icon and ix + 19 or px + 21, row, c, 0)
        if opt.select and anchor.value == i then
            ui.icon("check", px + fullW - 27, row, 18, blue)
        elseif item.hint then
            label(item.hint, 14, px + fullW - 21, row, dim, TEXT_ALIGN_RIGHT)
        end
    end
    surface.SetAlphaMultiplier(old)
    if clip then
        if self.morph then cam.PopModelMatrix() end
        libNyx.ui.draw.endMask()
    end
end

vgui.Register("libNyxPopup", PANEL, "libNyxPanel")

function ui.popup(anchor, opt)
    if not IsValid(anchor) or not opt.items or #opt.items == 0 then return end
    if opt.groupIndex and (not anchor.starts or not anchor.starts[opt.groupIndex]) then return end
    if IsValid(anchor.popup) then anchor.popup:Remove() end
    return vgui.Create("libNyxPopup"):Configure(anchor, opt)
end

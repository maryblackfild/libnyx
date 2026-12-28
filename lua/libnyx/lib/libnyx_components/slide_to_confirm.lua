local ui, gfx = libNyx.ui.glass, libNyx.graphics
local fonts, label, spring = ui.fonts, ui.label, ui.spring
local white, blue, track = ui.white, ui.blue, ui.track
local clamp, abs, min, max = math.Clamp, math.abs, math.min, math.max

local pearl, smoke = Color(247, 247, 249), Color(63, 64, 68)

local PANEL = {}

function PANEL:Configure(opt)
    self:ApplyOptions(opt, 306, 84)
    self.pad = opt.padding or 10
    self.text = opt.text or "Slide to confirm"
    surface.SetFont(fonts.body20)
    self.textWidth, self.textHeight = surface.GetTextSize(self.text)
    self.pendingText = opt.pending or "Confirming..."
    self.successText = opt.success or "Confirmed"
    surface.SetFont(fonts[17])
    self.pendingWidth = surface.GetTextSize(self.pendingText)
    self.successWidth = surface.GetTextSize(self.successText)
    self.shimmer = 0
    self.goal, self.value = 0, false
    return self
end

function PANEL:Reset()
    local opt = self.options
    if self.down then self:MouseCapture(false) end
    self.down, self.started = false, nil
    self.shimmer = 0
    self.value, self.goal, self.disabled = false, 0, opt.disabled
    self.arrived, self.greeted, self.resetAt = nil, nil, nil
    self.reopening = self.motion.collapse and self.motion.collapse.x > 0.09
    if opt.onReset then opt.onReset(self) end
end

function PANEL:Begin(x)
    if self.reopening then return false end
    local span = self:GetWide() - self:GetTall()
    local thumb = (self.motion.thumb and self.motion.thumb.x or 0) * span + self:GetTall() * 0.5
    if self.value or abs(x - thumb) > self:GetTall() * 0.5 - self.pad + 2 then return false end
    self.grab = x - thumb
    self.lastX, self.lastTime, self.velocity = x, RealTime(), 0
end

function PANEL:Drag(x)
    local h = self:GetTall()
    self.goal = clamp((x - self.grab - h * 0.5) / max(1, self:GetWide() - h), 0, 1)
    local now = RealTime()
    local dt = now - self.lastTime
    if dt > 0 and x ~= self.lastX then
        self.velocity = (x - self.lastX) / dt
        self.lastX, self.lastTime = x, now
    end
    if self.down and self.goal >= 1 then self:Commit() end
end

function PANEL:Commit()
    local opt = self.options
    if self.value or self.disabled then return end
    if self.down then
        self.down = false
        self:MouseCapture(false)
    end
    self.goal, self.disabled, self.started = 1, true, RealTime()
    self:SetValue(true)
    if IsValid(self) and opt.onConfirm then opt.onConfirm(self) end
end

function PANEL:Finish(x)
    if self.value then return end
    self:Drag(x)
    local flick = self.goal >= 0.5 and RealTime() - self.lastTime < 0.1 and self.velocity >= 600
    if self.goal < (self.options.threshold or 0.9) and not flick then
        self.goal = 0
        return
    end
    self:Commit()
end

function PANEL:Paint(w, h)
    local opt = self.options
    local r = h * 0.5
    if self.resetAt and RealTime() >= self.resetAt then self:Reset() end
    local d, travel = max(1, h - 2 * self.pad - 7), max(0, w - h)
    local goal = self.reopening and 1 or self.goal
    local thumb, v =
        spring(self, "thumb", goal, self.down and 42 or self.value and 23 or 19, self.value and 1 or 0.84, 0)
    local moving = abs(thumb - goal) * travel > 0.65
    if self.value and not moving and not self.arrived then
        self.arrived = true
        self.motion.thumb.x, self.motion.thumb.v = 1, 0
        thumb = 1
        self.motion.popX, self.motion.popY = { x = 0, v = -9 }, { x = 0, v = 8 }
    end
    local shrink = clamp(spring(self, "collapse", self.arrived and 1 or 0, 16, 1, 0), 0, 1)
    if self.reopening and shrink <= 0.09 then
        self.reopening = nil
    end
    local active = self.down or self.value and not self.arrived
    local press = spring(self, "open", active and 1 or 0, 18, active and 0.72 or 1, 0)
    local membrane = spring(self, "membrane", self.down and 1 or 0, 24, self.down and 0.52 or 1, 0)
    local elapsed = self.started and (RealTime() - self.started) * ui.tempo or 0
    local pending = self.value and elapsed < (opt.pendingTime or (opt.arrow and 1 or 0.63))
    local done = self.value and not pending and shrink > 0.99
    if done and not self.greeted then
        self.greeted = RealTime()
        self.motion.popX, self.motion.popY = { x = 0, v = 29 }, { x = 0, v = 18.7 }
        if opt.resetAfter and opt.resetAfter > 0 then self.resetAt = RealTime() + opt.resetAfter end
    end
    local swapping = done or self.reopening and shrink > 0.75
    local dissolve = spring(self, "dissolve", swapping and 1 or 0, 40, 1, 0)
    local t = clamp(spring(self, "glass", (self.down or self.value and not done) and 1 or 0, 19, 1, 0), 0, 1)
    local progress = clamp(thumb, 0, 1)
    local squash = min(0.2, 1.15 * max(0, -thumb) * travel / d)
    local x = r + clamp(thumb * travel, -self.pad * 0.6, travel + self.pad * 0.6)
    local left = self.pad + min(progress, shrink) * travel
    local trackH = h - self.pad * 2
    local bg = opt.track or track
    if dissolve > 0 then bg = ColorAlpha(bg, bg.a * (1 - dissolve)) end
    local width = w - self.pad - left
    if membrane > 0.001 then
        local swell = min(max(self.pad - 2, 0), trackH * 0.043 * membrane)
        gfx.effect(
            "membrane",
            left - self.pad,
            0,
            width + self.pad * 2,
            h,
            width + self.pad * 2,
            h,
            x - left - width * 0.5,
            trackH * 0.5 + swell,
            width,
            trackH,
            clamp(membrane, 0, 1),
            0,
            bg.r / 255,
            bg.g / 255,
            bg.b / 255,
            bg.a / 255,
            0,
            0,
            0,
            0
        )
    else
        gfx.draw(trackH * 0.5, left, self.pad, width, trackH, bg, gfx.SHAPE_CIRCLE)
    end
    if opt.fill and opt.fill ~= 0 and x > left + r then
        local alpha = (opt.fill == true and 1 or clamp(opt.fill, 0, 1)) * clamp((x - left - r) / trackH, 0, 1)
        gfx.draw(
            trackH * 0.5,
            left,
            self.pad,
            min(width, x + r - self.pad - left),
            trackH,
            ColorAlpha(opt.color or blue, 255 * alpha),
            gfx.SHAPE_CIRCLE
        )
    end
    local opacity = (1 - 0.46 * progress) * (1 - ui.smooth(0, 1 / 3, shrink))
    if opacity > 0 then
        local origin = math.Round((w + trackH - self.textWidth) * 0.5)
        label(self.text, "body20", origin, r, Color(245, 246, 250, 112 * opacity), TEXT_ALIGN_LEFT)
        if
            opt.shimmer ~= false
            and self.textWidth > 0
            and shrink == 0
            and (not opt.fill or opt.fill == 0 or progress == 0)
        then
            self.shimmer = (self.shimmer + RealFrameTime() * ui.tempo * 0.5) % 1
            local shine = self.shimmer * (self.textWidth + 150) - 75
            if shine > -52 and shine < self.textWidth + 52 then
                gfx.effect(
                    "shimmer",
                    origin,
                    math.Round(r - self.textHeight * 0.5),
                    self.textWidth,
                    self.textHeight,
                    self.textWidth,
                    shine,
                    1 / 19,
                    1.27,
                    bg.r / 255,
                    bg.g / 255,
                    bg.b / 255,
                    0
                )
            end
        end
    end
    if (pending or done) and shrink > 0.5 then
        local width = pending and self.pendingWidth or self.successWidth
        local right = left - 14
        local fade = clamp((right - width) / 18, 0, 1) * clamp((shrink - 0.5) * 2, 0, 1)
        if done then fade = fade * ui.smooth(0, 0.12, RealTime() - self.greeted) end
        if fade > 0 then
            label(
                pending and self.pendingText or self.successText,
                17,
                math.Round(right),
                r,
                Color(255, 255, 255, 255 * fade),
                TEXT_ALIGN_RIGHT
            )
        end
    end
    local speed = min(1, abs(v) * travel / (22 * d))
    local popX = spring(self, "popX", 0, 17, 0.42, 0)
    local popY = spring(self, "popY", 0, 12, 0.34, 0)
    local diameter = d * (1 + 0.145 * press)
    local tw = diameter * (1 + 0.2 * speed) * (1 - squash) * (1 + 0.12 * popX)
    local th = diameter * (1 - 0.12 * speed) * (1 + 0.6 * squash) * (1 + 0.12 * popY)
    local age = self.greeted and (RealTime() - self.greeted) * ui.tempo
    local flash = age and (1 - math.exp(-age * 55)) * math.exp(-max(0, age - 0.08) * 5.5) or 0
    local c = opt.color or blue
    local base = opt.mirror and smoke or pearl
    local tint = Color(
        Lerp(dissolve, base.r, Lerp(flash, c.r, 0.78 * c.r + 56)),
        Lerp(dissolve, base.g, Lerp(flash, c.g, 0.35 * c.g + 166)),
        Lerp(dissolve, base.b, Lerp(flash, c.b, 255))
    )
    local tintAlpha = opt.mirror and 1 - t * 0.72 * (1 - dissolve) or 1 - t * 0.94
    local tx, ty = x - tw * 0.5, r - th * 0.5
    local radius = min(tw, th) * 0.5
    if t > 0 then gfx.ensureFb(true) end
    gfx.effect("lens", tx, ty, tw, th,
        tw, th, radius, (opt.refraction or d * 0.34) * t,
        tint.r / 255, tint.g / 255, tint.b / 255, tintAlpha,
        0.42 + 0.72 * t, flash * dissolve * 0.22
    )
    if opt.mirror and t > 0.001 then
        local reach = clamp(d * 0.55, 24, 96)
        local source = self.reflect
        local dx, dy, flat, sr = 0, 0, 0, 0
        local color = white
        if IsValid(source) and source.lightColor then
            local sx, sy = source:GetPos()
            local px, py = self:GetPos()
            dx, dy = px + x - sx - source.lightX, py + r - sy - source.lightY
            sr = source.lightH * 0.5
            flat = max(0, source.lightW * 0.5 - sr)
            reach = max(0, dy - th * 0.5)
            color = source.lightColor
        end
        gfx.effect("mirror", tx, ty, tw, th,
            tw, th, reach, radius,
            1 / (0.58 * radius), reach * 0.7, t * (1 - dissolve), 0,
            color.r / 255, color.g / 255, color.b / 255, flat,
            dx, dy, 0, sr
        )
    end
    local swap = spring(self, "swap", swapping and 1 or 0, 30, 1, 0)
    local lit = opt.mirror and 1 or Lerp(dissolve, ui.smooth(0.38, 0.75, t), 1)
    local mark = Color(Lerp(lit, 21, 255), Lerp(lit, 22, 255), Lerp(lit, 26, 255), 255 * (1 - ui.smooth(0, 0.57, swap)))
    if pending and shrink > 0.6 then
        ui.spinner(x, r, mark, th * 0.34)
    elseif swap < 0.57 then
        local size = th * (1 - 0.75 * swap)
        ui.icon(opt.arrow and "arrow_right" or "square", x, r, math.Round(size * 0.42), mark)
    end
    if swap > 0.001 then
        local k = spring(self, "check", swapping and 1 or 0, 20, 1, 0)
        local size = th * (0.25 + 0.75 * swap)
        local col = Color(255, 255, 255, 255 * ui.smooth(0.35, 1, swap))
        ui.icon("check", x, r, max(1, math.Round(size * (0.39 + 0.15 * k))), col)
    end
    if opt.onProgress then opt.onProgress(self, progress) end
end

vgui.Register("libNyxSlideToConfirm", PANEL, "libNyxPanel")

function ui.slideToConfirm(parent, opt)
    return vgui.Create("libNyxSlideToConfirm", parent):Configure(opt or {})
end

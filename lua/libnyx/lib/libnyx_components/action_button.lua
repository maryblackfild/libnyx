local ui, gfx = libNyx.ui.glass, libNyx.graphics
local base = vgui.GetControlTable("libNyxPanel")
local label, spring = ui.label, ui.spring
local white, blue, ink = ui.white, ui.blue, ui.ink
local pearl = Color(191, 197, 211)
local clamp, min, max = math.Clamp, math.min, math.max

local PANEL = {}

function PANEL:Configure(opt)
    self:ApplyOptions(opt, 286, 72)
    self.title = opt.text or "Deploy to production"
    self.fontSize = opt.size or 17
    self.pending = opt.pending or "Deploying"
    self.success = opt.success or "Deployed"
    surface.SetFont(libNyx.ui.font(self.fontSize))
    self.pendingWidth = surface.GetTextSize(self.pending)
    self.successWidth = surface.GetTextSize(self.success)
    self.phase, self.run = "idle", 0
    return self
end

function PANEL:Reset()
    self.phase, self.run, self.disabled = "idle", self.run + 1, self.options.disabled or false
    self.resetAt, self.motion.impact = nil, nil
    if IsValid(self.wave) then self.wave:Remove() end
    self.wave = nil
end

function PANEL:DoClick()
    local opt = self.options
    if self.disabled or self.phase ~= "idle" then return end
    self.phase, self.disabled, self.run = "pending", true, self.run + 1
    self.joined = false
    self.wave = nil
    if opt.sweep then
        local target = opt.sweep == true and self:GetParent() or opt.sweep
        if IsValid(target) then
            local x, y = self:LocalToScreen(self:GetWide() * 0.5, self:GetTall() * 0.5)
            x, y = target:ScreenToLocal(x, y)
            self.wave = ui.sweep(target, x, y, self.palette or opt.palette, false, 1, nil, opt.rippleSpeed)
            self.wave.source = self
        end
    end
    local run = self.run
    local function done(ok)
        if not IsValid(self) or self.run ~= run or self.phase ~= "pending" then return end
        if ok == false then
            self:Reset()
            return
        end
        self.phase = "success"
        self.motion.check, self.motion.impact = nil, { x = 0, v = 17 }
        if opt.resetAfter and opt.resetAfter > 0 then self.resetAt = RealTime() + opt.resetAfter end
        if IsValid(self.wave) then
            self.wave.source = nil
            self.wave.start = RealTime()
        end
        if opt.onSuccess then opt.onSuccess(self) end
    end
    if opt.onAction then
        opt.onAction(self, done)
    else
        done(true)
    end
end

function PANEL:Paint(w, h)
    local opt = self.options
    if self.resetAt and RealTime() >= self.resetAt then self:Reset() end
    local idle = self.phase == "idle"
    local merge = clamp(spring(self, "merge", idle and 0 or 1, idle and 5 or 13, idle and 0.72 or 0.7, 0), 0, 1)
    local hot = spring(self, "hot", idle and self:IsHovered() and 1 or 0, 17, 0.42, 0)
    if not idle and not self.joined and merge >= 0.21 then
        self.motion.impact = { x = 0, v = 17 }
        self.joined = true
    end
    local hit = spring(self, "impact", 0, 19, 0.42, 0)
    local bh = h - 24 + hot * 7 + hit * 12 + spring(self, "press", self.down and 3 or 0, 24, 0.64, 0)
    local status = self.phase == "success" and self.success or self.pending
    local textWidth = self.phase == "success" and self.successWidth or self.pendingWidth
    local final = min(w - 18, max(opt.finalWidth or 158, textWidth + bh + 24))
    local width = w - 18 + hot * 7 - merge * (w - 18 - spring(self, "caption", final, 20, 0.85)) - hit * 10
    local left, top = (w - width) * 0.5, (h - bh) * 0.5
    local radius = bh * 0.5
    local gap = 10 * (1 - clamp(hot, 0, 1))
    local body = width - (bh + gap) * (1 - merge)
    local drop = width - radius
    local bridge = 5 + hot * 22 + math.sin(merge * math.pi) * bh * 0.82
    local success = self.phase == "success"
    local filled = not opt.successColor or success
    local tint = filled and (opt.successColor or opt.color or blue) or pearl
    local amount = filled and 0.94 or 0.02 + 0.72 * clamp(hot, 0, 1)
    local glass = gfx.liquid(left, top, width, bh)
        :Rad(radius)
        :Shape(gfx.SHAPE_CIRCLE)
        :Tint(tint)
        :TintStrength(amount)
        :GlassBlur(0.12 + 0.35 * math.sin(merge * math.pi), 2)
        :Refraction(16 + 6 * hot)
        :Shimmer(1.05 + hit * 0.5)
        :Depth(0.5)
    if merge < 0.99 then glass:Droplet(body, drop, radius, radius, bridge) end
    glass:Draw()
    local x, y = left + drop, h * 0.5
    local textColor = success and opt.successColor and ink or white
    local t = clamp((merge - 0.13) * 2.4, 0, 1)
    local tx = left + (body - merge * (bh - 8)) * 0.5
    if t < 0.65 then
        label(self.title, self.fontSize, math.Round(tx), math.Round(y - 18 * t), Color(255, 255, 255, 255 * (1 - t / 0.65)))
    end
    if t > 0.35 then
        label(
            status,
            self.fontSize,
            math.Round(tx),
            math.Round(y + 18 * (1 - t)),
            ColorAlpha(textColor, 255 * ((t - 0.35) / 0.65))
        )
    end
    if success then
        ui.check(x, y, spring(self, "check", 1, 16, 1, 0), textColor)
    elseif idle or merge < 0.38 then
        ui.icon(opt.icon or "arrow_right", x, y, 21)
    else
        ui.spinner(x, y)
    end
end

function PANEL:OnRemove()
    if IsValid(self.wave) then self.wave:Remove() end
    base.OnRemove(self)
end

vgui.Register("libNyxActionButton", PANEL, "libNyxPanel")

function ui.actionButton(parent, opt)
    return vgui.Create("libNyxActionButton", parent):Configure(opt or {})
end

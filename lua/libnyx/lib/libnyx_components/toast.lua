local ui, gfx = libNyx.ui.glass, libNyx.graphics
local label, spring = ui.label, ui.spring
local white, dim = ui.white, ui.dim

local base = Color(8, 9, 11)

local PANEL = {}

function PANEL:Configure(opt)
    local parent = self:GetParent()
    local stack = parent.glassToasts or {}
    parent.glassToasts = stack
    if #stack >= 4 then
        local first = table.remove(stack, 1)
        if IsValid(first) then first:Remove() end
    end
    local compact = not opt.description and not opt.action
    local width, height = 352, 78
    if compact then
        surface.SetFont(ui.fonts[17])
        width, height = surface.GetTextSize(opt.title) + 44, 50
    end
    self.options, self.stack = opt, stack
    self.compact, self.width = compact, width
    self:SetSize(math.min(width, parent:GetWide() - 24), height)
    stack[#stack + 1] = self
    self:SetZPos(10000 + #stack)
    self.expires = RealTime() + (opt.duration or 4)
    self.dx = 0
    if opt.ripple ~= false then
        ui.sweep(parent, parent:GetWide() * 0.5, parent:GetTall() - 64, 1, false, 0.58, nil, opt.rippleSpeed)
    end
    return self
end

function PANEL:Close()
    local parent = self:GetParent()
    if self.closing then return end
    self.closing = true
    if self.options.ripple ~= false then
        ui.sweep(
            parent,
            parent:GetWide() * 0.5 + self.dx,
            parent:GetTall() - 65,
            1,
            false,
            0.58,
            nil,
            self.options.rippleSpeed
        )
    end
end

function PANEL:Begin() self.start = gui.MouseX() - self.dx end

function PANEL:Drag() self.dx = gui.MouseX() - self.start end

function PANEL:Finish(x)
    self:Drag()
    if math.abs(self.dx) > 62 then
        self:Close()
        return
    end
    if x > self:GetWide() - 76 and self.options.action then
        self:Close()
        if self.options.onAction then self.options.onAction(self) end
    end
    self.dx = 0
end

function PANEL:Think()
    local parent = self:GetParent()
    if RealTime() > self.expires and not self.down and not self:IsHovered() then self:Close() end
    local t = spring(self, "open", self.closing and 0 or 1, 18, self.closing and 1 or 0.72, 0)
    if self.closing and t < 0.01 then
        self:Remove()
        return
    end
    local slot, expand = 0, false
    for i, toast in ipairs(self.stack) do
        if toast == self then slot = #self.stack - i end
        if IsValid(toast) and (toast:IsHovered() or toast.down) then expand = true end
    end
    local y = spring(self, "slot", slot * (expand and 86 or 12), 18, 0.88)
    local inset = spring(self, "width", (self.compact or expand) and 0 or slot * 20, 18, 0.9)
    self:SetWide(math.Round(math.min(self.width, parent:GetWide() - 24) - inset))
    local dx = self.down and self.dx or spring(self, "x", self.closing and self.dx * 3 or 0, 23, 0.83, self.dx)
    if self.down then
        self.motion.x = nil
    elseif not self.closing then
        self.dx = dx
    end
    self:SetAlpha(255 * math.Clamp(t, 0, 1))
    self:SetPos(
        (parent:GetWide() - self:GetWide()) * 0.5 + dx,
        parent:GetTall() - y - (self:GetTall() + (self.options.bottom or 34)) * t
    )
end

function PANEL:Paint(w, h)
    gfx.ensureFb(true)
    gfx.liquid(0, 0, w, h)
        :Rad(26)
        :Tint(base)
        :TintStrength(0.74)
        :GlassBlur(1, 6)
        :Refraction(22)
        :Depth(0.68)
        :Shimmer(0.86)
        :Draw()
    if self.compact then
        label(self.options.title, 17, w * 0.5, h * 0.5, white)
        return
    end
    label(self.options.title, 17, 20, 27, white, 0)
    label(self.options.description or "", 14, 20, 51, dim, 0)
    if self.options.action then label(self.options.action, 15, w - 22, h * 0.5, Color(107, 177, 255), TEXT_ALIGN_RIGHT) end
end

function PANEL:OnRemove()
    if self.down then self:MouseCapture(false) end
    for i, toast in ipairs(self.stack) do
        if toast == self then
            table.remove(self.stack, i)
            break
        end
    end
end

vgui.Register("libNyxToast", PANEL, "libNyxPanel")

function ui.toast(parent, opt)
    if not IsValid(parent) or not opt or not opt.title then return end
    return vgui.Create("libNyxToast", parent):Configure(opt)
end

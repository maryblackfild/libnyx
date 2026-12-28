local ui, gfx = libNyx.ui.glass, libNyx.graphics
local fonts, label, spring = ui.fonts, ui.label, ui.spring
local white, dim, blue = ui.white, ui.dim, ui.blue
local clamp, max = math.Clamp, math.max

local PANEL = {}

function PANEL:Configure(opt)
    local p = self
    self:ApplyOptions(opt, 288, 62)
    p:SetCursor("beam")
    local e = vgui.Create("DTextEntry", p)
    p.entry = e
    e:SetDrawLanguageID(false)
    e:SetFont(fonts[16])
    e:SetDrawBackground(false)
    e:SetTextColor(white)
    e:SetCursorColor(white)
    e:SetHighlightColor(blue)
    e:SetText(opt.value or "")
    p.value = e:GetValue()
    function e:OnChange() p:SetValue(self:GetValue()) end
    function e:OnEnter()
        if opt.onEnter then opt.onEnter(p, self:GetValue()) end
        if IsValid(self) then self:KillFocus() end
    end
    function e:Paint(w, h)
        if self:GetValue() == "" then label(opt.placeholder or "", 16, 3, h * 0.5, dim, 0) end
        self:DrawTextEntryText(white, blue, white)
    end
    return self
end

function PANEL:SetValue(value, silent)
    if self.value == value then return end
    self.value = value
    if self.entry:GetValue() ~= value then self.entry:SetText(value) end
    if not silent and self.OnChange then self:OnChange(value) end
end

function PANEL:DoClick()
    local x = self:CursorPos()
    if not self.options.noClear and self.value ~= "" and x > self:GetWide() - self:GetTall() then self:SetValue("") end
    self.entry:RequestFocus()
end

function PANEL:Paint(w, h)
    local opt = self.options
    local focused = self.entry:HasFocus()
    local open = focused or self:IsHovered() or self.entry:IsHovered() or self.entry:GetValue() ~= "" or self.suggesting
    local t = self.expansion or clamp(spring(self, "expand", open and 1 or 0, 17, 0.72, 0), 0, 1)
    local clear = clamp(spring(self, "clear", not opt.noClear and self.value ~= "" and 1 or 0, 19, 0.65, 0), 0, 1)
    local focus = spring(self, "focus", focused and 1 or 0, 19, 0.66, 0)
    if focused and not self.focused then self.motion.pulse = { x = 0, v = 24 } end
    self.focused = focused
    local pulse = spring(self, "pulse", 0, 19, 0.46, 0)
    local lift = opt.search and 0 or 1.6 * focus + 2.4 * pulse + 0.8 * t
    local bh = h - 14 + lift * 2
    local pad = 4 - lift * 0.62 + (opt.search and not opt.docked and (1 - t) * (w - bh - 8) * 0.5 or 0)
    local left = pad + ((opt.search or opt.leading) and 42 or 18)
    local ew = max(1, math.floor(w - left - pad - 14 - clear * (bh + 5)))
    if self.lastW ~= ew or self.lastH ~= h then
        self.entry:SetPos(math.Round(left), 8)
        self.entry:SetSize(ew, h - 16)
        self.lastW, self.lastH = ew, h
    end
    if opt.search then self.entry:SetAlpha(255 * clamp(t * 2 - 0.75, 0, 1)) end
    local bw = w - pad * 2
    if opt.docked and t < 0.01 then
        gfx.drawCircle(w * 0.5, h * 0.5, bh, self:IsHovered() and Color(18, 19, 21) or Color(12, 13, 15))
        gfx.drawCircleOutlined(w * 0.5, h * 0.5, bh, Color(30, 31, 32), 1)
        ui.icon("search", w * 0.5, h * 0.5, 19, white)
        return
    end
    local g = gfx.liquid(pad, 7 - lift, bw, bh)
        :Rad(bh * 0.5)
        :Shape(gfx.SHAPE_CIRCLE)
        :Tint(opt.color or white)
        :TintStrength((opt.tint or 0.06) + t * 0.022 + focus * 0.024 + pulse * 0.052)
        :Depth(0.52 + 0.24 * focus)
        :Refraction(12 + 7 * focus + 5 * pulse)
        :Shimmer(0.57 + t * 0.18 + 0.34 * focus + 0.56 * pulse)
        :GlassBlur(0.15, 1.3)
        :Dispersion(0.18 + 0.12 * focus)
    if not opt.search and (focused or self:IsHovered() or self.entry:IsHovered()) then
        local mx, my = self:CursorPos()
        g:CursorUV(clamp((mx - pad) / bw, 0, 1), clamp(my / h, 0, 1), bh * 1.6, 0.0025 + 0.002 * focus, 1.7)
    end
    if clear > 0.001 then
        g:Droplet(
            bw - clear * (bh + 9),
            bw - bh * 0.5,
            bh * 0.5,
            bh * 0.5,
            5 + bh * 0.48 * math.sin(math.pi * clear)
        )
    end
    g:Draw()
    if opt.search or opt.leading then
        ui.icon(
            opt.leading or "search",
            pad + bh * 0.5,
            h * 0.5,
            math.Round(19 + pulse * 2),
            focused and white or dim
        )
    end
    if clear > 0.01 then
        ui.icon("x", w - pad - bh * 0.5, h * 0.5, math.Round(10 + 9 * clear), Color(255, 255, 255, 255 * clear))
    end
end

vgui.Register("libNyxInput", PANEL, "libNyxPanel")

function ui.input(parent, opt)
    return vgui.Create("libNyxInput", parent):Configure(opt or {})
end

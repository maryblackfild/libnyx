local ui, gfx = libNyx.ui.glass, libNyx.graphics
local fonts, label, spring, line, smooth, panel = ui.fonts, ui.label, ui.spring, ui.line, ui.smooth, ui.panel
local white, dim, blue = ui.white, ui.dim, ui.blue
local clamp, abs, floor, min, max = math.Clamp, math.abs, math.floor, math.min, math.max

local PANEL = {}

function PANEL:Configure(opt)
    self:ApplyOptions(opt, opt.single and 76 or 226, 76)
    self.count = opt.single and 1 or 3
    local colors = opt.colors or {}
    self.index = clamp(floor(opt.index or 1), 1, self.count)
    self.colors = { colors[1] or Color(247, 83, 100), colors[2] or Color(71, 154, 255), colors[3] or Color(173, 112, 255) }
    self.swatches = {}
    for i, c in ipairs(opt.swatches or {}) do
        if i > 8 then break end
        if IsColor(c) then self.swatches[#self.swatches + 1] = ColorAlpha(c, c.a) end
    end
    self:SetValue(opt.value or self.colors[self.index], true)
    return self
end

function PANEL:SetValue(c, silent, drag)
    if not IsColor(c) then return end
    local v = Color(
        clamp(math.Round(c.r), 0, 255),
        clamp(math.Round(c.g), 0, 255),
        clamp(math.Round(c.b), 0, 255),
        clamp(math.Round(c.a or 255), 0, 255)
    )
    if not drag then
        local hue, sat, brightness = ColorToHSV(v)
        self.hue = sat > 0 and hue or self.hue or 0
        self.sat, self.brightness = sat, brightness
    end
    local prev = self.value
    self.value, self.colors[self.index] = v, v
    if IsValid(self.hex) and IsValid(self.alpha) then
        self.hex:SetText(string.format("%02X%02X%02X", v.r, v.g, v.b))
        self.alpha:SetText(tostring(v.a))
        self.hex:OnChange()
        self.alpha:OnChange()
    end
    if silent or not self.OnChange then return end
    if not prev or prev.r ~= v.r or prev.g ~= v.g or prev.b ~= v.b or prev.a ~= v.a then self:OnChange(v) end
end

function PANEL:Paint(w, h)
    local mx, my = self:CursorPos()
    local menu = IsValid(self.popup) and not self.popup.released and self.popup
    local phase = menu and menu.phase or 0
    local clear = smooth(0, 0.46, phase) * (1 - smooth(0.46, 0.97, phase))
    local size = min(self.options.size or 50, h - 10, w / self.count - 6)
    for i = 1, self.count do
        local c = self.colors[i]
        local x = (i - 0.5) * w / self.count
        local hot = self:IsHovered() and (mx - x) ^ 2 + (my - h * 0.5) ^ 2 <= (size * 0.55) ^ 2
        local chosen = menu and self.index == i
        local t = spring(self, i, (hot or chosen) and 1 or 0, 21, 0.64, 0)
        local behind = menu and (i - self.index) * menu.direction > 0
        local shift = spring(self, "shift" .. i, behind and clear or 0, 20, 1, 0)
        local d = size + 6 * t - shift * size * 0.18
        local y = h * 0.5
        x = x + (i - self.index) * shift * 5
        local press = self.down and hot and 1 or 0
        local stretch = spring(self, "press" .. i, press, 27, 0.72, 0) * 5
        local bw, bh = d + 2 * stretch, d - stretch
        if chosen then
            menu.bead = d * 0.5
            x = x + menu.direction * (menu.sag or 0)
            bw, bh = d + 2 * (menu.swell or 0), d + 2 * (menu.squeeze or 0)
        end
        ui.layer(
            x - bw * 0.5,
            y - bh * 0.5,
            bw,
            bh,
            {
                color = c,
                tint = (0.91 - 0.06 * t) * c.a / 255 + 0.05,
                shine = 0.76 + 0.54 * t,
                refraction = 14 + 6 * t,
                depth = 0.78,
            }
        )
    end
end

function PANEL:DoClick()
    local x, y = self:CursorPos()
    local w, h = self:GetSize()
    local i = clamp(floor(x / w * self.count) + 1, 1, self.count)
    if
        (x - (i - 0.5) * w / self.count) ^ 2 + (y - h * 0.5) ^ 2
        > (min(self.options.size or 50, h - 10, w / self.count - 6) * 0.5 + 5) ^ 2
    then
        return
    end
    self:Open(i)
end

function PANEL:Key(key)
    if key == KEY_LEFT or key == KEY_RIGHT then
        self.index = (self.index - 1 + (key == KEY_LEFT and -1 or 1)) % self.count + 1
        self:SetValue(self.colors[self.index], true)
    elseif key == KEY_SPACE or key == KEY_ENTER then
        self:Open(self.index)
    else
        return
    end
    return true
end

function PANEL:Open(index)
    local opt = self.options
    if self.disabled then return end
    if IsValid(self.popup) then
        if not self.popup.released then return end
        self.popup:Remove()
    end
    self.index = clamp(floor(index or self.index), 1, self.count)
    local initial = self.colors[self.index]
    local saved = {}
    for i, c in ipairs(self.swatches) do
        saved[i] = c
    end
    local p = self
    local menu = panel(nil, {}, ScrW(), ScrH())
    self.popup = menu
    menu:SetCursor("arrow")
    menu:MakePopup()
    menu:RequestFocus()
    local mw, mh = min(376, ScrW() - 24), min(438, ScrH() - 24)
    local fw, fh = mw - 84, mh - 246
    local spacing = (mw - 74) / 9
    local ax, ay = self:LocalToScreen(self:GetWide() * (self.index - 0.5) / self.count, self:GetTall() * 0.5)
    local groupX = self:LocalToScreen(0, 0)
    local left = groupX + self:GetWide() + 14
    if (left + mw > ScrW() - 12 or self.index == 1 and self.count > 1) and groupX - mw - 14 >= 12 then
        left = groupX - mw - 14
    end
    if left + mw > ScrW() - 12 then left = ax < ScrW() * 0.5 and ScrW() - mw - 12 or 12 end
    left = math.Round(clamp(left, 12, ScrW() - mw - 12))
    local top = math.Round(clamp(ay - mh * 0.5, 12, ScrH() - mh - 12))
    local direction = left + mw * 0.5 > ax and 1 or -1
    menu.direction = direction
    local body = panel(menu, { x = left, y = top, w = mw, h = mh })
    menu.body = body
    body:SetVisible(false)
    body:SetCursor("arrow")
    local hex = vgui.Create("DTextEntry", body)
    local alpha = vgui.Create("DTextEntry", body)
    self.hex, self.alpha = hex, alpha
    local hexW, alphaW = clamp(mw - 240, 72, 96), 56
    local hexLeft, alphaLeft = 62, math.min(62 + hexW + 64, mw - 128)
    for _, field in ipairs({ hex, alpha }) do
        field:SetDrawLanguageID(false)
        field:SetFont(fonts[16])
        field:SetDrawBackground(false)
        field:SetTextColor(white)
        field:SetCursorColor(white)
        field:SetHighlightColor(blue)
        field.width = field == hex and hexW or alphaW
        field.left = field == hex and hexLeft or alphaLeft
        function field:OnChange()
            surface.SetFont(fonts[16])
            local width = clamp(surface.GetTextSize(self:GetValue()) + 10, 18, self.width)
            self:SetSize(width, 36)
            self:SetPos(math.Round(self.left + (self.width - width) * 0.5), mh - 164)
        end
        function field:Paint(w, h)
            if self:HasFocus() then
                self:DrawTextEntryText(white, blue, white)
            else
                label(self:GetValue(), 16, w * 0.5, h * 0.5, white)
            end
        end
        function field:OnEnter() self:KillFocus() end
        function field:OnLoseFocus()
            if not IsValid(p) or not IsValid(menu) or menu.closing then return end
            local c = p.value
            local str = string.Trim(self:GetValue())
            if self == hex then
                local rgb = str:match("^#?(%x%x%x%x%x%x)$")
                if rgb then
                    c = Color(
                        tonumber(rgb:sub(1, 2), 16),
                        tonumber(rgb:sub(3, 4), 16),
                        tonumber(rgb:sub(5, 6), 16),
                        c.a
                    )
                end
            elseif str:match("^%d%d?%d?$") then
                c = Color(c.r, c.g, c.b, clamp(tonumber(str), 0, 255))
            end
            p:SetValue(c)
        end
    end
    self:SetValue(initial, true)
    function menu:Reset()
        body.selected, body.removing = nil, nil
        body.motion = {}
        p.swatches = {}
        for i, c in ipairs(saved) do
            p.swatches[i] = c
        end
        p:SetValue(initial)
    end
    function menu:Close(save)
        if self.closing then return end
        self.closing, self.confirmed = true, save == true
        body:SetMouseInputEnabled(false)
        body:SetKeyboardInputEnabled(false)
        if not save then self:Reset() end
    end
    function menu:OnMousePressed() self:Close(false) end
    function menu:OnKeyCodePressed(key)
        if key == KEY_ESCAPE then self:Close(false) end
    end
    function menu:Think()
        if not IsValid(p) or not p:IsVisible() then
            self:Remove()
            return
        end
        if self.released then
            if not IsValid(self.wave) then self:Remove() end
            return
        end
        local size = min(opt.size or 50, p:GetTall() - 10, p:GetWide() / p.count - 6) + 6
        local gap = (left + mw * 0.5 - ax) * direction - (mw + size) * 0.5
        local done = ui.stretchFrame(self, size, size, mh, mw, gap, 0)
        local reveal = smooth(0.62, 0.96, self.phase or 0)
        body:SetVisible(not done and reveal > 0)
        body:SetMouseInputEnabled(not self.closing and reveal > 0.88)
        if not done and reveal > 0 then
            local x = ax + direction * self.center - mw * 0.5 + direction * (1 - reveal) * 8
            local y = Lerp(self.progress, ay, top + mh * 0.5) - mh * 0.5
            body:SetPos(math.Round(x), math.Round(y))
            body:SetAlpha(math.Round(255 * reveal))
        end
        if not done then return end
        self.released = true
        self:SetMouseInputEnabled(false)
        self:SetKeyboardInputEnabled(false)
        p:RequestFocus()
        if not self.confirmed then
            self:Remove()
            return
        end
        if opt.ripple ~= false then ui.sweep(self, ax, ay, p.value, false, 0.9, nil, opt.rippleSpeed) end
        if opt.onSave then opt.onSave(p, p.value, p.index) end
    end
    function menu:Paint()
        local f = self.progress
        if self.released or not f then return end
        local r = self.bead or min(opt.size or 50, p:GetTall() - 10, p:GetWide() / p.count - 6) * 0.5
        local cx = ax + direction * self.sag
        local x = ax + direction * self.center
        local y = Lerp(f, ay, top + mh * 0.5)
        local bw, bh = self.length, self.span
        local l, u = min(cx - r, x - bw * 0.5) - 8, min(ay - r, y - bh * 0.5) - 8
        local w, h = max(cx + r, x + bw * 0.5) + 8 - l, max(ay + r, y + bh * 0.5) + 8 - u
        local c = p.value
        gfx.effect(
            "popup",
            l,
            u,
            w,
            h,
            w,
            h,
            self.radius,
            self.bridge,
            cx - l,
            ay - u,
            r + self.swell,
            r + self.squeeze,
            x - l,
            y - u,
            bw * 0.5,
            bh * 0.5,
            2,
            direction * self.neck,
            c.r * 65536 + c.g * 256 + c.b,
            f * (2 - f)
        )
    end
    function body:Key(key)
        if key == KEY_ESCAPE then
            menu:Close(false)
            return true
        end
        if key == KEY_DELETE then
            self:RemoveSwatch()
            return true
        end
    end
    function body:AddSwatch()
        local v = p.value
        for i, c in ipairs(p.swatches) do
            if c.r == v.r and c.g == v.g and c.b == v.b and c.a == v.a then
                self.selected = c
                self.motion.bounce = { x = 0, v = 14 }
                return
            end
        end
        if #p.swatches == 8 then
            self.motion[p.swatches[8]] = nil
            p.swatches[8] = nil
        end
        local c = ColorAlpha(v, v.a)
        table.insert(p.swatches, 1, c)
        self.selected = c
        self.motion[c] = { x = 0, v = 0 }
        self.motion.bounce = { x = 0, v = 14 }
    end
    function body:RemoveSwatch()
        if not self.selected then return end
        for i, c in ipairs(p.swatches) do
            if c == self.selected then
                self.removing, self.removed = c, i
                self.motion.shrink = { x = 1, v = 0 }
                self.motion[c] = nil
                table.remove(p.swatches, i)
                self.selected = nil
                return
            end
        end
    end
    function body:Drag(x, y)
        if self.channel == "sv" then
            p.sat, p.brightness = clamp((x - 20) / fw, 0, 1), 1 - clamp((y - 20) / fh, 0, 1)
        elseif self.channel == "hue" then
            p.hue = 360 * clamp((y - 31) / (fh - 22), 0, 1)
        elseif self.channel == "alpha" then
            p:SetValue(ColorAlpha(p.value, math.Round(255 * clamp((x - 31) / (fw - 22), 0, 1))), false, true)
            return
        else
            return
        end
        local c = HSVToColor(p.hue % 360, p.sat, p.brightness)
        c.a = p.value.a
        p:SetValue(c, false, true)
    end
    function body:Begin(x, y)
        if menu.closing then return false end
        if y >= 12 and y <= fh + 27 and x >= 12 and x <= mw - 12 then
            self.channel = x > mw - 55 and "hue" or "sv"
            self:Drag(x, y)
            return
        end
        if abs(y - mh + 200) <= 14 and x >= 11 and x <= fw + 29 then
            self.channel = "alpha"
            self:Drag(x, y)
            return
        end
        if y >= mh - 164 and y <= mh - 128 then
            local field
            if x >= hexLeft and x <= hexLeft + hexW then field = hex end
            if x >= alphaLeft and x <= alphaLeft + alphaW then field = alpha end
            if field then
                field:RequestFocus()
                field:SelectAllText()
            elseif (x - mw + 37) ^ 2 + (y - mh + 146) ^ 2 <= 256 then
                local c = p.value
                SetClipboardText(string.format("#%02X%02X%02X", c.r, c.g, c.b))
                self.copied = RealTime()
            end
            return false
        end
        if abs(y - mh + 99) > 16 then return false end
        local index = math.Round((x - 37) / spacing)
        if (x - 37 - index * spacing) ^ 2 + (y - mh + 99) ^ 2 > 256 then return false end
        if index == 0 then
            self:AddSwatch()
        elseif index == 9 then
            self:RemoveSwatch()
        elseif p.swatches[index] then
            self.selected = p.swatches[index]
            p:SetValue(self.selected)
        end
        return false
    end
    function body:Finish(x, y)
        self:Drag(x, y)
        self.channel = nil
    end
    function body:PaintOver()
        if self.masked then
            libNyx.ui.draw.endMask()
            self.masked = nil
        end
    end
    function body:Paint(w, h)
        if menu.phase < 0.92 then
            local bx, by = self:GetPos()
            local cx = ax + direction * menu.center - bx
            local cy = Lerp(menu.progress, ay, top + mh * 0.5) - by
            libNyx.ui.draw.beginMask(
                cx - menu.length * 0.5,
                cy - menu.span * 0.5,
                menu.length,
                menu.span,
                { radius = menu.radius }
            )
            self.masked = true
        end
        local v = p.value
        local hue = HSVToColor(p.hue % 360, 1, 1)
        gfx.effect("picker", 20, 20, fw, fh, fw, fh, 17, 0, hue.r / 255, hue.g / 255, hue.b / 255, 1)
        gfx.effect("picker", w - 44, 20, 14, fh, 14, fh, 7, 1, 0, 0, 0, 1)
        gfx.effect("picker", 20, h - 207, fw, 14, fw, 14, 7, 2, v.r / 255, v.g / 255, v.b / 255, 1)
        gfx.drawCircle(w - 37, h - 200, 22, v)
        local sv = clamp(spring(self, "sv", self.channel == "sv" and 1 or 0, 16, 0.6, 0), 0, 1)
        local ht = clamp(spring(self, "hue", self.channel == "hue" and 1 or 0, 16, 0.6, 0), 0, 1)
        local at = clamp(spring(self, "alpha", self.channel == "alpha" and 1 or 0, 16, 0.6, 0), 0, 1)
        local margin = 14 - 7 * sv
        local x = 20 + clamp(fw * p.sat, margin, fw - margin)
        local y = 20 + clamp(fh * (1 - p.brightness), margin, fh - margin)
        local hy = 31 + (fh - 22) * p.hue / 360
        local ax = 31 + (fw - 22) * v.a / 255
        gfx.ensureFb(true)
        ui.lens(x - 12 - sv * 6, y - 12 - sv * 6, 24 + 12 * sv, 24 + 12 * sv, 0.38 + sv * 0.62, v)
        ui.lens(w - 48 - ht * 4, hy - 11 - ht * 7, 22 + 8 * ht, 22 + 14 * ht, 0.27 + ht * 0.73, hue)
        ui.lens(ax - 11 - at * 7, h - 211 - at * 4, 22 + 14 * at, 22 + 8 * at, 0.27 + at * 0.73, v)
        gfx.draw(12, hexLeft, h - 164, hexW, 36, Color(33, 34, 39))
        gfx.draw(12, alphaLeft, h - 164, alphaW, 36, Color(33, 34, 39))
        label("HEX", 13, hexLeft - 10, h - 146, dim, TEXT_ALIGN_RIGHT)
        label("Alpha", 13, alphaLeft - 10, h - 146, dim, TEXT_ALIGN_RIGHT)
        local mx, my = self:CursorPos()
        local cy = h - 99
        local copy = (mx - w + 37) ^ 2 + (my - h + 146) ^ 2 <= 256
        local add = (mx - 37) ^ 2 + (my - cy) ^ 2 <= 256
        local remove = self.selected and (mx - w + 37) ^ 2 + (my - cy) ^ 2 <= 256
        local fill, hover = Color(43, 44, 50), Color(62, 64, 71)
        gfx.drawCircle(w - 37, h - 146, 32, copy and hover or fill)
        ui.icon(self.copied and RealTime() - self.copied < 1.2 and "check" or "copy", w - 37, h - 146, 16, white)
        local pop = spring(self, "bounce", 0, 20, 0.58, 0)
        local size = min(26, spacing - 5)
        local first = p.swatches[1]
        local start = first and self.motion[first]
        if start and start.x < 0.97 then
            local gap = clamp(start.x, 0, 1) * spacing
            gfx.liquid(22, cy - 15, 30 + gap, 30)
                :Rad(15)
                :Tint(first)
                :TintStrength(0.65)
                :Shimmer(0.9)
                :Droplet(30, 15 + gap, 15, 13, 16 * (1 - start.x))
                :Draw()
        end
        gfx.drawCircle(37, cy, 32 - pop * 6, add and hover or fill)
        line(31, cy, 43, cy, 1.8)
        line(37, cy - 6, 37, cy + 6, 1.8)
        for i, c in ipairs(p.swatches) do
            local pos, speed = spring(self, c, i, 17, 0.82)
            local px = 37 + spacing * pos
            local scale = min(1, pos)
            local d = (size + (self.selected == c and 3 + pop * 7 or 0)) * scale
            local stretch = min(6, abs(speed) * 0.5)
            if d > 1 then
                ui.layer(
                    px - d * 0.5 - stretch,
                    cy - d * 0.5,
                    d + stretch * 2,
                    d,
                    { color = c, tint = 0.86 * c.a / 255 + 0.06, shine = 0.68, refraction = 7 }
                )
                if self.selected == c and scale > 0.8 then
                    local ink = c.r * 0.299 + c.g * 0.587 + c.b * 0.114 > 162 and Color(28, 29, 33) or white
                    ui.icon("check", px, cy, 15, ink)
                end
            end
        end
        if self.removing then
            local fade = spring(self, "shrink", 0, 24, 1)
            if fade < 0.02 then
                self.removing = nil
            else
                gfx.drawCircle(37 + spacing * self.removed, cy + 12 * (1 - fade), size * fade, self.removing)
            end
        end
        gfx.drawCircle(w - 37, cy, 32, remove and hover or fill)
        ui.icon("trash_2", w - 37, cy, 16, self.selected and white or dim)
    end
    local buttonW = (mw - 52) * 0.5 + 22
    menu.reset = ui.button(
        body,
        { x = 9, y = mh - 73, w = buttonW, h = 62, text = "Reset", onClick = function() menu:Reset() end }
    )
    menu.save = ui.button(
        body,
        {
            x = mw - buttonW - 9,
            y = mh - 73,
            w = buttonW,
            h = 62,
            text = "Save",
            color = blue,
            onClick = function() menu:Close(true) end,
        }
    )
    for _, field in ipairs({ hex, alpha }) do
        local old = field.OnKeyCodePressed
        function field:OnKeyCodePressed(key)
            if key == KEY_ESCAPE then
                menu:Close(false)
                return
            end
            if old then return old(self, key) end
        end
    end
    return menu
end

vgui.Register("libNyxColorPicker", PANEL, "libNyxPanel")

function ui.colorPicker(parent, opt)
    return vgui.Create("libNyxColorPicker", parent):Configure(opt or {})
end

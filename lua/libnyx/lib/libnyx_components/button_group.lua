local ui, gfx = libNyx.ui.glass, libNyx.graphics
local label, spring, line = ui.label, ui.spring, ui.line
local white, ink = ui.white, ui.ink
local clamp, min = math.Clamp, math.min

local PANEL = {}

function PANEL:Configure(opt)
    opt.items = opt.items or {}
    self:ApplyOptions(opt, 300, 64)
    self.count = #opt.items
    self.value = opt.value or 1
    self.starts, self.ends = {}, {}
    return self
end

function PANEL:DoClick(index)
    local opt = self.options
    if not index then
        local x = self:CursorPos()
        for i = 1, self.count do
            if x <= (self.ends[i] or 0) then
                index = i
                break
            end
        end
    end
    local item = opt.items[index]
    if not item then return end
    self:SetValue(index)
    if item.menu then
        if IsValid(self.popup) then
            self.popup:Close()
            return
        end
        ui.popup(self, {
            opening = "stretch",
            groupIndex = index,
            items = item.menu,
            duration = opt.duration or 0.56,
            onSelect = opt.onMenuSelect,
        })
    elseif opt.onSelect then
        opt.onSelect(self, index)
    end
end

function PANEL:Key(key)
    if self.count == 0 then return end
    if key == KEY_ENTER or key == KEY_SPACE then
        self:DoClick(self.value)
        return true
    end
    local dir = key == KEY_LEFT and -1 or key == KEY_RIGHT and 1
    if not dir then return end
    self:SetValue((self.value - 1 + dir) % self.count + 1)
    return true
end

function PANEL:Paint(w, h)
    if self.count == 0 then return end
    local opt = self.options
    local mx = self:CursorPos()
    local menu = IsValid(self.popup) and self.popup
    local gap = opt.grouped and (opt.gap or 8) or 0
    local from, total, gaps = 0, 0, 0
    for i, item in ipairs(opt.items) do
        local edge = self.ends[i] or w * i / self.count
        local hot = self:IsHovered() and mx >= from and mx < edge
        total = total + spring(self, i, hot and item.icon and item.text ~= "" and 1 or 0, 20, 0.76, 0)
        from = edge
        if i > 1 and not item.join then gaps = gaps + gap end
    end
    local extra = min(74, w * 0.225)
    local unit = (w - 10 - gaps - extra * total) / self.count
    local x, start, fill, tone = 5, 5, nil, nil
    gfx.ensureFb(true)
    for i, item in ipairs(opt.items) do
        if i > 1 and not item.join then x = x + gap end
        self.starts[i] = x
        local length = unit + extra * self.motion[i].x
        if i == 1 or opt.grouped and not item.join then
            fill = item.color or item.solid and white or opt.color
            tone = item.tint or opt.tint
        end
        local last = i == self.count or (opt.grouped and not opt.items[i + 1].join)
        if last then
            local hot = self:IsHovered() and mx >= start and mx < x + length
            local grow = spring(self, "pill" .. i, hot and (self.down and 3 or 1.5) or 0, 20, 0.56, 0)
            local tint = fill and (tone or 0.91) * (fill.a or 255) / 255 or 0.105
            local shift, squeeze, swell = 0, 0, 0
            if menu and menu.groupIndex == i then
                menu.growY = 2 * grow
                shift, squeeze, swell = menu.dir * (menu.sag or 0), menu.squeeze or 0, menu.swell or 0
            end
            ui.layer(
                start - squeeze,
                8 - grow + shift - swell,
                x + length - start + 2 * squeeze,
                h - 16 + 2 * (grow + swell),
                {
                    color = fill,
                    tint = tint + grow * 0.018,
                    shine = 0.93 + grow * 0.14,
                    refraction = 16 + grow,
                    depth = 0.78,
                    frost = 0.12,
                    blur = 1.2,
                }
            )
            start = x + length + gap
        end
        x = x + length
        self.ends[i] = x
    end
    local foreground = white
    for i, item in ipairs(opt.items) do
        if i == 1 or opt.grouped and not item.join then
            fill = item.color or item.solid and white or opt.color
            foreground = item.textColor
                or opt.textColor
                or (fill and fill.r * 0.299 + fill.g * 0.587 + fill.b * 0.114 > 150 and ink or white)
        end
        local t = clamp(self.motion[i].x, 0, 1)
        local length = unit + extra * self.motion[i].x
        local y = h * 0.5
        if menu and menu.groupIndex == i then y = y + menu.dir * (menu.sag or 0) end
        local left = self.starts[i]
        local mid = left + length * 0.5
        if i > 1 and (item.join or gap == 0) then gfx.draw(0, left, y - 8, 1, 16, ColorAlpha(foreground, 38)) end
        if item.icon then
            local ix = mid - t * 26
            if isfunction(item.icon) then
                item.icon(ix, y)
            elseif item.icon == "arrow-left" then
                line(ix - 7, y, ix + 7, y, 1.7, foreground)
                line(ix - 7, y, ix - 1, y - 6, 1.7, foreground)
                line(ix - 7, y, ix - 1, y + 6, 1.7, foreground)
            elseif item.icon == "flag" then
                line(ix - 6, y - 7, ix - 6, y + 8, 1.6, foreground)
                line(ix - 6, y - 7, ix + 6, y - 7, 1.6, foreground)
                line(ix + 6, y - 7, ix + 4, y - 3, 1.6, foreground)
                line(ix + 4, y - 3, ix + 6, y + 1, 1.6, foreground)
                line(ix - 6, y + 1, ix + 6, y + 1, 1.6, foreground)
            else
                ui.icon(item.icon, ix, y, 17, foreground)
            end
        end
        if t > 0.4 or not item.icon then
            label(
                item.text,
                14,
                mid + (item.icon and 13 or 0),
                y,
                ColorAlpha(foreground, item.icon and clamp((t - 0.4) * 425, 0, 255) or 255)
            )
        end
    end
end

vgui.Register("libNyxButtonGroup", PANEL, "libNyxPanel")

function ui.buttonGroup(parent, opt)
    return vgui.Create("libNyxButtonGroup", parent):Configure(opt or {})
end

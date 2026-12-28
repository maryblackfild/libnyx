local ui, gfx = libNyx.ui.glass, libNyx.graphics
local label, spring, line = ui.label, ui.spring, ui.line
local white = ui.white
local clamp, min = math.Clamp, math.min

local PANEL = {}

function PANEL:Configure(opt)
    opt.items = opt.items or {}
    self:ApplyOptions(opt, 294, 194)
    self.value = opt.value or 0
    self.rows = {}
    return self
end

function PANEL:DoClick()
    local _, y = self:CursorPos()
    for i, edge in ipairs(self.rows) do
        if y <= edge then
            self:SetValue(self.value == i and 0 or i)
            break
        end
    end
end

function PANEL:Paint(w, h)
    local opt = self.options
    local y = 2
    for i, item in ipairs(opt.items) do
        local t = clamp(spring(self, i, self.value == i and 1 or 0, 17, 0.82), 0, 1)
        local row = min(49, (h - 4 - 6 * (#opt.items - 1)) / (#opt.items + 1.24))
        local height = row * (1 + 1.24 * t)
        gfx.liquid(0, y, w, height)
            :Rad(opt.radius or (opt.tiles and 15 or row * 0.5 - 5 * t))
            :Shimmer(0.68)
            :Tint(Color(7, 8, 10))
            :TintStrength(0.79)
            :Refraction(16)
            :Draw()
        label(item.text, 17, 22, y + row * 0.5, white, 0)
        line(w - 28, y + row * 0.5 - 2 + t * 5, w - 23, y + row * 0.5 + 3 - t * 5, 1.8)
        line(w - 18, y + row * 0.5 - 2 + t * 5, w - 23, y + row * 0.5 + 3 - t * 5, 1.8)
        if t > 0.62 then
            local color = Color(191, 194, 203, 255 * (t - 0.62) / 0.38)
            label(item.body, 16, 22, y + row + 8 * t, color, 0)
            if item.second then label(item.second, 16, 22, y + row + 28 * t, color, 0) end
        end
        y = y + height + 6
        self.rows[i] = y
    end
end

vgui.Register("libNyxAccordion", PANEL, "libNyxPanel")

function ui.accordion(parent, opt)
    return vgui.Create("libNyxAccordion", parent):Configure(opt or {})
end

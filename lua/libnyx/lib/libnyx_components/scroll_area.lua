local ui, gfx = libNyx.ui.glass, libNyx.graphics
local fonts, label, spring, panel = ui.fonts, ui.label, ui.spring, ui.panel
local white, dim = ui.white, ui.dim
local clamp, abs, floor, min, max = math.Clamp, math.abs, math.floor, math.min, math.max

local stride = 64

local PANEL = {}

function PANEL:Configure(opt)
    local p = self
    self:ApplyOptions(opt, 344, 396)
    local cache = {}
    p.items = opt.items or {}
    p.expandedHeight = max(176, p:GetTall())
    p.collapsed = opt.collapsed == true
    p.goal, p.offset, p.limit = 0, 0, 0
    local scroller = ui.scrollPanel(p, 12, 74, p:GetWide() - 24, p.expandedHeight - 90)
    local bar = scroller:GetVBar()
    local body = panel(scroller:GetCanvas(), {}, p:GetWide() - 30, max(1, #p.items * stride))
    p.body, p.scroller = body, scroller
    function scroller:OnMouseWheeled(delta) return p:OnMouseWheeled(delta) end
    function bar:AddScroll(delta) return p:OnMouseWheeled(-delta * 0.5) end
    function body:OnMouseWheeled(delta) return p:OnMouseWheeled(delta) end
    function body:Key(key) return p:Key(key) end
    function body:Begin(x, y)
        self.origin, self.start = y - p.offset, p.offset
        self.dragged = false
    end
    function body:Drag(x, y)
        local dy = y - p.offset - self.origin
        if abs(dy) > 4 or self.dragged then
            self.dragged = true
            p.goal = clamp(self.start - dy, 0, p.limit)
        end
    end
    function body:Finish(x, y)
        local dragged = self.dragged
        self.dragged = false
        if dragged or abs(y - self.py) > 4 or x < 0 or y < 0 or y > self:GetTall() or x >= self:GetWide() then
            return
        end
        local i = floor(y / stride) + 1
        local item = p.items[i]
        if not item then return end
        if opt.onSelect then
            opt.onSelect(p, i, item)
            return
        end
        ui.dialog(p, {
            title = "Edit note",
            description = "Update the title or description.",
            value = item.title,
            body = item.text or "",
            onSave = function(_, title, text)
                if not IsValid(p) then return end
                item.title, item.text = title, text
                if opt.onChange then opt.onChange(p, p.items) end
            end,
        })
    end
    function body:Paint(w, h)
        local _, my = self:CursorPos()
        local hover = self:IsHovered() and not self.dragged and floor(my / stride) + 1
        local first = floor(p.offset / stride) + 1
        local slots = math.ceil(p.expandedHeight / stride) + 1
        local amount = spring(self, "highlight", hover and 1 or 0, 23, 1, 0)
        local insert = spring(p, "insert", 1, 16, 0.76, 1)
        if hover then self.row = hover end
        if self.row and amount > 0.01 then
            local y = spring(self, "row", (self.row - 1) * stride, 26, 0.85)
            local press = spring(self, "down", self.down and 1 or 0, 24, 0.74, 0)
            local pad = 2 + press * 5
            ui.layer(pad, y + 3 + press * 2, w - 5 - 2 * pad, stride - 6 - 4 * press, {
                radius = 17,
                tint = 0.07 + press * 0.055,
                refraction = 6 + press * 5,
                alpha = amount,
                shine = 0.4 + press * 0.3,
                frost = 0.14,
                blur = 1,
            })
        end
        for i = first, min(#p.items, first + math.ceil(scroller:GetTall() / stride)) do
            local item = p.items[i]
            local y = math.Round((i - 1) * stride - (1 - insert) * 14)
            local slot = (i - 1) % slots + 1
            local row = cache[slot]
            if not row or row.width ~= w or row.title ~= item.title or row.text ~= item.text then
                row = { width = w, title = item.title, text = item.text, item.title, item.text or "" }
                for j = 1, 2 do
                    surface.SetFont(fonts[j == 1 and 17 or 14])
                    local str = row[j]
                    if surface.GetTextSize(str) > w - 36 then
                        local lo, hi = 0, utf8.len(str) or 0
                        while lo < hi do
                            local mid = math.ceil((lo + hi) * 0.5)
                            if
                                surface.GetTextSize(str:sub(1, (utf8.offset(str, mid + 1) or #str + 1) - 1) .. "…")
                                <= w - 36
                            then
                                lo = mid
                            else
                                hi = mid - 1
                            end
                        end
                        row[j] = str:sub(1, (utf8.offset(str, lo + 1) or #str + 1) - 1) .. "…"
                    end
                end
                cache[slot] = row
            end
            local enter = clamp(insert, 0, 1)
            local x = 13 + math.Round((hover == i and amount * 3 or 0) + (1 - enter) * 12)
            label(row[1], 17, x, y + 21, enter == 1 and white or ColorAlpha(white, 255 * enter), 0)
            label(row[2], 14, x, y + 44, enter == 1 and dim or ColorAlpha(dim, 255 * enter), 0)
        end
    end
    function scroller:Paint(w, h)
        if p.limit > 0 and h >= 16 then render.UpdateScreenEffectTexture(1) end
    end
    function scroller:PaintOver(w, h)
        if #p.items == 0 then label(opt.empty or "No notes yet", 16, w * 0.5, h * 0.5, dim) end
        if p.limit <= 0 or h < 16 then return end
        local top = (opt.top or 1) * ui.smooth(0, 32, p.offset)
        local bottom = (opt.bottom or 0.62) * ui.smooth(0, 32, p.limit - p.offset)
        gfx.edges(self, w - 7, h, true, min(66, h * 0.46), top, bottom, 14, opt.edgeBlur or 9, 0, nil, 2)
    end
    return self
end

function PANEL:SetCollapsed(state)
    local opt = self.options
    if self.collapsed == state then return end
    self.collapsed = state
    if self.body.down then
        self.body.down = false
        self.body:MouseCapture(false)
    end
    if opt.onToggle then opt.onToggle(self, state) end
end

function PANEL:Think()
    local body, scroller = self.body, self.scroller
    local bar = scroller:GetVBar()
    local t = clamp(spring(self, "fold", self.collapsed and 0 or 1, 20, 0.84, self.collapsed and 0 or 1), 0, 1)
    local h = math.Round(Lerp(t, 76, self.expandedHeight))
    if self:GetTall() ~= h then self:SetTall(h) end
    local w = self:GetWide()
    local height = max(1, h - 90)
    local content = max(1, #self.items * stride)
    if body:GetTall() ~= content or scroller:GetWide() ~= w - 24 or scroller:GetTall() ~= height then
        scroller:SetSize(w - 24, height)
        body:SetSize(w - 30, content)
        scroller:InvalidateLayout(true)
    end
    if self.fold ~= t or self.wasCollapsed ~= self.collapsed then
        self.fold, self.wasCollapsed = t, self.collapsed
        scroller:SetVisible(height > 3)
        scroller:SetMouseInputEnabled(not self.collapsed and t > 0.85)
        scroller:SetAlpha(math.Round(255 * ui.smooth(0.06, 0.7, t)))
    end
    self.limit = max(0, content - self.expandedHeight + 90)
    if bar.Dragging or bar.btnGrip.Depressed then
        self.motion.offset = nil
        self.goal, self.offset = bar:GetScroll(), bar:GetScroll()
    else
        self.goal = clamp(self.goal, 0, self.limit)
        self.offset =
            clamp(spring(self, "offset", self.goal, body.down and 45 or 22, 1, self.offset), 0, self.limit)
        if abs(bar:GetScroll() - self.offset) > 0.01 then bar:SetScroll(self.offset) end
    end
end

function PANEL:OnMouseWheeled(delta)
    if self.collapsed or not self.limit or self.limit == 0 then return false end
    local goal = clamp(self.goal - delta * stride, 0, self.limit)
    if self.goal == goal then return false end
    self.goal = goal
    return true
end

function PANEL:Key(key)
    if key == KEY_SPACE or key == KEY_ENTER then
        self:SetCollapsed(not self.collapsed)
        return true
    end
    if key == KEY_UP or key == KEY_DOWN then return self:OnMouseWheeled(key == KEY_UP and 1 or -1) end
end

function PANEL:DoClick()
    local opt = self.options
    local x, y = self:CursorPos()
    if y > 74 then return end
    if (x - self:GetWide() + 40) ^ 2 + (y - 38) ^ 2 > 23 ^ 2 then
        self:SetCollapsed(not self.collapsed)
        return
    end
    if opt.onAdd then
        opt.onAdd(self)
        return
    end
    ui.dialog(self, {
        title = "New note",
        description = "Add a title and a short description.",
        body = "",
        placeholder = "Title",
        onSave = function(_, title, text)
            if not IsValid(self) then return end
            table.insert(self.items, 1, { title = title, text = text })
            self.goal = 0
            self.motion.insert = { x = 0, v = 0 }
            self:SetCollapsed(false)
            if opt.onChange and IsValid(self) then opt.onChange(self, self.items) end
        end,
    })
end

function PANEL:Paint(w, h)
    local opt = self.options
    local mx, my = self:CursorPos()
    local hot = self:IsHovered() and (mx - w + 40) ^ 2 + (my - 38) ^ 2 < 23 ^ 2
    local r = 20 + spring(self, "add", hot and (self.down and -2 or 2) or 0, 18, 0.52, 0)
    local fold = self.fold or 1
    local pinch = 5 * math.sin(math.pi * fold)
    ui.layer(1 + pinch, 1, w - 2 - 2 * pinch, h - 2, {
        radius = 35 - 8 * fold,
        color = opt.color or Color(7, 8, 11),
        tint = opt.tint or 0.62,
        refraction = 21 + pinch,
        depth = 0.76,
        shine = 0.81 + 0.06 * pinch,
        frost = 0.65,
        blur = 4,
    })
    local title = opt.title or "Notes"
    label(title, 22, 23, 27, white, 0)
    surface.SetFont(fonts[22])
    local tw = surface.GetTextSize(title)
    ui.icon(self.collapsed and "chevron_down" or "chevron_up", 37 + tw, 28, 16, dim)
    label(#self.items .. " " .. (opt.unit or (#self.items == 1 and "note" or "notes")), 14, 24, 51, dim, 0)
    gfx.ensureFb(true)
    ui.layer(w - 40 - r, 38 - r, 2 * r, 2 * r, { tint = hot and 0.2 or 0.11, shine = 1.05, refraction = 10 })
    ui.icon("plus", w - 40, 38, math.Round(r * 1.07), white)
end

vgui.Register("libNyxScrollArea", PANEL, "libNyxPanel")

function ui.scrollArea(parent, opt)
    return vgui.Create("libNyxScrollArea", parent):Configure(opt or {})
end

local ui, gfx = libNyx.ui.glass, libNyx.graphics
local label, spring = ui.label, ui.spring
local white, dim, blue = ui.white, ui.dim, ui.blue

local base = Color(8, 9, 11)

local PANEL = {}

function PANEL:Configure(anchor, opt)
    local p = self
    self:SetSize(ScrW(), ScrH())
    self.motion = {}
    self.anchor = anchor
    anchor.popup = p
    p:SetCursor("arrow")
    p:MakePopup()
    local width = math.min(448, ScrW() - 28)
    local extra = opt.body ~= nil and 62 or 0
    local card = ui.card(p, {
        w = width,
        h = 228 + extra,
        radius = 38,
        color = base,
        tint = 0.89,
        frost = 0.9,
        blur = 5,
        shine = 0.72,
        paint = function(self, w, h)
            label(opt.title or "Rename", 22, 25, 34, white, 0)
            label(opt.description or "", 15, 25, 65, dim, 0)
        end,
    })
    self.card = card
    local field = ui.input(
        card,
        { x = 20, y = 83, w = width - 40, value = opt.value, placeholder = opt.placeholder, noClear = true }
    )
    local second
    if extra > 0 then
        second = ui.input(
            card,
            { x = 20, y = 145, w = width - 40, value = opt.body, placeholder = "Description", noClear = true }
        )
    end
    local cancel = ui.button(
        card,
        { x = width - 223, y = 151 + extra, w = 112, text = opt.cancel or "Cancel", onClick = function() p:Close() end }
    )
    local function save()
        if p.closing then return end
        local value = string.Trim(field.entry:GetValue())
        if value == "" then
            field.entry:RequestFocus()
            return
        end
        p:Close()
        if opt.onSave and IsValid(anchor) then
            if second then
                opt.onSave(anchor, value, string.Trim(second.entry:GetValue()))
            else
                opt.onSave(anchor, value)
            end
        end
    end
    local ok = ui.button(
        card,
        { x = width - 111, y = 151 + extra, w = 98, text = opt.save or "Save", color = blue, onClick = save }
    )
    field.entry.OnEnter = save
    local order = { field.entry, cancel, ok }
    if second then
        field.entry.OnEnter = function() second.entry:RequestFocus() end
        second.entry.OnEnter = save
        table.insert(order, 2, second.entry)
    end
    for i, control in ipairs(order) do
        local old = control.OnKeyCodePressed
        control.OnKeyCodePressed = function(self, key)
            if key == KEY_ESCAPE then
                p:Close()
                return
            end
            if key == KEY_TAB then
                local prev = input.IsKeyDown(KEY_LSHIFT) or input.IsKeyDown(KEY_RSHIFT)
                order[(i - 1 + (prev and -1 or 1)) % #order + 1]:RequestFocus()
                return
            end
            if old then return old(self, key) end
        end
    end
    field.entry:RequestFocus()
    field.entry:SelectAllText()
    return self
end

function PANEL:Close()
    self.closing = true
    if IsValid(self.anchor) then self.anchor:RequestFocus() end
end

function PANEL:OnMousePressed()
    self:Close()
    local root = libNyx.ui.window
    if IsValid(root) and not root:Inside(self:CursorPos()) then root:Remove() end
end

function PANEL:OnKeyCodePressed(key)
    if key == KEY_ESCAPE then self:Close() end
end

function PANEL:Think()
    if not IsValid(self.anchor) then
        self:Remove()
        return
    end
    local t = spring(self, "appear", self.closing and 0 or 1, 18, self.closing and 1 or 0.74, 0)
    if self.closing and t < 0.01 then
        self:Remove()
        return
    end
    self.amount = math.Clamp(t, 0, 1)
    self.card:SetPos((self:GetWide() - self.card:GetWide()) * 0.5, (self:GetTall() - self.card:GetTall()) * 0.5 + 70 * (1 - t))
    self.card:SetAlpha(255 * self.amount)
end

function PANEL:Paint(w, h)
    for mode = 3, 4 do
        gfx.effect("motion", 0, 0, w, h, w, h, mode, 1, 0, 15 * (self.amount or 0), 0, 0)
    end
    surface.SetDrawColor(0, 0, 0, 124 * (self.amount or 0))
    surface.DrawRect(0, 0, w, h)
    gfx.ensureFb(true)
end

vgui.Register("libNyxDialog", PANEL, "EditablePanel")

function ui.dialog(anchor, opt)
    if not IsValid(anchor) then return end
    if IsValid(anchor.popup) then anchor.popup:Remove() end
    return vgui.Create("libNyxDialog"):Configure(anchor, opt)
end

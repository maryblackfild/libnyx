local ui = libNyx.ui.glass

local PANEL = {}

function PANEL:Init()
    self:SetPaintBackground(false)
    self:SetCursor("hand")
    self:SetMouseInputEnabled(true)
    self:SetKeyboardInputEnabled(true)
    self.motion = {}
end

function PANEL:ApplyOptions(opt, w, h)
    self.options = opt
    self:SetPos(opt.x or 0, opt.y or 0)
    self:SetSize(opt.w or w, opt.h or h)
    self.value, self.disabled = opt.value, opt.disabled
    if not self.OnChange then self.OnChange = opt.onChange end
    if not self.DoClick then self.DoClick = opt.onClick end
end

function PANEL:SetValue(v, silent)
    if self.value == v then return end
    self.value = v
    if not silent and self.OnChange then self:OnChange(v) end
end

function PANEL:GetValue() return self.value end

function PANEL:OnMousePressed(code)
    if self.disabled or code ~= MOUSE_LEFT then return end
    local x, y = self:CursorPos()
    if self.Begin and self:Begin(x, y) == false then return end
    self.down, self.px, self.py = true, x, y
    self:RequestFocus()
    self:MouseCapture(true)
end

function PANEL:OnCursorMoved(x, y)
    if self.down and self.Drag then self:Drag(x, y) end
end

function PANEL:OnMouseReleased(code)
    if code ~= MOUSE_LEFT or not self.down then return end
    self.down = false
    self:MouseCapture(false)
    if self.disabled then return end
    local x, y = self:CursorPos()
    if self.Finish then return self:Finish(x, y) end
    if self.DoClick and x >= 0 and x < self:GetWide() and y >= 0 and y < self:GetTall() then self:DoClick() end
end

function PANEL:OnKeyCodePressed(key)
    if self.disabled then return end
    if self.Key and self:Key(key) then return end
    if (key == KEY_SPACE or key == KEY_ENTER) and self.DoClick then self:DoClick() end
end

function PANEL:OnRemove()
    if self.down then self:MouseCapture(false) end
    if IsValid(self.popup) then self.popup:Remove() end
end

vgui.Register("libNyxPanel", PANEL, "DPanel")

function ui.panel(parent, opt, w, h)
    local p = vgui.Create("libNyxPanel", parent)
    p:ApplyOptions(opt, w, h)
    return p
end

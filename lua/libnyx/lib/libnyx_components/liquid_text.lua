local ui, gfx = libNyx.ui.glass, libNyx.graphics
local base = vgui.GetControlTable("libNyxPanel")
local clamp, floor, min, max = math.Clamp, math.floor, math.min, math.max

local faces = {
    { "Geist", 700 },
    { "Manrope", 500 },
    { system.IsWindows() and "Times New Roman" or "Liberation Serif", 700 },
    { "Manrope ExtraBold", 800 },
}
for i, face in ipairs(faces) do
    surface.CreateFont(
        "libNyx.clock." .. i,
        { font = face[1], weight = face[2], size = 144, extended = true, antialias = true }
    )
end

local captions, captionColor = {}, Color(251, 252, 255, 140)
for size = 12, 24 do
    local name = "libNyx.caption." .. size
    surface.CreateFont(
        name,
        { font = "Geist", weight = 700, size = math.Round(size * 1.27), extended = true, antialias = true }
    )
    captions[size] = name
end

local PANEL = {}

function PANEL:Configure(opt)
    self:ApplyOptions(opt, 350, 148)
    self.images = opt.images or {}
    self.styles = opt.fonts or {}
    self.words = opt.words or {}
    self.count = max(1, #self.styles, #self.images, #self.words)
    self.value = clamp(floor(tonumber(opt.value) or 1), 1, self.count)
    self.text, self.font = tostring(opt.text or "libnyx"), opt.font or "libNyx.clock.1"
    if self.count == 1 and not opt.onClick then
        self:SetCursor("arrow")
        self:SetMouseInputEnabled(false)
        self:SetKeyboardInputEnabled(false)
    end
    if not opt.onClick then self.DoClick = self.Next end
    return self
end

function PANEL:Refresh()
    local opt = self.options
    if self.pending then return end
    if self.previous then
        self.refreshQueued = true
        return
    end
    self.refreshQueued = nil
    self.pending = true
    hook.Add("PreRender", self, function(self)
        hook.Remove("PreRender", self)
        self.pending = nil
        local index = self.value
        local font = self.font
        if #self.styles > 0 and opt.cycleFonts ~= false then font = self.styles[(index - 1) % #self.styles + 1] end
        if #self.words > 0 then self.text = tostring(self.words[(index - 1) % #self.words + 1]) end
        local field = gfx.glyph(self, self.text, font, opt.paintMask)
        if opt.reference and not opt.paintMask then
            surface.SetFont(font)
            field.reference = max(field.w, surface.GetTextSize(opt.reference) * field.scale)
        end
        field.index = index
        self.previous, self.current = self.current, field
        self.start = SysTime()
    end)
end

function PANEL:SetFont(font)
    self.styles = {}
    self.count = max(1, #self.images, #self.words)
    self.value = min(self.count, self.value)
    self.font = font
    self:Refresh()
end

function PANEL:SetText(text)
    text = tostring(text)
    if self.text == text and #self.words == 0 then return end
    self.words = {}
    self.count = max(1, #self.images, #self.styles)
    self.value = min(self.count, self.value)
    self.text = text
    self:Refresh()
end

function PANEL:SetValue(index, silent)
    if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > self.count then return end
    base.SetValue(self, index, silent)
end

function PANEL:Next() self:SetValue(self.value % self.count + 1) end

function PANEL:OnRemove()
    hook.Remove("PreRender", self)
    gfx.releaseGlyph(self.previous)
    gfx.releaseGlyph(self.current)
    self.previous, self.current = nil, nil
    base.OnRemove(self)
end

function PANEL:Paint(w, h)
    local opt = self.options
    local now = SysTime()
    local b = self.current
    local a = self.previous or b
    local t = self.previous and clamp((now - self.start) * ui.tempo / max(0.05, opt.duration or 0.9), 0, 1) or 1
    if #self.images > 0 then
        local i, j = b and b.index or self.value, a and a.index or self.value
        local front = ui.getWallpaper(self.images[(i - 1) % #self.images + 1])
        local back = ui.getWallpaper(self.images[(j - 1) % #self.images + 1])
        if front and back then
            gfx.wallpaper(self, w, h, front, back, opt.radius or 26, 1 - t * t * (3 - 2 * t))
        end
    end
    if b then gfx.glassText(self, w, h, a, b, t, opt) end
    if opt.caption then
        local unit = min(w, h * 0.8)
        local size = clamp(math.Round(unit * 0.056), 12, 24)
        draw.SimpleText(
            opt.caption,
            captions[size],
            w * 0.5,
            h * (opt.center or 0.5) - unit * 0.118,
            captionColor,
            TEXT_ALIGN_CENTER,
            TEXT_ALIGN_CENTER
        )
    end
    if t < 1 or self.pending then return end
    if self.previous then
        gfx.releaseGlyph(self.previous)
        self.previous = nil
    end
    if
        b
        and b.index == self.value
        and self.count > 1
        and not self.disabled
        and (opt.interval or 0) > 0
        and now - self.start >= opt.interval
    then
        self:Next()
    end
    if IsValid(self) and (self.refreshQueued or not b or b.index ~= self.value) then self:Refresh() end
end

vgui.Register("libNyxLiquidText", PANEL, "libNyxPanel")

function ui.liquidText(parent, opt)
    return vgui.Create("libNyxLiquidText", parent):Configure(opt or {})
end

local ui, gfx = libNyx.ui.glass, libNyx.graphics
local label = ui.label
local white, dim, blue = ui.white, ui.dim, ui.blue
local black, tile, border = Color(8, 9, 10), Color(18, 19, 21), Color(30, 31, 32)
local entries, backdrop, searchResults = include("libnyx/lib/libnyx_examples.lua")
local wallpapers

local componentSettings = {
    stepper = {
        { "Refraction", "refraction", 0, 36, 1, 19 },
        { "Spectrum", "spectrum", 0, 1, 0.01, 0 },
    },
    progress = {
        { "Thickness", "thickness", 6, 24, 1, 12 },
        { "Spectrum", "spectrum", 0, 1, 0.01, 0 },
    },
    button = {
        { "Refraction", "refraction", 0, 30, 1, 22 },
        { "Tint", "tint", 0, 1, 0.001, 0.018 },
        { "Spectrum", "spectrum", 0, 1, 0.01, 0 },
    },
    actionButton = {
        { "Final width", "finalWidth", 130, 210, 1, 158 },
    },
    tabs = {
        { "Label size", "size", 13, 18, 1, 15 },
        { "Dispersion", "dispersion", 0, 1, 0.01, 0.48 },
    },
    badge = {
        { "Scroll speed", "rate", 5, 90, 1, 22 },
        { "Tint", "tint", 0, 1, 0.001, 0.8 },
    },
    slideToConfirm = {
        { "Threshold", "threshold", 0.55, 1, 0.01, 0.9 },
        { "Refraction", "refraction", 0, 42, 1, 30 },
    },
    card = {
        { "Radius", "radius", 0, 80, 1, 26 },
        { "Frost", "frost", 0, 1, 0.01, 0.83 },
        { "Refraction", "refraction", 0, 60, 1, 24 },
        { "Spectrum", "spectrum", 0, 1, 0.01, 0 },
    },
    rangeSlider = {
        { "Thumb width", "thumb", 28, 62, 0.5, 49.5 },
    },
    switch = {
        { "Track width", "trackWidth", 66, 94, 1, 80 },
        { "Refraction", "refraction", 0, 37, 0.5, 26 },
    },
    checkbox = {
        { "Box size", "size", 19, 29, 1, 26 },
    },
    buttonGroup = {
        { "Gap", "gap", 2, 12, 1, 8 },
    },
    input = {
        { "Tint", "tint", 0.02, 0.3, 0.01, 0.06 },
    },
    search = {
        { "Tint", "tint", 0.02, 0.3, 0.01, 0.06 },
    },
    accordion = {
        { "Radius", "radius", 0, 25, 1, 15 },
    },
    dateReel = {
        { "Refraction", "refraction", 0, 24, 1, 17 },
    },
    carousel = {
        { "Card inset", "shrink", 0, 34, 1, 16 },
        { "Edge refraction", "warp", 0, 20, 1, 12 },
        { "Edge blur", "edgeBlur", 0, 16, 0.5, 16 },
    },
    liquidText = {
        { "Refraction", "refraction", 0, 46, 0.5, 15 },
        { "Dispersion", "dispersion", 0, 0.6, 0.005, 0.055 },
        { "Deform", "deform", 0, 1, 0.01, 1 },
        { "Transition time", "duration", 0.25, 2, 0.01, 1.12 },
    },
    ripple = {
        { "Button size", "size", 38, 80, 1, 56 },
        { "Corner radius", "radius", 0, 68, 1, 26 },
    },
    scrollArea = {
        { "Top refraction", "top", 0, 1.5, 0.05, 1 },
        { "Bottom refraction", "bottom", 0, 1.5, 0.05, 0.62 },
        { "Glass tint", "tint", 0.25, 0.9, 0.01, 0.62 },
    },
    colorPicker = {
        { "Circle size", "size", 38, 56, 1, 50 },
    },
}

local function optics(root, w, h)
    local wide = math.min(354, math.floor(w * 0.46))
    local page = ui.panel(root, { x = 0, y = 111, w = w, h = h - 111 })
    page:SetCursor("arrow")
    page:SetVisible(false)
    local preview = ui.panel(page, { x = 0, y = 0, w = w - wide, h = h - 203 })
    preview.frameRadius = 20
    page.preview = preview
    page.window = { radius = preview.frameRadius, shape = gfx.SHAPE_CIRCLE }
    local scroller = ui.scrollPanel(page, w - wide + 4, 62, wide - 22, h - 193)
    local bar = scroller:GetVBar()
    function page:Paint()
        gfx.draw(26, w - wide, 8, wide - 15, h - 135, Color(15, 16, 19))
        label("Glass settings", 20, w - wide + 20, 36, white, 0)
        ui.icon("settings", w - 46, 36, 21, dim)
    end
    local settings = {
        { "Size", "size", 70, 340, 1, 206, "shrink", "expand" },
        { "Corner radius", "radius", 0, 160, 1, 44, "square", "square_round_corner" },
        { "Refraction / px", "refraction", 0, 80, 0.5, 24, "move_horizontal", "waves" },
        { "Depth", "depth", 0, 1, 0.01, 0.54, "layers_2", "layers_3" },
        { "Dispersion", "dispersion", 0, 1, 0.01, 0.22, "triangle", "blend" },
        { "Frost", "frost", 0, 1, 0.01, 0.33, "cloud", "snowflake" },
        { "Blur / px", "blur", 0, 9, 0.1, 2.4, "focus", "cloud_fog" },
        { "Rim light", "shine", 0, 2.5, 0.01, 1.08, "sun_dim", "sun" },
        { "Light angle", "angle", -3.14, 3.14, 0.01, -2.36, "sunrise", "sunset" },
        { "Saturation", "saturation", 0, 2, 0.01, 1.1, "droplet", "droplets" },
        { "Tint", "tint", 0, 1, 0.01, 0.14, "pipette", "paint_bucket" },
        { "Edge / px", "edge", 1.1, 6, 0.1, 1.2, "square_dashed", "feather" },
        { "Light speed", "speed", 0, 4, 0.1, 1, "snail", "rabbit" },
        { "Ripple speed", "rippleSpeed", 0.25, 2, 0.05, 1, "clock", "waves" },
        { "Cursor radius", "reach", 1, 200, 1, 95, "circle_dot", "radar" },
        { "Cursor pull / px", "pull", 0, 24, 0.5, 4, "mouse_pointer_2", "magnet" },
    }
    page.settings = settings
    local values, controls = {}, {}
    local width = wide - 36
    local container = vgui.Create("DPanel", scroller:GetCanvas())
    local groups = { [1] = "Shape", [3] = "Optics", [8] = "Light", [11] = "Colour", [12] = "Surface" }
    local y, colourY, pointerY = 0
    for i, row in ipairs(settings) do
        if groups[i] then y = y + 38 end
        if i == 12 then
            colourY = y - 38
            y = y + 56
        end
        if i == 15 then
            pointerY = y
            y = y + 62
        end
        row.y = y
        local key = row[2]
        values[key] = key == "rippleSpeed" and ui.rippleSpeed or row[6]
        controls[i] = ui.rangeSlider(container, {
            x = 31,
            y = y + 22,
            w = width - 62,
            h = 44,
            min = row[3],
            max = row[4],
            step = row[5],
            value = values[key],
            onChange = function(self, value)
                values[key] = value
                if key == "rippleSpeed" then ui.rippleSpeed = value end
            end,
        })
        y = y + 74
    end
    local initial = Color(192, 218, 255)
    local picker = ui.colorPicker(
        container,
        { x = width - 63, y = colourY + 1, w = 52, h = 52, single = true, size = 36, value = initial, ripple = false }
    )
    local pointer =
        ui.switch(container, { x = 16, y = pointerY + 2, w = width - 18, h = 56, text = "Pointer", value = true })
    local endY = y + 10
    container:SetSize(width, endY)
    function bar:AddScroll(delta)
        local limit = math.max(0, container:GetTall() - scroller:GetTall())
        self.goal = math.Clamp((self.goal or self:GetScroll()) + delta * 34, 0, limit)
        return true
    end
    function scroller:OnMouseWheeled(delta) return bar:AddScroll(-2 * delta) end
    local open = 1
    function page:Think()
        if IsValid(picker.popup) then
            self.motion.scroll, bar.goal = nil, nil
            return
        end
        local t = math.Clamp(ui.spring(self, "pointer", pointer.value and 1 or 0, 20, 1, 1), 0, 1)
        if open ~= t then
            local last = container:GetTall() - scroller:GetTall()
            local height = math.Round(Lerp(t, pointerY + 70, endY))
            if t > open and (bar.goal or bar:GetScroll()) >= last - 4 then bar.goal = height - scroller:GetTall() end
            open = t
            for i = 15, 16 do
                local row = settings[i]
                local top = row.y - 30 * (1 - t)
                controls[i]:SetPos(31, math.Round(top + 22))
                controls[i]:SetAlpha(math.Round(255 * t))
                controls[i]:SetVisible(t > 0)
                controls[i]:SetMouseInputEnabled(t > 0.94)
            end
            if height ~= container:GetTall() then
                container:SetTall(height)
                scroller:InvalidateLayout()
            end
        end
        if bar.Dragging or bar.btnGrip.Depressed then bar.goal = nil end
        if not bar.goal then
            self.motion.scroll = nil
            return
        end
        bar.goal = math.Clamp(bar.goal, 0, math.max(0, container:GetTall() - scroller:GetTall()))
        local offset = ui.spring(self, "scroll", bar.goal, 22, 1, bar:GetScroll())
        bar:SetScroll(offset)
        if math.abs(offset - bar.goal) < 0.2 then
            bar:SetScroll(bar.goal)
            bar.goal = nil
            self.motion.scroll = nil
        end
    end
    function container:Paint(cw, ch)
        local top = bar:GetScroll()
        local bottom = top + scroller:GetTall()
        for i, row in ipairs(settings) do
            local y = row.y
            if i >= 15 then y = y - 30 * (1 - open) end
            if y + 70 >= top and y - 38 <= bottom and (i < 15 or open > 0) then
                if groups[i] then label(groups[i], 16, 16, y - 20, dim, 0) end
                local name = i >= 15 and ColorAlpha(white, 255 * open) or white
                local ink = i >= 15 and ColorAlpha(dim, 255 * open) or dim
                label(row[1], 15, 16, y + 13, name, 0)
                local v = values[row[2]]
                local s = row[5] >= 1 and tostring(math.Round(v)) or string.format("%.2f", v)
                label(s, 14, cw - 16, y + 13, ink, TEXT_ALIGN_RIGHT)
                ui.icon(row[7], 23, y + 44, 17, ink)
                ui.icon(row[8], cw - 23, y + 44, 17, ink)
            end
        end
        if colourY + 56 >= top and colourY <= bottom then
            local c = picker.value
            label("Glass colour", 15, 16, colourY + 26, white, 0)
            label(
                string.format("#%02X%02X%02X  %d%%", c.r, c.g, c.b, math.Round(c.a / 2.55)),
                13,
                cw - 72,
                colourY + 26,
                dim,
                TEXT_ALIGN_RIGHT
            )
        end
    end
    local pw, ph = preview:GetSize()
    local x, y = pw * 0.5, ph * 0.5
    preview:SetCursor("sizeall")
    function preview:Begin(mx, my)
        self.dx, self.dy = x - mx, y - my
    end
    function preview:Drag(mx, my)
        x, y = mx + self.dx, my + self.dy
    end
    function preview:Paint(bw, bh)
        local size = math.min(values.size, bw - 24, bh - 24)
        local half = size * 0.5
        x, y = math.Clamp(x, half + 8, bw - half - 8), math.Clamp(y, half + 8, bh - half - 8)
        if not page.world then
            label("Liquid Glass", math.Clamp(math.floor(bw / 28) * 4, 32, 52), bw * 0.5, bh * 0.5 - 136)
            backdrop(20, bh * 0.5 - 85, bw - 40, 170)
            label("Drag to move the lens", 16, bw * 0.5, bh * 0.5 + 125, dim)
        end
        gfx.ensureFb(true)
        local mx, my = self:CursorPos()
        local c = picker.value
        local glass = gfx.liquid(x - half, y - half, size, size)
            :Rad(values.radius)
            :Shape(gfx.SHAPE_CIRCLE)
            :Refraction(values.refraction)
            :Depth(values.depth)
            :Dispersion(values.dispersion)
            :GlassBlur(values.frost, values.blur, self)
            :Shimmer(values.shine)
            :LightAngle(values.angle)
            :Saturation(values.saturation)
            :Tint(c.r, c.g, c.b)
            :TintStrength(values.tint)
            :Alpha(c.a / 255)
            :EdgeSmooth(values.edge)
            :Speed(values.speed)
        if open > 0 then glass:Cursor(mx, my, values.reach, values.pull * 0.001 * open, 1.8) end
        glass:Draw()
    end
    function preview:PaintOver()
        if not self.pending then return end
        gfx.snapshot()
        page.world = not page.world
        self.pending.text = page.world and "Demo" or "World"
        self.pending = nil
        ui.sweep(self, x, y, 0, true, 0.85)
    end
    function page:OnVisibilityChanged(visible)
        if visible or not IsValid(preview) then return end
        if IsValid(preview.wave) then preview.wave:Remove() end
        preview.pending = nil
        bar.goal = nil
    end
    local buttonW = math.min(145, (pw - 12) / 3)
    ui.button(page, {
        x = pw * 0.5 - buttonW * 1.5,
        y = ph + 12,
        w = buttonW,
        h = 60,
        text = "Reset",
        size = 15,
        onClick = function()
            for i, row in ipairs(settings) do
                controls[i]:SetValue(row[6])
            end
            picker:SetValue(initial)
            pointer:SetValue(true)
            x, y = pw * 0.5, ph * 0.5
        end,
    })
    ui.button(page, {
        x = pw * 0.5 - buttonW * 0.5,
        y = ph + 12,
        w = buttonW,
        h = 60,
        text = "World",
        size = 15,
        onClick = function(self) preview.pending = self end,
    })
    ui.button(page, {
        x = pw * 0.5 + buttonW * 0.5,
        y = ph + 12,
        w = buttonW,
        h = 60,
        text = "Copy",
        size = 15,
        color = blue,
        onClick = function()
            local v, c = values, picker.value
            local code = string.format(
                [[libNyx.graphics.ensureFb(true)
libNyx.graphics.liquid(%d, %d, %d, %d):Rad(%d):Shape(libNyx.graphics.SHAPE_CIRCLE)
    :Refraction(%g):Depth(%g):Dispersion(%g):GlassBlur(%g, %g)
    :Shimmer(%g):LightAngle(%g):Saturation(%g):Tint(%d, %d, %d):TintStrength(%g)
    :Alpha(%g):EdgeSmooth(%g):Speed(%g)]],
                math.max(0, math.floor((ScrW() - v.size) * 0.5)),
                math.max(0, math.floor((ScrH() - v.size) * 0.5)),
                v.size,
                v.size,
                v.radius,
                v.refraction,
                v.depth,
                v.dispersion,
                v.frost,
                v.blur,
                v.shine,
                v.angle,
                v.saturation,
                c.r,
                c.g,
                c.b,
                v.tint,
                c.a / 255,
                v.edge,
                v.speed
            )
            if pointer.value then
                code = "local mx, my = gui.MousePos()\n"
                    .. code
                    .. string.format(":Cursor(mx, my, %g, %g, 1.8)", v.reach, v.pull * 0.001)
            end
            SetClipboardText(code .. ":Draw()")
            ui.toast(root, {
                title = "Copied",
                description = "Paste me into your client code",
                duration = 1.6,
                ripple = false,
            })
        end,
    })
    function page:Locate(name)
        for k, row in ipairs(settings) do
            if row[1]:find(name, 1, true) then
                if k >= 14 then
                    pointer:SetValue(true)
                    bar.goal = container:GetTall()
                else
                    bar.goal = row.y - 36
                end
                return
            end
        end
    end
    return page
end

function libNyx.ui.openLiquidGlass(start)
    if IsValid(libNyx.ui.window) then libNyx.ui.window:Remove() end
    local sw, sh = ScrW(), ScrH()
    local w, h = math.min(sw - 24, 1481), math.min(sh - 24, 934)
    local shield = vgui.Create("EditablePanel")
    shield:SetSize(sw, sh)
    shield:MakePopup()
    local root = vgui.Create("EditablePanel", shield)
    root:SetSize(w, h)
    root:Center()
    root.frameRadius = 25
    root.motion = {}
    libNyx.ui.window = root
    function root:Inside(x, y)
        local a, b = self:ScreenToLocal(x, y)
        local dx = math.max(0, math.abs(a - w * 0.5) - w * 0.5 + 25)
        local dy = math.max(0, math.abs(b - h * 0.5) - h * 0.5 + 25)
        return dx * dx + dy * dy <= 625
    end
    hook.Add("OnPauseMenuShow", root, function(self)
        if IsValid(self.activeSearch) or self.searchEscape then
            self.searchEscape = true
            if IsValid(self.activeSearch) then self.activeSearch:Dismiss() end
            return false
        end
        self:Remove()
        return false
    end)
    function root:OnRemove()
        hook.Remove("OnPauseMenuShow", self)
        if libNyx.ui.window == self then libNyx.ui.window = nil end
        if IsValid(shield) then shield:Remove() end
    end
    function shield:OnMousePressed()
        if IsValid(root) then root:Remove() end
    end
    function root:OnMousePressed()
        if not self:Inside(gui.MousePos()) then self:Remove() end
    end
    local function page()
        local p = vgui.Create("DPanel", root)
        p:SetPos(2, 111)
        p:SetSize(w - 4, h - 113)
        p:SetPaintBackground(false)
        p:SetVisible(false)
        return p
    end
    local intro, catalog, faq = page(), page(), page()
    local lab = optics(root, w, h)
    root.optics = lab
    local center = (w - 4) * 0.5
    local scale = math.min(1, (h - 111) / 823, (w - 48) / 1000)
    local middle = (h - 113) * 0.5 - 25 * scale
    local title = "Glass that changes everything"
    local titleSize = math.max(32, math.floor(22 * scale) * 4)
    surface.SetFont(ui.fonts[titleSize])
    while titleSize > 32 and surface.GetTextSize(title) > w * 0.88 do
        titleSize = titleSize - 4
        surface.SetFont(ui.fonts[titleSize])
    end
    local wrap = surface.GetTextSize(title) > w - 52
    local titleY = middle - 86 * scale
    local gap = (wrap and titleSize or titleSize * 0.5) + math.max(22, 32 * scale)
    local slideW = math.min(w - 40, math.max(300, math.Round(400 * scale)))
    local slideH = math.max(84, math.Round(116 * scale))
    local slide = ui.slideToConfirm(intro, {
        x = center - slideW * 0.5,
        y = math.Round(titleY + gap + math.max(42, 78 * scale)),
        w = slideW,
        h = slideH,
        text = "Slide to explore",
        pending = "Opening",
        pendingTime = 0.82,
        color = Color(39, 160, 255),
        success = "Opening",
        arrow = true,
        track = Color(33, 34, 36),
        fill = false,
    })
    function intro:Paint()
        local y = math.Round(titleY)
        label("Open source - Copy and Paste", 16, center, y - gap, dim)
        if wrap then
            label("Glass that changes", titleSize, center, y - titleSize * 0.55, white)
            label("everything", titleSize, center, y + titleSize * 0.55, white)
        else
            label(title, titleSize, center, y, white)
        end
        label("Introducing libNyx " .. libNyx.version, scale < 0.7 and 16 or "body20", center, y + gap, dim)
    end
    local cols = w >= 1110 and 2 or 1
    local side = w >= 1290 and 228 or w >= 1110 and 176 or w >= 756 and 174 or 0
    local cell = math.min(404, math.floor((w - 2 * side - 44 - 20 * (cols - 1)) / cols))
    local total = cell * cols + (cols - 1) * 20
    local left = math.floor((w - total) * 0.5) - 2
    local height = 591
    local vh = h - 113
    local howY = 90 + math.ceil(#entries / cols) * (height + 20) + 18
    local span = howY + 250
    local limit = math.max(0, span - vh)
    local canvas = vgui.Create("DPanel", catalog)
    canvas:SetPaintBackground(false)
    canvas:SetSize(total, span)
    canvas:SetPos(left, 0)
    local tiles = {}
    local goal, offset, selected = 0, 0, 0
    local howVisible = false
    local function wheel(_, delta)
        goal = math.Clamp(goal - delta * 126, 0, limit)
        selected = nil
        return true
    end
    catalog.OnMouseWheeled, canvas.OnMouseWheeled = wheel, wheel
    local nav = vgui.Create("DPanel", catalog)
    nav:SetSize(math.max(side, 1), #entries * 40 + 64)
    nav:SetPaintBackground(false)
    nav:SetVisible(side > 0)
    nav.OnMouseWheeled = wheel
    local grip = ui.panel(catalog, { x = (side > 0 and side or w - 18) - 12, y = 0, w = 18, h = vh })
    grip:SetCursor("hand")
    grip.OnMouseWheeled = wheel
    local length = math.max(48, math.Round(vh * 189 / 821))
    local inset = math.Round(vh * 22 / 821)
    local travel = math.max(1, vh - length - inset * 2)
    function grip:Drag(_, y)
        goal = math.Clamp((y - self.dy - inset) / travel, 0, 1) * limit
        selected = nil
        root.motion.scroll = { x = goal, v = 0 }
    end
    function grip:Begin(x, y)
        local top = inset + offset / limit * travel
        self.dy = y >= top and y <= top + length and y - top or length * 0.5
        self:Drag(x, y)
    end
    local scrollTrack, scrollThumb = Color(12, 13, 15), Color(142, 143, 152)
    function grip:Paint()
        gfx.draw(2, 6, 0, 4, vh, scrollTrack)
        gfx.draw(2, 6, inset + offset / limit * travel, 4, length, self.down and white or scrollThumb)
    end
    local function navItem(i, title)
        if side == 0 then return end
        local b = ui.panel(nav, { x = 18, y = 14 + i * 40, w = side - 36, h = 37 })
        b.OnMouseWheeled = wheel
        function b:DoClick() root:Jump(i) end
        function b:Paint(bw, bh)
            local active = i == root.current
            if active or self:IsHovered() then
                gfx.draw(10, 2, 1, bw - 4, bh - 2, active and Color(24, 25, 28) or tile, gfx.SHAPE_CIRCLE)
            end
            label(title, i == 0 and "body20" or 16, 10, bh * 0.5, active and white or dim, 0)
        end
    end
    navItem(0, "Components")
    if side > 0 then
        local toc = ui.panel(catalog, { x = left + total + 22, y = 28, w = side - 14, h = 112 })
        toc:SetCursor("arrow")
        toc.OnMouseWheeled = wheel
        function toc:Paint()
            label("On this Page", 16, 0, 12, dim, 0)
            local y = ui.spring(self, "line", howVisible and 34 or 0, 21, 1)
            gfx.draw(2, 0, 36, 4, 68, scrollTrack)
            gfx.draw(2, 0, 36 + y, 4, 34, scrollThumb)
        end
        for i, title in ipairs({ "Examples", "How it works" }) do
            local link = ui.panel(toc, { x = 7, y = 36 + (i - 1) * 34, w = side - 23, h = 34 })
            link.OnMouseWheeled = wheel
            function link:Paint()
                local active = howVisible == (i == 2)
                label(title, 16, 10, 17, (active or self:IsHovered()) and white or dim, 0)
            end
            function link:DoClick()
                selected = nil
                goal = i == 1 and 0 or limit
            end
        end
    end
    local preload = not wallpapers
    if preload then wallpapers = {} end
    for i, item in ipairs(entries) do
        local tx = (i - 1) % cols * (cell + 20)
        local ty = 90 + math.floor((i - 1) / cols) * (height + 20)
        local p = vgui.Create("libNyxExample", canvas)
        p:SetSize(cell, height)
        p:SetPos(tx, ty)
        p:SetPaintBackground(false)
        p.OnMouseWheeled = wheel
        p:Build(root, item)
        if item.id == "liquidText" then p.example:Refresh() end
        if preload and (item.id == "liquidText" or item.id == "ripple") then
            for _, path in ipairs(p.example.images or p.example.paths) do
                wallpapers[#wallpapers + 1] = path
            end
        end
        local arrow = ui.panel(p, { x = cell - 65, y = height - 65, w = 41, h = 41 })
        function arrow:Paint()
            gfx.drawCircle(20.5, 20.5, 41, self:IsHovered() and Color(53, 54, 58) or Color(32, 33, 35))
            ui.icon("arrow_right", 20.5, 20.5, 18, self:IsHovered() and white or dim)
        end
        function arrow:DoClick() root:FocusTile(i) end
        local first, second = "", nil
        surface.SetFont(ui.fonts[16])
        for word in item[2]:gmatch("%S+") do
            local lineText = first == "" and word or first .. " " .. word
            if second then
                second = second .. " " .. word
            elseif surface.GetTextSize(lineText) > cell - 116 then
                second = word
            else
                first = lineText
            end
        end
        p:SetVisible(ty < vh)
        tiles[i] = { view = p, x = tx, y = ty, first = first, second = second }
        navItem(i, item[1])
    end
    local lastOffset = -1
    function catalog:Think()
        offset = math.Clamp(ui.spring(root, "scroll", goal, 19, 1, 0), 0, limit)
        local top = math.Round(offset)
        if top ~= lastOffset then
            local start = math.max(1, math.floor((math.min(top, lastOffset) - 90) / (height + 20)) * cols + 1)
            local finish = math.min(#tiles, (math.ceil((math.max(top, lastOffset) + vh) / (height + 20)) + 1) * cols)
            lastOffset = top
            canvas:SetPos(left, -top)
            nav:SetPos(0, -math.Round(offset / math.max(1, limit) * math.max(0, #entries * 40 + 64 - vh)))
            for index = start, finish do
                local tile = tiles[index]
                local visible = tile.y < top + vh and tile.y + height > top
                if tile.view:IsVisible() ~= visible then tile.view:SetVisible(visible) end
            end
        end
        howVisible = offset + vh >= howY + 128 and selected == nil
        local row = math.max(0, math.floor((offset + vh * 0.5 - 90) / (height + 20)))
        root.current = howVisible and -1 or selected or (offset < 42 and 0 or math.min(#entries, row * cols + 1))
    end
    local instructions = {
        "libNyx loads everything automatically.",
        "Click the arrow on a component card.",
        "Use the sliders icon to open Settings.",
        "Adjust the preview, then click Copy.",
        "Paste the code into your client-side Lua.",
    }
    function canvas:Paint()
        label("Components", 32, 0, 50, Color(142, 143, 152), 0)
        if offset + vh > howY then
            label("How it works", 28, 8, howY + 25, white, 0)
            for i, text in ipairs(instructions) do
                label(text, 16, 8, howY + 44 + i * 24, dim, TEXT_ALIGN_LEFT)
            end
        end
        local first = math.max(0, math.floor((offset - 90) / (height + 20))) * cols + 1
        for i = first, math.min(#tiles, first + cols * (math.ceil(vh / (height + 20)) + 1) - 1) do
            local t = tiles[i]
            local x, y = t.x, t.y
            if y >= offset + vh then break end
            gfx.draw(35, x, y, cell, height, tile)
            if entries[i].grid then
                local size = cell - 14
                gfx.effect(
                    "grid",
                    x + 7,
                    y + (height - 96 - size) * 0.5,
                    size,
                    size,
                    size,
                    size,
                    36,
                    entries[i].id == "button" and 0.19 or 0.114
                )
            end
            if t.view.back then t.view.back(x, y) end
            label(entries[i][1], 26, x + 26, y + height - 80, white, 0)
            label(t.first, 16, x + 26, y + height - 52, dim, 0)
            if t.second then label(t.second, 16, x + 26, y + height - 32, dim, 0) end
        end
        gfx.invalidateFb()
    end
    local detail, header, search
    function root:FocusTile(i)
        local item = entries[i]
        if not item then return end
        local id = item.id
        if IsValid(detail) then detail:Remove() end
        detail = page()
        detail:SetVisible(true)
        catalog:SetVisible(false)
        local panelW = math.min(266, math.floor(w * 0.32))
        local bw, bh = math.min(600, math.max(420, w - panelW - 52), w - 32), math.min(550, math.max(464, vh - 12))
        local view = vgui.Create("libNyxExample", detail)
        view:SetSize(bw, bh)
        view.motion, view.opacity, view.detail = {}, 255, true
        local scrollY = 0
        function view:OnMouseWheeled(delta)
            scrollY = math.Clamp(scrollY - delta * 56, 0, math.max(0, bh - vh))
            return true
        end
        function view:Paint()
            gfx.draw(32, 0, 0, bw, bh, tile)
            if item.detailGrid then
                local size = math.min(bw - 16, bh - 96)
                gfx.effect(
                    "grid",
                    (bw - size) * 0.5,
                    (bh - 96 - size) * 0.5,
                    size,
                    size,
                    size,
                    size,
                    36,
                    id == "colorPicker" and 0.17 or 0.114
                )
            end
            if self.back then self.back(0, 0) end
            label(item[1], 22, 24, bh - 42, white, 0)
            gfx.invalidateFb()
        end
        view:Build(root, item)
        local control, opt = view.example, view.options
        local width = control:GetWide()
        local minimum = item.minWidth or math.floor(width * 0.84)
        local maximum = math.min(bw - (id == "rangeSlider" and 54 or 32), math.floor(width * 1.28))
        local rows = {
            { "Width", "w", math.min(width, minimum), math.max(width, maximum), 1, width },
            { "Opacity", "opacity", 75, 255, 1, 255 },
        }
        for _, setting in ipairs(componentSettings[item.component or id] or {}) do
            local title, key, low, high, step, default = unpack(setting)
            rows[#rows + 1] = { title, key, low, high, step, opt[key] or default }
        end
        if item.openTime then
            rows[3] = { "Open time", "duration", 0.2, 0.9, 0.01, item.openTime }
            rows[4] = { "Menu width", "width", id == "popover" and 286 or 225, 360, 1, opt.width or 242 }
        end
        if item.ripple then rows[#rows + 1] = { "Ripple speed", "rippleSpeed", 0.25, 2, 0.05, ui.rippleSpeed } end
        local toggleKey = id == "liquidText" and "cycleFonts" or id == "progress" and "indeterminate"
        local extra = toggleKey and 46 or 0
        local pitch = math.Clamp(math.floor((vh - 104 - extra) / #rows), 51, 62)
        local box = ui.panel(detail, { w = panelW, h = 103 + #rows * pitch + extra })
        box:SetCursor("arrow")
        box:SetVisible(false)
        local sliders = {}
        for j, row in ipairs(rows) do
            local key = row[2]
            sliders[j] = ui.rangeSlider(box, {
                x = 10,
                y = 64 + (j - 1) * pitch,
                w = panelW - 20,
                h = 36,
                compact = true,
                min = row[3],
                max = row[4],
                step = row[5],
                value = row[6],
                onChange = function(_, value)
                    if key == "opacity" then
                        view.opacity = value
                        control:SetAlpha(value)
                    elseif key == "w" then
                        view:ResizeExample(value)
                    else
                        opt[key] = value
                    end
                end,
            })
        end
        function box:Paint(pw, ph)
            gfx.draw(26, 0, 0, pw, ph, tile)
            label("Settings", 19, 20, 25, white, 0)
            for j, row in ipairs(rows) do
                local y = 55 + (j - 1) * pitch
                label(row[1], 15, 20, y, dim, 0)
                label(string.format("%g", sliders[j].value), 14, pw - 20, y, white, TEXT_ALIGN_RIGHT)
            end
        end
        local toggle
        if toggleKey then
            toggle = ui.switch(box, {
                x = 20,
                y = box:GetTall() - 104,
                w = panelW - 26,
                h = 44,
                text = id == "liquidText" and "Cycle fonts" or "Indeterminate",
                trackWidth = 64,
                value = opt[toggleKey],
                onChange = function(_, value)
                    opt[toggleKey] = value
                    if id == "liquidText" and (control.value ~= 1 or control.previous) then control:Refresh() end
                end,
            })
        end
        ui.button(box, {
            x = 10,
            y = box:GetTall() - 57,
            w = panelW - 20,
            h = 52,
            text = "Reset",
            size = 15,
            onClick = function()
                for j, row in ipairs(rows) do
                    sliders[j]:SetValue(row[6])
                end
                if toggle then toggle:SetValue(false) end
            end,
        })
        local back = ui.panel(view, { x = 20, y = 20, w = 40, h = 40, onClick = function() root:ShowPage(1) end })
        local copy = ui.panel(view, {
            x = bw - 64,
            y = bh - 63,
            w = 42,
            h = 42,
            onClick = function(self)
                view:CopyExample()
                self.copied = RealTime()
                local margin = math.max(0, (vh - bh) * 0.5)
                ui.toast(
                    root,
                    {
                        title = "Copied " .. item[1],
                        duration = 1.5,
                        ripple = false,
                        bottom = margin < 96 and margin + 84 or 34,
                    }
                )
            end,
        })
        local tune = ui.panel(
            view,
            { x = bw - 116, y = bh - 63, w = 42, h = 42, onClick = function() view.editing = not view.editing end }
        )
        back:SetZPos(100)
        copy:SetZPos(101)
        tune:SetZPos(102)
        function back:Paint()
            gfx.drawCircle(20, 20, 40, self:IsHovered() and Color(52, 54, 59) or Color(32, 33, 35))
            ui.icon("chevron_left", 20, 20, 18)
        end
        function copy:Paint()
            gfx.drawCircle(21, 21, 42, self:IsHovered() and Color(52, 54, 59) or Color(32, 33, 35))
            ui.icon(self.copied and RealTime() - self.copied < 1.5 and "check" or "copy", 21, 21, 18)
        end
        function tune:Paint()
            gfx.drawCircle(
                21,
                21,
                42,
                view.editing and blue or self:IsHovered() and Color(52, 54, 59) or Color(32, 33, 35)
            )
            for k = -1, 1 do
                local y = 21 + k * 6
                ui.line(12, y, 30, y, 1.6, white)
                gfx.drawCircle(k == 0 and 25 or 17, y, 5, white)
            end
        end
        function view:Think()
            local t = math.Clamp(ui.spring(self, "edit", self.editing and 1 or 0, 19, 0.9, 0), 0, 1)
            local narrow = w < bw + panelW + 36
            local x = math.Round((w - 4 - bw - (narrow and 0 or panelW + 16) * t) * 0.5)
            local y = math.max(0, (vh - bh) * 0.5) - scrollY
            self:SetPos(x, math.Round(y))
            box:SetVisible(t > 0.001)
            if t > 0.001 then
                box:SetAlpha(math.Round(255 * t))
                box:SetPos(
                    narrow and w - panelW - 16 or x + bw + 16 + 20 * (1 - t),
                    math.max(0, (vh - box:GetTall()) * 0.5)
                )
            end
        end
        view:Think()
    end
    function root:ShowPage(id)
        if IsValid(detail) then detail:Remove() end
        if IsValid(self.wave) then self.wave:Remove() end
        if IsValid(self.activeSearch) then self.activeSearch:Dismiss() end
        self.page = id
        header:SetValue(id == 0 and 0 or id == 3 and 1 or id == 1 and 2 or 3, true)
        intro:SetVisible(id == 0)
        catalog:SetVisible(id == 1)
        lab:SetVisible(id == 2)
        faq:SetVisible(id == 3)
        if id == 0 then
            slide:Reset()
            slide.motion = {}
        end
        self:RequestFocus()
    end
    function root:Jump(i)
        if not tiles[i] and i ~= 0 then return end
        if self.page ~= 1 or IsValid(detail) then self:ShowPage(1) end
        selected, self.current = i, i
        goal = i == 0 and 0 or math.Clamp(tiles[i].y - 24, 0, limit)
    end
    function root:Optics(name)
        self:ShowPage(2)
        lab:Locate(name)
    end
    local fw = math.min(548, w - 44)
    ui.accordion(faq, {
        x = center - fw * 0.5,
        y = math.max(6, (vh - 226) * 0.5),
        w = fw,
        h = 226,
        tiles = true,
        value = 1,
        items = {
            {
                text = "How do I customize and copy a component?",
                body = "Open a card in Components and click the sliders icon.",
                second = "Adjust the settings, then click the copy icon at bottom right.",
            },
            {
                text = "Where do I paste the code?",
                body = "Paste it into the client-side Lua that builds your menu.",
                second = "Replace parent with the name of your container panel.",
            },
            {
                text = "Where can I get help?",
                body = "Send us a message on Telegram.",
                second = "https://t.me/nyxteam_gmod",
            },
        },
    })
    local brand = ui.panel(root, { x = 30, y = 25, w = 119, h = 61, onClick = function() root:ShowPage(0) end })
    function brand:Paint()
        ui.icon("logo", 23, 30.5, 37, white, 61)
        if w >= 595 then
            label("libNyx", 20, 53, 22, white, 0)
            label("v" .. libNyx.version, 11, 53, 41, dim, 0)
        end
    end
    local github = ui.panel(
        root,
        {
            x = w - 81,
            y = 30,
            w = 51,
            h = 51,
            onClick = function() gui.OpenURL("https://github.com/maryblackfild/libnyx") end,
        }
    )
    function github:Paint()
        gfx.drawCircle(25.5, 25.5, 51, self:IsHovered() and tile or Color(12, 13, 15))
        gfx.drawCircleOutlined(25.5, 25.5, 51, border, 1)
        ui.icon("github", 25.5, 25.5, 19)
    end
    local searchW = math.min(322, w - 112)
    search = ui.search(root, { x = w - 148, y = 23, w = 59, h = 65, placeholder = "Search", docked = true })
    search:SetCursor("hand")
    searchResults(root, search, root, w - 93 - searchW, 90, searchW, true)
    local headerW = math.min(354, w - 310)
    local names = { "FAQ", "Components", "Demo" }
    local function navigate(_, index) root:ShowPage(index == 1 and 3 or index == 2 and 1 or 2) end
    header = ui.tabs(root, {
        x = math.Round((w - headerW) * 0.5),
        y = 27,
        w = headerW,
        h = 57,
        value = 0,
        items = names,
        size = 16,
        onChange = navigate,
        onReselect = navigate,
    })
    header.items = names
    function header:Think()
        local space = w - 101 - (w + headerW) * 0.5
        if space >= searchW then return end
        local t = math.Clamp((search:GetWide() - space + 41) / 41, 0, 1)
        self:SetAlpha(math.Round(255 * (1 - t)))
        self:SetMouseInputEnabled(t < 0.1)
    end
    function root:Paint()
        local world = lab:IsVisible() and lab.world
        if world then
            local px, py = lab:GetPos()
            local pw, ph = lab.preview:GetSize()
            libNyx.ui.draw.beginMask(px, py, pw, ph, lab.window)
            render.SetStencilCompareFunction(STENCIL_NOTEQUAL)
            render.SetStencilFailOperation(STENCIL_KEEP)
        end
        gfx.draw(self.frameRadius, 0, 0, w, h, black, gfx.SHAPE_CIRCLE)
        if world then libNyx.ui.draw.endMask() end
        if self.page ~= 0 then gfx.draw(0, 1, 110, w - 2, 1, border) end
    end
    function root:PaintOver()
        if self.page == 0 and slide.started then
            local x, y = self:LocalToScreen(0, 0)
            local dx, dy = slide:LocalToScreen(slide:GetWide() - slideH * 0.5, slideH * 0.5)
            local elapsed = (RealTime() - slide.started) * ui.tempo
            local pull = 1 - math.exp(-elapsed * 1.65)
            if slide.greeted and (RealTime() - slide.greeted) * ui.tempo >= 0.09 then
                gfx.snapshot()
                self:ShowPage(1)
                goal, offset, selected = 0, 0, 0
                self.motion.scroll = nil
                ui.sweep(self, dx - x, dy - y, 0, true, 1, pull)
            end
            gfx.sweep(0, 0, w, h, dx, dy, 0, 0, 96, pull, 0, 0, x, y, self.frameRadius)
        end
        gfx.drawOutlined(self.frameRadius, 0, 0, w, h, border, 1, gfx.SHAPE_CIRCLE)
    end
    function root:Think()
        if #wallpapers > 0 then ui.getWallpaper(table.remove(wallpapers, 1)) end
        if sw ~= ScrW() or sh ~= ScrH() then
            libNyx.ui.openLiquidGlass(self.page)
            return
        end
        if not input.IsKeyDown(KEY_ESCAPE) then
            self.searchEscape = nil
        elseif IsValid(self.activeSearch) or self.searchEscape then
            self.searchEscape = true
            if IsValid(self.activeSearch) then self.activeSearch:Dismiss() end
        else
            if gui.IsGameUIVisible() then gui.HideGameUI() end
            self:Remove()
        end
    end
    root:ShowPage(start or 0)
    return root
end

local function openMenu()
    local root = libNyx.ui.window
    if IsValid(root) and IsValid(root:GetParent()) then
        root:GetParent():MakePopup()
        return
    end
    return libNyx.ui.openLiquidGlass()
end

concommand.Add("libnyx_liquid", openMenu)

local function addMenuIcon(menu)
    if not IsValid(menu) then return end
    local desktop = menu.DesktopWidgets
    if not IsValid(desktop) and engine.ActiveGamemode() ~= "sandbox" then return end
    local parent = IsValid(desktop) and desktop or menu
    local icon = menu.libNyxIcon
    if IsValid(icon) and icon:GetParent() == parent then return end
    if IsValid(icon) then icon:Remove() end

    icon = vgui.Create("DButton", parent)
    menu.libNyxIcon = icon
    icon:SetText("")
    icon:SetSize(80, 82)
    if parent == menu then
        icon:SetPos(8, 8)
    else
        icon:SetZPos(-1)
        desktop:InvalidateLayout(true)
    end
    icon.motion = {}
    function icon:Paint(w)
        local hover = ui.spring(self, "hover", self:IsHovered() and 1 or 0, 22, 0.8, 0)
        local press = ui.spring(self, "press", self:IsDown() and 1 or 0, 32, 0.66, 0)
        local mx, my = self:CursorPos()
        local x = w * 0.5 + math.Clamp((mx - w * 0.5) / 16, -2, 2) * hover
        local y = 32 + math.Clamp((my - 32) / 16, -2, 2) * hover
        local width, height = 56 + 8 * hover + 5 * press, 56 + 3 * hover - 8 * press
        local size = 32 + 3 * hover - 3 * press
        gfx.ensureFb(true)
        gfx.liquid(x - width * 0.5, y - height * 0.5, width, height)
            :Shape(gfx.SHAPE_CIRCLE)
            :Rad(17 + 5 * hover + 4 * press)
            :Tint(black)
            :TintStrength(0.52 - 0.16 * hover)
            :GlassBlur(0.28, 2)
            :Depth(0.65)
            :Refraction(13 + 5 * hover + 4 * press)
            :Dispersion(0.21)
            :Shimmer(0.95 + 0.26 * hover)
            :Cursor(mx, my, 46, 0.003 * hover, 1.6)
            :Draw()
        ui.icon("logo", x, y, size, white, size * 61 / 37)
        draw.SimpleText("libNyx", "DermaDefault", w * 0.5, 73, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    function icon:DoClick()
        local x, y = self:LocalToScreen(self:GetWide() * 0.5, 32)
        local root = openMenu()
        if not IsValid(root) then return end

        local shield = root:GetParent()
        local left, top = root:GetPos()
        local width, height = root:GetSize()
        local start = RealTime()
        root:SetAlpha(0)
        function shield:Paint()
            if not IsValid(root) then
                self.Paint = nil
                return
            end
            local t = (RealTime() - start) * ui.tempo / 0.36
            if t >= 1 then
                root:SetAlpha(255)
                self.Paint = nil
                return
            end
            local tx = ui.smooth(0, 0.9, t)
            local ty = ui.smooth(0.06, 0.95, t)
            local fade = ui.smooth(0.58, 1, t)
            local w, h = Lerp(tx, 64, width), Lerp(ty, 52, height)
            local px, py = Lerp(tx, x - 32, left), Lerp(ty, y - 26, top)
            local pulse = math.sin(t * math.pi)
            root:SetAlpha(math.Round(255 * fade))
            gfx.ensureFb(true)
            ui.layer(px, py, w, h, {
                radius = 21 + 4 * tx + 32 * pulse,
                color = black,
                tint = 0.42 + 0.46 * tx,
                alpha = 1 - fade,
                refraction = 16 + 21 * pulse,
                shine = 1.1 - 0.5 * tx,
                blur = 2,
            })
            ui.icon("logo", Lerp(tx, x, left + 53), Lerp(ty, y, top + 55.5), 37, ColorAlpha(white, 255 * (1 - fade)), 61)
        end
    end
end

hook.Add("ContextMenuCreated", "libNyx.desktop", function(menu)
    timer.Simple(0, function() addMenuIcon(menu) end)
end)

hook.Add("OnContextMenuOpen", "libNyx.desktop", function() addMenuIcon(g_ContextMenu) end)

addMenuIcon(g_ContextMenu)

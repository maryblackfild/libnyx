local ui, gfx = libNyx.ui.glass, libNyx.graphics
local label = ui.label
local white, dim, blue = ui.white, ui.dim, ui.blue
local orange, green = Color(249, 115, 22), Color(46, 220, 111)
local black, tile = Color(8, 9, 10), Color(18, 19, 21)
local palette = {
    Color(26, 136, 250),
    Color(255, 67, 108),
    Color(252, 164, 45),
    Color(39, 201, 107),
    Color(146, 90, 248),
    Color(44, 196, 226),
}
local entries = {
    { "Button", "Press and pull the glass.", id = "button", minWidth = 142, grid = true },
    {
        "Action Button",
        "Press the arrow to merge it with the button.",
        id = "actionButton",
        minWidth = 285,
        grid = true,
        ripple = true,
    },
    { "Tabs", "The sliding lens bends each label as it passes.", id = "tabs", minWidth = 258, copyValue = true },
    {
        "Badge",
        "A short message travels around the glass.",
        id = "badge",
        minWidth = 56,
        grid = true,
        detailGrid = true,
    },
    { "Slide to Confirm", "Drag to the end or flick past halfway.", id = "slideToConfirm", minWidth = 270 },
    { "Card", "A moving backdrop under frosted glass.", id = "card", minWidth = 157 },
    { "Slider", "Hold the thumb to open a lens.", id = "rangeSlider", copyValue = true },
    { "Switch", "Click or drag the thumb.", id = "switch", minWidth = 282, copyValue = true },
    { "Checkbox", "Click a shape to toggle the checkmark.", id = "checkbox", grid = true, copyValue = true },
    {
        "Select",
        "Choose a delivery option.",
        id = "select",
        minWidth = 226,
        grid = true,
        copyValue = true,
        openTime = 0.52,
    },
    { "Button Group", "Hover to reveal labels.", id = "buttonGroup", minWidth = 313, grid = true, detailGrid = true },
    { "Dropdown Menu", "Choose an option from the menu.", id = "dropdownMenu", grid = true, openTime = 0.52 },
    { "Popover", "Pick a reminder time.", id = "popover", minWidth = 155, grid = true, openTime = 0.48 },
    { "Menu", "Actions grow from the trigger.", id = "menu", grid = true, openTime = 0.46 },
    { "Search", "Find a component and jump to it.", id = "search", grid = true },
    { "Input", "Enter an email or clear the field.", id = "input", grid = true, detailGrid = true },
    { "Dialog", "Edit the board name locally.", id = "dialog", component = "button", grid = true },
    { "Accordion", "Open a section to inspect the optics.", id = "accordion", copyValue = true },
    { "Toast", "Swipe a notification to dismiss it.", id = "toast", component = "button", grid = true, ripple = true },
    { "Date Reel", "Scroll or drag a column to set the time.", id = "dateReel", minWidth = 285, copyValue = true },
    { "Carousel", "Drag the cards or click either side.", id = "carousel", minWidth = 310, copyValue = true },
    {
        "Sweep",
        "A wave of colour spreads from the point of impact.",
        id = "sweep",
        component = "actionButton",
        grid = true,
        ripple = true,
    },
    {
        "Color Picker",
        "Choose a circle to edit its colour and save swatches.",
        id = "colorPicker",
        minWidth = 186,
        grid = true,
        detailGrid = true,
        ripple = true,
    },
    {
        "Scroll Area",
        "Scroll the notes or click the title to collapse.",
        id = "scrollArea",
        minWidth = 264,
        grid = true,
        detailGrid = true,
    },
    { "Liquid Text", "Click to change the word and wallpaper.", id = "liquidText", copyValue = true },
    { "Ripple", "Press the glass button to change the wallpaper.", id = "ripple", ripple = true, copyValue = true },
    { "Stepper", "Hold either side or use the arrow keys.", id = "stepper", grid = true, detailGrid = true, copyValue = true },
    { "Progress", "Click the bar to advance the upload.", id = "progress", copyValue = true },
}

local function backdrop(x, y, w, h)
    for row = 1, 2 do
        local travel = RealTime() * (row == 1 and 42 or -38)
        local first = math.floor(travel / 100)
        local shift = travel - first * 100
        for k = -1, math.ceil(w / 100) do
            local left = k * 100 + shift
            local a, b = math.max(0, left), math.min(w, left + 90)
            if b > a then
                local c = palette[(k - first + row * 2) % 6 + 1]
                local alpha = math.Clamp(math.min(b, w - a) / 90, 0, 1)
                alpha = alpha * alpha * (3 - 2 * alpha)
                gfx.draw(18, x + a, y + h * 0.5 + (row - 2) * 57 + 4, b - a, 49, Color(c.r, c.g, c.b, alpha * 240))
            end
        end
    end
end

local function searchResults(root, box, parent, x, y, width, docked)
    local list = ui.panel(parent, { x = x, y = y, w = width, h = 204 })
    list:SetVisible(false)
    list:SetCursor("arrow")
    if docked then
        list:SetZPos(120)
        box:SetZPos(121)
        function list:Paint(w, h) gfx.draw(24, 0, 0, w, h, Color(24, 25, 29, 252)) end
    end
    local entry = box.entry
    local group, index = 1, 1
    local items, hits = {}, {}
    local function filter()
        local query = string.lower(string.Trim(box.value))
        items = {}
        index = 1
        for k, item in ipairs(group == 1 and entries or root.optics.settings) do
            if item[1]:lower():find(query, 1, true) then
                items[#items + 1] = { text = item[1], id = k }
                if #items == 4 then break end
            end
        end
        for k = 1, 4 do
            hits[k]:SetVisible(items[k] ~= nil)
        end
        list:SetSize(list:GetWide(), 62 + math.max(1, #items) * 35 + 6)
    end
    function box:Dismiss()
        if root.activeSearch == self then root.activeSearch = nil end
        self.suggesting = false
        self.dismissed = true
        entry:KillFocus()
        list:SetMouseInputEnabled(false)
    end
    local function pick(k)
        local result = items[k]
        if not result or not box.suggesting then return end
        box:Dismiss()
        if group == 2 then
            root:Optics(result.text)
        else
            root:Jump(result.id)
        end
    end
    local inset = docked and 8 or 0
    local tabs = ui.tabs(list, {
        x = inset,
        y = 3,
        w = width - inset * 2,
        h = 51,
        items = { "Components", "Optics" },
        onChange = function(_, k)
            group = k
            filter()
            entry:RequestFocus()
        end,
        onReselect = function() entry:RequestFocus() end,
    })
    for k = 1, 4 do
        local item = ui.panel(list, { x = inset, y = 58 + (k - 1) * 35, w = width - inset * 2, h = 34 })
        function item:Paint(bw, bh)
            local result = items[k]
            if not result then return end
            if self:IsHovered() or index == k then gfx.draw(15, 0, 0, bw, bh, Color(255, 255, 255, 22)) end
            ui.icon(group == 1 and "layers" or "settings", 20, bh * 0.5, 16, dim)
            label(result.text, 16, 38, bh * 0.5, white, 0)
            ui.icon("arrow_right", bw - 21, bh * 0.5, 16, dim)
        end
        function item:DoClick() pick(k) end
        hits[k] = item
    end
    function list:PaintOver(w, h)
        if #items == 0 then label("No matches", 15, w * 0.5, 75, dim) end
    end
    function box:OnChange() filter() end
    function entry:OnEnter() pick(index) end
    local oldKey = entry.OnKeyCodePressed
    function entry:OnKeyCodePressed(key)
        if key == KEY_ESCAPE then
            box:Dismiss()
            root.searchEscape = true
        elseif (key == KEY_UP or key == KEY_DOWN) and #items > 0 then
            index = (index - 1 + (key == KEY_UP and -1 or 1)) % #items + 1
        elseif oldKey then
            oldKey(self, key)
        end
    end
    function box:Think()
        local focused = entry:HasFocus()
        local inside = tabs.down or box.down
        for k = 1, 4 do
            inside = inside or hits[k].down
        end
        if focused and input.IsMouseDown(MOUSE_LEFT) and not inside then
            local mx, my = box:CursorPos()
            local lx, ly = list:CursorPos()
            local over = mx >= 0 and mx < box:GetWide() and my >= 0 and my < box:GetTall()
            if
                not over and (not list:IsVisible() or lx < 0 or ly < 0 or lx >= list:GetWide() or ly >= list:GetTall())
            then
                self:Dismiss()
                focused = false
            end
        end
        if not focused then self.dismissed = false end
        local active = not self.dismissed and (focused or self.suggesting and inside) or false
        if active and not self.suggesting then
            root.activeSearch = self
            filter()
        elseif not active and root.activeSearch == self then
            root.activeSearch = nil
        end
        self.suggesting = active
        local t = math.Clamp(ui.spring(self, "suggestions", active and 1 or 0, active and 26 or 34, 1, 0), 0, 1)
        if docked then
            self.expansion = t
            local bw = math.Round(Lerp(t, 59, width + 8))
            if self:GetWide() ~= bw then
                self:SetSize(bw, 65)
                self:SetPos(x + width + 4 - bw, 23)
            end
        end
        if t < 0.008 and not active then
            list:SetVisible(false)
            if docked and self.value ~= "" then self:SetValue("", true) end
            return
        end
        list:SetVisible(true)
        list:SetMouseInputEnabled(active)
        list:SetAlpha(math.Round(255 * t))
        local lw = list:GetWide()
        local lx = list:GetPos()
        list:SetPos(lx, math.Round(y - 12 * (1 - t)))
        if tabs:GetWide() ~= lw - inset * 2 then
            tabs:SetWide(lw - inset * 2)
            for k = 1, 4 do
                hits[k]:SetWide(lw - inset * 2)
            end
        end
    end
    return list
end

local PANEL = {}

function PANEL:Example(options)
    self.component = self.item.component or self.item.id
    self.options = options
    self.example = ui[self.component](self, options)
    return self.example
end

function PANEL:Caption(str, dy)
    local text = ui.panel(self, { x = 0, y = self.centerY + dy - 12, w = self:GetWide(), h = 24 })
    text:SetMouseInputEnabled(false)
    text.text = str
    function text:Paint(tw, th) label(self.text, 15, tw * 0.5, th * 0.5, dim) end
    return text
end

function PANEL:ResetButton(text, dy, fn)
    local b = ui.panel(self, { x = self.centerX - 82, y = self.centerY + dy - 15, w = 164, h = 30, onClick = fn })
    b.text = text
    function b:Paint(bw, bh) label(self.text, 14, bw * 0.5, bh * 0.5, self:IsHovered() and white or dim) end
    return b
end

local builders = {}
local examples = {}
libNyx.ui.examples = examples

function examples.playIcon(button, x, y)
    x = x - (button.value and 38 or 31)
    if button.value then
        gfx.draw(1, x - 5, y - 7, 4, 14, white)
        gfx.draw(1, x + 2, y - 7, 4, 14, white)
        return
    end
    draw.NoTexture()
    surface.SetDrawColor(white)
    surface.DrawPoly({ { x = x - 4, y = y - 7 }, { x = x + 7, y = y }, { x = x - 4, y = y + 7 } })
end

function examples.togglePlay(button)
    button.value = not button.value
    button.text = button.value and "Pause" or "Play"
end

function builders.button(p, x, y)
    p:Example({
        x = x - 86,
        y = y - 44,
        w = 172,
        h = 88,
        text = "Play",
        size = 22,
        offset = 12,
        tint = 0.018,
        icon = examples.playIcon,
        onClick = examples.togglePlay,
    })
end

function examples.submit(button, done)
    timer.Simple(button.options.successColor and 1.05 or 1.4, function() done(true) end)
end

function builders.actionButton(p, x, y, left, wide)
    local w = p:GetWide()
    local pay = p.item.id == "sweep"
    local price = pay and p:Caption("$48.00", -97)
    local bw = math.min(w - 18, pay and 228 or 298)
    local restart
    local b = p:Example({
        x = x - bw * 0.5,
        y = y - (pay and 36 or 54),
        w = bw,
        sweep = p.root,
        palette = pay and 2 or 1,
        icon = pay and "arrow_up" or "arrow_right",
        text = pay and "Pay now" or "Deploy to production",
        successColor = pay and green or nil,
        pending = pay and "Paying" or "Deploying",
        success = pay and "Paid" or "Deployed",
        onAction = examples.submit,
        onSuccess = function()
            if price then
                price.text = "Paid"
                restart.text = "Back to the order"
            end
        end,
    })
    restart = p:ResetButton(pay and "Two tickets, Friday at 20:00" or "Start over", pay and 47 or 43, function()
        b:Reset()
        if price then
            price.text = "$48.00"
            restart.text = "Two tickets, Friday at 20:00"
        end
    end)
    restart:SetSize(228, 30)
    restart:SetPos(x - 114, y + (pay and 32 or 28))
    if price then
        price:SetPos(0, y - 135)
        price:SetSize(w, 72)
        function price:Paint() label(self.text, 44, x, 36) end
        p.related[1] = ui.tabs(p, {
            x = left,
            y = y + 84,
            w = wide,
            h = 54,
            value = 3,
            size = 13,
            items = { "Colour", "Ocean", "Green", "Dusk", "Mono" },
            onChange = function(self, k) b.palette = k - 1 end,
        })
    end
end

builders.sweep = builders.actionButton

function builders.tabs(p, x, y, left, wide)
    local values = { 8.4, 52.1, 214, "2,480" }
    local ranges = { "Day", "Week", "Month", "Year" }
    local counter = ui.counter(p, { x = x - 140, y = y - 108, h = 80, size = 60, value = 52.1, unit = "km" })
    local info = p:Caption("Distance this week", 1)
    p:Example({
        x = left,
        y = y + 25,
        w = wide,
        h = 58,
        dispersion = 0.48,
        items = ranges,
        value = 2,
        onChange = function(self, k)
            counter:SetValue(values[k])
            info.text = "Distance this " .. ranges[k]:lower()
        end,
    })
end

function builders.badge(p, _, y, left, wide)
    p.back = function(px, py)
        gfx.drawOutlined(24, px + p.left + 8, py + y - 62, p.wide - 16, 124, Color(255, 255, 255, 58), 1.3)
        label(os.date("%B"), 22, px + p.left + 30, py + y - 27, white, 0)
        label("Sliders, switches and checkboxes,", 15, px + p.left + 30, py + y + 9, dim, 0)
        label("now in liquid glass.", 15, px + p.left + 30, py + y + 30, dim, 0)
    end
    p:Example({
        x = left + wide - 76,
        y = y - 76,
        w = 76,
        text = "New",
        color = Color(235, 86, 17),
        tint = 0.8,
        shine = 1.4,
    })
end

function builders.slideToConfirm(p, _, y, left, wide)
    local alarm = ui.panel(p, { x = left, y = y - 165, w = wide, h = 106 })
    alarm:SetMouseInputEnabled(false)
    alarm.offset = 0
    function alarm:Paint(aw)
        ui.icon("alarm_clock", aw * 0.5 - 81, 14, 18, dim)
        label(self.stopped and "Alarm stopped" or "Time to wake up", 17, aw * 0.5 + 7, 14)
        label(os.date("%H:%M", os.time() + self.offset), 68, aw * 0.5, 66)
    end
    local slide = p:Example({
        x = left - 10,
        y = y + 39,
        w = wide + 20,
        h = 116,
        text = "Slide to stop",
        success = "Stopped",
        color = Color(50, 145, 255),
        fill = false,
        mirror = true,
        pendingTime = 0,
        refraction = 30,
        resetAfter = 2.6,
        onConfirm = function() alarm.stopped = true end,
        onReset = function() alarm.stopped = false end,
    })
    slide:SetZPos(1)
    p.related[1] = alarm
    p.related[2] = ui.button(p, {
        x = left - 11,
        y = y - 52,
        w = wide + 22,
        h = 98,
        text = "Snooze",
        size = 20,
        color = orange,
        onClick = function()
            alarm.offset, alarm.stopped = alarm.offset + 300, false
            slide:Reset()
        end,
    })
    slide.reflect = p.related[2]
    slide.reflect.reflector = true
end

function examples.weather()
    label("Istanbul", 16, 18, 24, white, TEXT_ALIGN_LEFT)
    label("16°", 52, 16, 58, white, TEXT_ALIGN_LEFT)
    label("Cloudy", 16, 18, 124, white, TEXT_ALIGN_LEFT)
    label("H:19°  L:15°", 14, 18, 145, white, TEXT_ALIGN_LEFT)
end

function builders.card(p, x, y)
    local w = p:GetWide()
    p.back = function(px, py) backdrop(px + 20, py + y - 85, w - 40, 170) end
    p:Example({
        x = x - 84,
        y = y - 84,
        w = 168,
        h = 168,
        radius = 26,
        tint = 0.46,
        color = black,
        refraction = 24,
        dispersion = 0.22,
        frost = 0.83,
        blur = 4,
        depth = 0.62,
        shine = 1.24,
        paint = examples.weather,
    })
end

function builders.rangeSlider(p, _, y, left, wide)
    local slider = p:Example({ x = left + 20, y = y - 7, w = wide - 40, value = 40 })
    p.back = function(px, py)
        ui.icon("moon", px + p.left + 12, py + y + 17, 18, dim)
        ui.icon("sun", px + p.left + p.wide - 12, py + y + 17, 18, dim)
        label("Brightness", 16, px + p.left + 12, py + y - 23, white, 0)
        label(tostring(slider.value), 16, px + p.left + p.wide - 12, py + y - 23, dim, TEXT_ALIGN_RIGHT)
    end
end

function builders.switch(p, _, y, left, wide)
    p:Example({
        x = left + 6,
        y = y - 30,
        w = wide - 12,
        value = true,
        text = "Notifications",
        description = "Banners and sounds",
    })
end

function builders.checkbox(p, _, y, left, wide)
    p:Example({ x = left + 15, y = y - 49, w = wide - 30, value = true, text = "Remember this device" })
    p.related[1] = ui.checkbox(p, { x = left + 15, y = y + 3, w = wide - 30, circle = true, text = "Circle" })
end

function builders.select(p, x, y)
    p:Caption("Delivery", -42)
    p:Example({
        x = x - 122,
        y = y - 22,
        w = 244,
        placeholder = "Choose a speed",
        items = {
            { text = "Standard" },
            { text = "Express" },
            { text = "Same day" },
            { text = "Pickup", disabled = true, hint = "Closed" },
        },
    })
end

function builders.buttonGroup(p, x, y, left, wide)
    local log = p:Caption("Message actions", 90)
    local items = {
        { text = "Back", icon = "arrow-left", color = Color(23, 23, 23) },
        { text = "Archive", icon = "archive", solid = true },
        { text = "Report", icon = "flag", join = true },
        { text = "Snooze", icon = "clock", color = Color(5, 6, 9), tint = 0.55 },
        {
            text = "",
            icon = "ellipsis",
            solid = true,
            menu = {
                { text = "Copy", icon = "copy" },
                { text = "Share", icon = "share_2" },
                { text = "Delete", danger = true, icon = "trash_2" },
            },
        },
    }
    p:Example({
        x = left,
        y = y - 69,
        w = wide,
        grouped = true,
        items = items,
        onSelect = function(_, k) log.text = items[k].text end,
        onMenuSelect = function(_, _, item) log.text = item.text end,
    })
    p.related[1] = ui.buttonGroup(p, {
        x = x - 112,
        y = y + 3,
        w = 224,
        color = white,
        items = {
            { icon = "align_left", text = "Left" },
            { icon = "align_center", text = "Centre" },
            { icon = "align_right", text = "Right" },
        },
        onSelect = function(self, k) log.text = ({ "Left", "Centre", "Right" })[k] end,
    })
end

function builders.dropdownMenu(p, x, y)
    local log = p:Caption("Pick an action", 58)
    p:Example({
        x = x - 65,
        y = y - 32,
        w = 130,
        text = "Options",
        items = {
            { text = "Rename", icon = "pencil", hint = "Ctrl R" },
            { text = "Duplicate", icon = "copy", hint = "Ctrl D" },
            { text = "Share", icon = "share_2", hint = "Ctrl Shift S" },
            { text = "Delete", icon = "trash_2", danger = true },
        },
        onSelect = function(self, k) log.text = ({ "Renamed", "Duplicated", "Shared", "Deleted" })[k] end,
    })
end

function builders.popover(p, x, y)
    local log = p:Caption("No reminder set", 58)
    p:Example({
        x = x - 84,
        y = y - 32,
        w = 168,
        text = "Remind me",
        title = "Remind me",
        description = "We will send one notification, then",
        second = "leave you alone.",
        items = {
            { text = "In an hour", icon = "alarm_clock" },
            { text = "Tonight at 8", icon = "moon" },
            { text = "Tomorrow morning", icon = "sunrise" },
        },
        onSelect = function(self, k, item) log.text = item.text end,
    })
end

function builders.menu(p, x, y)
    local log = p:Caption("Pick an action", 58)
    p:Example({
        x = x - 65,
        y = y - 32,
        w = 130,
        text = "Actions",
        items = {
            { text = "Duplicate layer", hint = "Ctrl D" },
            { text = "Copy optics", hint = "Ctrl C" },
            { text = "Delete", danger = true },
        },
        onSelect = function(self, k) log.text = ({ "Duplicated", "Copied optics", "Deleted" })[k] end,
    })
end

function builders.search(p, _, y, left, wide)
    local box = p:Example({ x = left, y = y - 125, w = wide, placeholder = "Search" })
    p.related[1] = searchResults(p.root, box, p, left + 12, y - 60, wide - 24)
end

function builders.input(p, _, y, left, wide)
    local hint = p:Caption("Email", -92)
    local subscribe
    local field = p:Example({
        x = left,
        y = y - 72,
        w = wide,
        placeholder = "you@example.com",
        leading = "mail",
        onChange = function(self, value)
            hint.text = (value == "" or value:find(".", 1, true)) and "Email" or "Include a domain dot"
        end,
        onEnter = function(self, value)
            if IsValid(subscribe) then subscribe.flash = RealTime() end
            hint.text = value:match("^[^%s@]+@[^%s@]+%.[^%s@]+$") and "Valid address" or "Check the address"
        end,
    })
    subscribe = ui.button(
        p,
        {
            x = left - 7,
            y = y + 6,
            w = wide + 14,
            text = "Subscribe",
            color = blue,
            onClick = function() field.entry:OnEnter() end,
        }
    )
    p.related[1] = subscribe
end

function examples.rename(button)
    ui.dialog(button, {
        title = "Rename board",
        description = "This name only appears in the demo.",
        value = button.text,
        onSave = function(anchor, value) anchor.text = utf8.sub(value, 1, 20) end,
    })
end

function builders.dialog(p, x, y)
    p:Example({
        x = x - 125,
        y = y - 32,
        w = 250,
        text = "Spring launch",
        onClick = examples.rename,
    })
end

function builders.accordion(p, _, y, left, wide)
    p:Example({
        x = left,
        y = y - 172,
        w = wide,
        h = 344,
        value = 1,
        tiles = true,
        items = {
            { text = "Refraction", body = "The rim bends the image", second = "towards the centre of the lens." },
            { text = "Dispersion", body = "Red and blue take slightly", second = "different paths through glass." },
            { text = "Frost", body = "Blur softens the background", second = "while the label stays sharp." },
            { text = "Depth", body = "The curved surface magnifies", second = "the image below the glass." },
            { text = "Reflection", body = "Light catches the edge", second = "as the lens moves." },
        },
    })
end

local news = {
    { "Event created", "Friday, June 12 at 10:00" },
    { "Message sent", "To the design team" },
    { "Board updated", "Spring launch" },
    { "Reminder set", "Tomorrow at 9:00" },
}

function examples.bell(_, x, y)
    ui.icon("bell", x - 32, y, 17)
end

function examples.notify(button)
    local count = button.count or 0
    local item = news[count % #news + 1]
    button.count = count + 1
    ui.toast(button.host or button:GetParent(), {
        title = item[1],
        description = item[2],
        rippleSpeed = button.options.rippleSpeed,
        action = "Undo",
        onAction = function()
            if IsValid(button) then button.count = math.max(button.count - 1, 0) end
        end,
    })
end

function builders.toast(p, x, y)
    local button = p:Example({
        x = x - 78,
        y = y - 32,
        w = 156,
        text = "Notify",
        offset = 13,
        icon = examples.bell,
        onClick = examples.notify,
    })
    button.host = p.root
end

function builders.dateReel(p, _, y, left, wide)
    local info = p:Caption("", 80)
    local reel = p:Example({
        x = left,
        y = y - 87,
        w = wide,
        minuteStep = 5,
        onChange = function(self, v) info.text = v:gsub("T", "   ") end,
    })
    info.text = reel.value:gsub("T", "   ")
end

function builders.carousel(p, x, y)
    local w, h = p:GetSize()
    local items = {
        {
            "Refraction",
            "Real-time backdrop sampling",
            Color(246, 237, 220),
            Color(224, 56, 62),
            Color(234, 220, 194),
        },
        { "Dispersion", "A subtle RGB edge prism", Color(181, 48, 47), Color(255, 141, 40), Color(158, 40, 40) },
        {
            "Cohesion",
            "Droplets merge and pinch off",
            Color(207, 229, 238),
            Color(48, 209, 88),
            Color(185, 213, 225),
        },
        { "Springs", "Interruptible gesture physics", Color(38, 38, 42), Color(191, 90, 242), Color(27, 27, 29) },
        { "Light", "A rim that catches the page", Color(244, 213, 141), Color(10, 132, 255), Color(232, 194, 110) },
    }
    local cw, ch = math.min(544, w - 20), math.min(438, h - (p.detail and 156 or 106))
    p:Example({
        x = x - cw * 0.5,
        y = p.detail and 68 or y - ch * 0.5,
        w = cw,
        h = ch,
        items = items,
        loop = true,
        picture = true,
        background = tile,
    })
end

function builders.colorPicker(p, x, y)
    p:Example({ x = x - 113, y = y - 38, w = 226, h = 76, value = Color(242, 81, 91) })
end

function builders.scrollArea(p, _, y, left, wide)
    local h = p:GetTall()
    local items = {
        { title = "Morning pages", text = "Write for ten minutes before breakfast." },
        { title = "Weekend plans", text = "Meet at the old station at 10." },
        { title = "Market list", text = "Basil, tomatoes and fresh bread." },
        { title = "Studio visit", text = "Bring the film camera and a spare roll." },
        { title = "Reading list", text = "Return the two books by Friday." },
        { title = "A quiet corner", text = "Try the table by the window." },
        { title = "Garden", text = "Move the herbs into bigger pots." },
        { title = "Dinner for six", text = "Make the dough the night before." },
        { title = "Train tickets", text = "Save both passes to the phone." },
        { title = "Photo walk", text = "Check the light on the river at dusk." },
        { title = "Desk setup", text = "Route the cables behind the shelf." },
        { title = "Ideas for May", text = "A small show of night photographs." },
        { title = "Sunday brunch", text = "Ask Lina for her pancake recipe." },
        { title = "Kitchen shelf", text = "Measure the gap above the sink." },
        { title = "New playlist", text = "Start with the live piano recording." },
        { title = "Cycling route", text = "Cross the canal at the footbridge." },
        { title = "Sketchbook", text = "Try ink and a single accent colour." },
        { title = "Workshop", text = "Print twelve copies of the outline." },
        { title = "Packing list", text = "Rain jacket, charger and headphones." },
        { title = "Coffee beans", text = "Start with a slightly coarser grind." },
        { title = "Letter to Sam", text = "Include the postcard from Lisbon." },
        { title = "Balcony", text = "Water the lemon tree after sunset." },
        { title = "Design review", text = "Check the compact layout first." },
        { title = "Next week", text = "Leave Wednesday afternoon open." },
    }
    local height = math.min(398, h - (p.detail and 156 or 122))
    p:Example({
        x = left,
        y = p.detail and 68 or y - math.floor(height * 0.5),
        w = wide,
        h = height,
        title = "Notes",
        items = items,
    })
end

function builders.stepper(p, x, y)
    p:Caption("Quantity", -59)
    p:Example({ x = x - 102, y = y - 29, w = 204, h = 58, min = 1, max = 99, value = 3, spectrum = 0.42 })
end

function examples.advance(bar)
    if not bar.options.indeterminate then bar:SetValue(bar.value >= 100 and 0 or bar.value + 20) end
end

function builders.progress(p, _, y, left, wide)
    p:Example({
        x = left,
        y = y - 32,
        w = wide,
        h = 64,
        text = "Uploading",
        value = 40,
        spectrum = 0.85,
        onClick = examples.advance,
    })
end

function builders.liquidText(p, x, y)
    local w, h = p:GetSize()
    local height = math.min(436, h - (p.detail and 156 or 136))
    local width = math.min(w - 36, math.Round(height * 350 / 436))
    local options = {
        x = math.floor(x - width * 0.5),
        y = p.detail and 68 or y - math.floor(height * 0.5),
        w = width,
        h = height,
        radius = 26,
    }
    if p.item.id == "liquidText" then
        options.caption, options.reference, options.fit = "we call it", "simple", 0.74
        options.words = { "clean", "simple", "pure", "libnyx" }
        options.interval, options.duration, options.deform = 4, 1.12, 1
        options.font, options.cycleFonts = "libNyx.clock.1", false
        options.fonts = { "libNyx.clock.1", "libNyx.clock.2", "libNyx.clock.3", "libNyx.clock.4" }
        options.images =
            { "libnyx/libnyx_text_1.png", "libnyx/libnyx_text_3.png", "libnyx/libnyx_text_2.png", "libnyx/libnyx_text_4.png" }
    end
    p:Example(options)
end

builders.ripple = builders.liquidText

function PANEL:Build(root, item)
    local w, h = self:GetSize()
    local x, y = math.floor(w * 0.5), math.floor((h - 96) * 0.5)
    local wide = math.min(344, w - 32)
    self.root, self.item = root, item
    self.centerX, self.centerY = x, y
    self.wide, self.left = wide, math.floor(x - wide * 0.5)
    self.related = {}
    builders[item.id](self, x, y, self.left, wide)
    if not self.detail then return end
    self.startWidth = self.example:GetWide()
    self.baseWidth = wide
    for _, child in ipairs(self.related) do
        child.widthOffset = child:GetWide() - self.startWidth
    end
end

function PANEL:ResizeExample(width)
    self.wide = self.baseWidth + width - self.startWidth
    self.left = math.Round(self.centerX - self.wide * 0.5)
    local pos = self.item.id == "badge" and self.left + self.wide - width or math.Round(self.centerX - width * 0.5)
    self.example:SetWide(width)
    self.example:SetPos(pos, self.options.y)
    for _, child in ipairs(self.related) do
        local size = width + child.widthOffset
        child:SetWide(size)
        child:SetX(math.Round(self.centerX - size * 0.5))
    end
end

local copyState = {}

function copyState.scrollArea(args, control)
    args.h, args.collapsed = control.expandedHeight, control.collapsed
end

function copyState.colorPicker(args, control)
    args.value, args.colors, args.swatches = control.value, control.colors, control.swatches
    args.index = control.index
end

function copyState.actionButton(args, control)
    args.sweep, args.palette, args.resetAfter = true, control.palette or args.palette, 2
end

copyState.sweep = copyState.actionButton

local function encode(v)
    if isfunction(v) then
        for name, handler in pairs(examples) do
            if handler == v then return "libNyx.ui.examples." .. name end
        end
        return
    end
    if type(v) == "string" then return string.format("%q", v) end
    if type(v) ~= "table" then return tostring(v) end
    if IsColor(v) then return string.format("Color(%d, %d, %d, %d)", v.r, v.g, v.b, v.a) end
    local list, keys = {}, {}
    for j, item in ipairs(v) do
        list[j] = encode(item)
    end
    for key in pairs(v) do
        if type(key) == "string" then keys[#keys + 1] = key end
    end
    table.sort(keys)
    for _, key in ipairs(keys) do
        list[#list + 1] = key .. " = " .. encode(v[key])
    end
    return "{" .. table.concat(list, ", ") .. "}"
end

function PANEL:CopyExample()
    local item, id = self.item, self.item.id
    local control, opt = self.example, self.options
    local args = { x = 0, y = 0, w = control:GetWide(), h = control:GetTall() }
    for key, value in pairs(opt) do
        if key ~= "sweep" and key ~= "background" and args[key] == nil then args[key] = value end
    end
    if item.ripple then args.rippleSpeed = opt.rippleSpeed or ui.rippleSpeed end
    if item.copyValue then args.value = control.value end
    if copyState[id] then copyState[id](args, control) end
    local lines, keys = { "local ui = libNyx.ui.glass", "local component = ui." .. self.component .. "(parent, {" }, {}
    for key in pairs(args) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    for _, key in ipairs(keys) do
        if key == "items" then
            lines[#lines + 1] = "    items = {"
            for _, item in ipairs(args.items) do
                lines[#lines + 1] = "        " .. encode(item) .. ","
            end
            lines[#lines + 1] = "    },"
        else
            local value = encode(args[key])
            if value then lines[#lines + 1] = "    " .. key .. " = " .. value .. "," end
        end
    end
    lines[#lines + 1] = "})"
    if self.opacity < 255 then lines[#lines + 1] = "component:SetAlpha(" .. self.opacity .. ")" end
    SetClipboardText(table.concat(lines, "\n"))
end

vgui.Register("libNyxExample", PANEL, "DPanel")

return entries, backdrop, searchResults

local gfx = libNyx.graphics
local ui = { tempo = 1, rippleSpeed = 1 }
libNyx.ui.glass = ui

local white, dim = Color(250, 250, 251), Color(158, 159, 165)
local blue = Color(10, 108, 255)
local ink, track = Color(21, 22, 26), Color(42, 43, 47)
local clamp, abs, floor, min, max = math.Clamp, math.abs, math.floor, math.min, math.max
local fonts = {}
local systemFace = system.IsWindows() and "Segoe UI" or "Selawik"

function libNyx.ui.font(size)
    if fonts[size] then return fonts[size] end
    local name = "libNyx." .. size
    surface.CreateFont(name, {
        font = size >= 32 and "Geist" or size >= 17 and "Geist SemiBold" or systemFace,
        size = math.Round(size * 1.27),
        weight = size >= 32 and 700 or size >= 17 and 600 or 400,
        extended = true,
        antialias = true,
    })
    fonts[size] = name
    return name
end

for size = 11, 32 do libNyx.ui.font(size) end
for size = 36, 96, 4 do libNyx.ui.font(size) end

for _, size in ipairs({ 16, 20 }) do
    local name = "libNyx.r4.body." .. size
    surface.CreateFont(
        name,
        {
            font = systemFace,
            size = math.Round(size * 1.31),
            weight = size == 20 and 400 or 600,
            extended = true,
            antialias = true,
        }
    )
    fonts["body" .. size] = name
end
local icons = {}
function ui.icon(name, x, y, size, c, h)
    local mat = icons[name]
    if not mat then
        local key = name == "nyx" and "logo" or name:gsub("-", "_")
        mat = Material("libnyx/libnyx_" .. key .. ".png", "smooth mips")
        icons[name] = mat
    end
    surface.SetMaterial(mat)
    surface.SetDrawColor(c or white)
    surface.DrawTexturedRect(math.Round(x - size * 0.5), math.Round(y - (h or size) * 0.5), size, h or size)
end
ui.fonts = fonts
ui.white, ui.dim, ui.blue = white, dim, blue
ui.ink, ui.track = ink, track

function ui.setTempo(speed)
    ui.quick = speed == "quick"
    ui.tempo = ui.quick and 1.45 or clamp(tonumber(speed) or 1, 0.25, 3)
end

function ui.spring(p, key, target, omega, zeta, initial, elapsed)
    local s = p.motion[key]
    if not s then
        s = { x = initial or target, v = 0 }
        p.motion[key] = s
    end
    local frame = FrameNumber()
    if (not elapsed and s.frame == frame) or (s.x == target and s.v == 0) then return s.x, s.v end
    s.frame = frame
    local dt = elapsed or min(RealFrameTime(), 0.064) * ui.tempo
    local d = s.x - target
    if zeta >= 0.9995 then
        local b = s.v + omega * d
        local e = math.exp(-omega * dt)
        s.x, s.v = target + (d + b * dt) * e, (s.v - omega * b * dt) * e
    else
        local wd = omega * math.sqrt(1 - zeta * zeta)
        local b = (s.v + zeta * omega * d) / wd
        local e = math.exp(-zeta * omega * dt)
        local co, si = math.cos(wd * dt), math.sin(wd * dt)
        local x = (d * co + b * si) * e
        s.x, s.v = target + x, e * wd * (b * co - d * si) - zeta * omega * x
    end
    if abs(s.x - target) < 0.0005 and abs(s.v) < 0.005 then
        s.x, s.v = target, 0
    end
    return s.x, s.v
end

function ui.label(str, size, x, y, color, align)
    return draw.SimpleText(str, libNyx.ui.font(size), x, y, color or white, align or TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

function ui.line(x, y, u, v, width, color)
    local dx, dy = u - x, v - y
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 0.1 then return end
    surface.SetDrawColor(color or white)
    draw.NoTexture()
    surface.DrawTexturedRectRotated((x + u) * 0.5, (y + v) * 0.5, len + 0.5, width, -math.deg(math.atan2(dy, dx)))
end

function ui.check(x, y, t, color)
    if t <= 0 then return end
    local c = color or white
    ui.icon("check", x, y, math.Round(14 + 9 * t), ColorAlpha(c, c.a * clamp(t, 0, 1)))
end

function ui.layer(x, y, w, h, opt)
    opt = opt or {}
    local glass = gfx.liquid(x, y, w, h)
        :Rad(opt.radius or h * 0.5)
        :Shape(gfx.SHAPE_CIRCLE)
        :Tint(opt.color or white)
        :TintStrength(opt.tint or 0.08)
        :Alpha(opt.alpha or 1)
        :Refraction(opt.refraction or 19)
        :Depth(opt.depth or 0.65)
        :Dispersion(opt.dispersion or 0.2)
        :GlassBlur(opt.frost or 0.22, opt.blur or 1.5)
        :Shimmer(opt.shine or 1)
        :LightAngle(opt.angle or -2.356)
        :Saturation(opt.saturation or 1.12)
        :EdgeSmooth(opt.edge or 1.2)
        :Speed(opt.speed or 1)
    if opt.outline then glass:Outline(opt.outline) end
    if opt.cursorX then glass:CursorUV(opt.cursorX, opt.cursorY, opt.reach or 72, opt.pull or 0.003, 1.8) end
    glass:Draw()
    if opt.spectrum and opt.spectrum > 0 then
        local r = min(w * 0.5, h * 0.5, opt.radius or h * 0.5)
        gfx.effect("aurora", x, y, w, h, w, h, r, opt.spectrum * (opt.alpha or 1), 0, 0, RealTime(), 0)
    end
end

function ui.spinner(x, y, color, size)
    local angle = RealTime() * 320
    gfx.circle(x, y, size or 18)
        :Color(color or white)
        :Outline(size and 3 or 2)
        :Rotation(angle)
        :StartAngle(0)
        :EndAngle(275)
        :Draw()
end

function ui.lens(x, y, w, h, t, color, radius, unit, refraction, flash)
    t = clamp(t, 0, 1)
    if unit then
        if t == 0 then
            gfx.draw(h * 0.5, x, y, w, h, color or white, gfx.SHAPE_CIRCLE)
            return
        end
        local bend = Lerp(t, 6, refraction or 37) * (0.06 + 0.94 * t) * unit
        gfx.liquid(x, y, w, h)
            :Rad(h * 0.5)
            :Shape(gfx.SHAPE_CIRCLE)
            :Tint(color or white)
            :TintStrength(1 - t)
            :Shimmer(0.04 + 0.96 * t)
            :GlassBlur(refraction and 0 or 1 - t * 0.91, refraction and 0 or (4 - 1.8 * t) * unit)
            :Depth(refraction and 0.75 * t or t)
            :Dispersion(0.12 * t)
            :Refraction(refraction and -bend or bend)
            :Draw()
        return
    end
    local g = gfx.liquid(x, y, w, h)
        :Rad(radius or h * 0.5)
        :Shape(gfx.SHAPE_CIRCLE)
        :Tint(color or white)
        :TintStrength(1 - 0.91 * t)
        :Shimmer(0.26 + 0.95 * t)
        :GlassBlur(0.18 * t, 1.1)
        :Depth(t)
        :Dispersion(0.19 * t)
        :Refraction(t * (refraction or min(25, h * 0.42)))
    if flash and flash > 0.001 then g:Shimmer(0.26 + 0.95 * t + flash * 1.14):CursorUV(0.35, 0.2, h * flash, 0, 1.4) end
    g:Draw()
end

function ui.smooth(a, b, x)
    local f = clamp((x - a) / (b - a), 0, 1)
    return f * f * (3 - 2 * f)
end

local smooth = ui.smooth

function ui.stretchFrame(p, width, height, span, length, gap, count, scale)
    if p.phase == 1 and not p.closing then return end
    local dt = min(RealFrameTime(), 0.064) * ui.tempo * (scale or 1)
    local picker = count == 0
    local duration = picker and 0.6 or 0.52
    local t = clamp((p.phase or 0) + dt / (p.closing and -duration * 0.88 or duration), 0, 1)
    p.phase = t
    if p.closing and t == 0 then return true end
    local f = smooth(0, 1, t)
    local small = 1 - smooth(2, 2.4, width / height)
    local edge = height * 0.5
    local extra = max(0, gap - 12)
    local b = smooth(0, 0.31, t) * (1 - smooth(0.39, 0.86, t))
    local spread = smooth(0, 0.95, t)
    local shift = extra * smooth(0.18, 1, t)
    local near = edge - 6 + (gap - extra + 6) * smooth(0.22, 0.92, t) - 7 * b + shift
    local far = edge - 4 + (gap - extra + length + 4) * f + shift
    local hold = b * smooth(0, 0.24, t)
    p.progress, p.pull, p.small = f, b, small
    p.sag, p.squeeze, p.swell = 4 * hold, -1.7 * hold, 1.3 * hold
    p.span = Lerp(spread, width * ((picker or p.groupIndex) and 0.45 or 0.72), span)
    p.length = max(far - near, 1)
    p.center = (near + far) * 0.5
    p.radius = min(24 + min(p.span, p.length) * b * 0.28, p.span * 0.5, p.length * 0.5)
    p.bridge = max(Lerp(small, 52, 22) * b, 0.05)
    p.neck = max(width * Lerp(b, 0.18, 0.43), small * height * Lerp(b, 0.6, 1.05))
    p.out = smooth(0.48, 0.88, t)
    p.reveal = (count * 0.06 + 0.22) * smooth(0.46, 0.97, t)
end

local wallpaperCache = {}
function ui.getWallpaper(path)
    if not path then return end
    local image = wallpaperCache[path]
    if image then return image end
    local material = Material(path, "smooth mips")
    if material:IsError() then return end
    image = {
        texture = material:GetTexture("$basetexture"),
        aspect = material:GetInt("$realwidth") / material:GetInt("$realheight"),
    }
    wallpaperCache[path] = image
    return image
end

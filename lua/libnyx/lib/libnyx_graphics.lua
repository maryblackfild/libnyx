-- don't touch this unless you know what you're doing.

local gfx = {
    NO_TL = 1,
    NO_TR = 2,
    NO_BL = 4,
    NO_BR = 8,
    SHAPE_CIRCLE = 16,
    SHAPE_FIGMA = 32,
    SHAPE_IOS = 64,
    BLUR = 128,
    MANUAL_COLOR = 256,
    LIQUID_STATE_IDLE = 0,
    LIQUID_STATE_HOVER = 1,
    LIQUID_STATE_PRESSED = 2,
    LIQUID_STATE_DISABLED = 3,
}

local white, black = Color(255, 255, 255), Color(0, 0, 0)
local shapes = { [gfx.SHAPE_CIRCLE] = 2, [gfx.SHAPE_FIGMA] = 2.2, [gfx.SHAPE_IOS] = 4 }
local defaultShape = gfx.SHAPE_FIGMA
local bgrx8888 = 16
local soft = GetRenderTargetEx(
    "libnyx_soft",
    ScrW(),
    ScrH(),
    RT_SIZE_FULL_FRAME_BUFFER,
    MATERIAL_RT_DEPTH_NONE,
    bit.bor(4, 8),
    0,
    bgrx8888
)

gfx.shadersReady = file.Exists("shaders/fxc/libnyx_vertex_vs30.vcs", "GAME")

local matrices, values = {}, {}
local fields = {
    "$c0_x",
    "$c0_y",
    "$c0_z",
    "$c0_w",
    "$c1_x",
    "$c1_y",
    "$c1_z",
    "$c1_w",
    "$c2_x",
    "$c2_y",
    "$c2_z",
    "$c2_w",
    "$c3_x",
    "$c3_y",
    "$c3_z",
    "$c3_w",
}

local function material(name, shader, base, extra)
    local mat = CreateMaterial("libnyx_" .. name, "screenspace_general", {
        ["$pixshader"] = shader,
        ["$vertexshader"] = "libnyx_vertex_vs30",
        ["$basetexture"] = base or "",
        ["$texture1"] = "_rt_FullFrameFB",
        ["$texture2"] = extra or "",
        ["$ignorez"] = "1",
        ["$vertexcolor"] = "1",
        ["$vertextransform"] = "1",
        ["$copyalpha"] = "0",
        ["$alpha_blend_color_overlay"] = "0",
        ["$alpha_blend"] = "1",
        ["$linearwrite"] = "1",
        ["$linearread_basetexture"] = "1",
        ["$linearread_texture1"] = "1",
        ["$linearread_texture2"] = "1",
    })
    if mat:IsError() or not file.Exists("shaders/fxc/" .. shader .. ".vcs", "GAME") then gfx.shadersReady = false end
    values[mat] = {}
    return mat
end

local rounded = material("rounded", "libnyx_rounded_ps30")
local textured = material("textured", "libnyx_rounded_ps30", "vgui/white")
local blurred = material("blur", "libnyx_rounded_blur_ps30", soft:GetName())
local shadow = material("shadow", "libnyx_shadows_ps30")
local shadowBlur = material("shadow_blur", "libnyx_shadows_blur_ps30", soft:GetName())
local liquid = material("glass", "libnyx_glass_ps30")
local droplet = material("droplet", "libnyx_droplet_ps30")
local gaussian = material("gaussian", "libnyx_gaussian_ps30")
local effects = {
    aurora = material("aurora", "libnyx_aurora_ps30"),
    lens = material("lens", "libnyx_thumb_ps30"),
    sweep = material("wave", "libnyx_pulse_ps30", nil, "_rt_FullFrameFB"),
    progressive = material("progressive", "libnyx_progressive_ps30", nil, "_rt_FullFrameFB1"),
    grid = material("grid", "libnyx_grid_ps30"),
    picker = material("picker", "libnyx_picker_ps30"),
    shimmer = material("shimmer", "libnyx_shimmer_ps30"),
    motion = material("motion", "libnyx_motion_ps30"),
    track = material("track", "libnyx_track_ps30"),
    mirror = material("mirror", "libnyx_reflection_ps30"),
    membrane = material("membrane", "libnyx_membrane_ps30"),
    popup = material("popup", "libnyx_popup_ps30"),
}
local function constants(mat, first, ...)
    local cache = values[mat]
    for i = 1, select("#", ...) do
        local slot = first + i - 1
        local value = select(i, ...)
        if cache[slot] ~= value then
            mat:SetFloat(fields[slot], value)
            cache[slot] = value
        end
    end
end

local quad = { {}, {}, {}, {} }
local function rect(x, y, w, h, pad)
    local l, t = math.floor(x) - pad, math.floor(y) - pad
    local r, b = math.ceil(x + w) + pad, math.ceil(y + h) + pad
    local u, v, s, q = (l - x) / w, (t - y) / h, (r - x) / w, (b - y) / h
    quad[1].x, quad[1].y, quad[1].u, quad[1].v = l, t, u, v
    quad[2].x, quad[2].y, quad[2].u, quad[2].v = r, t, s, v
    quad[3].x, quad[3].y, quad[3].u, quad[3].v = r, b, s, q
    quad[4].x, quad[4].y, quad[4].u, quad[4].v = l, b, u, q
    surface.DrawPoly(quad)
end

local frame, softRadius = -1, nil

function gfx.invalidateFb() frame = -1 end

function gfx.ensureFb(force)
    local now = FrameNumber()
    if not force and frame == now then return end
    render.UpdateScreenEffectTexture()
    frame, softRadius = now, nil
end

local function blur(radius)
    softRadius = nil
    render.CopyRenderTargetToTexture(soft)
    render.PushRenderTarget(soft)
    render.BlurRenderTarget(soft, radius, radius, 2)
    render.PopRenderTarget()
end

local horizontal
local function glassBlur(s, radius)
    if radius == softRadius then return end
    if not horizontal then
        horizontal = GetRenderTargetEx("libnyx_horizontal", ScrW(), ScrH(), RT_SIZE_FULL_FRAME_BUFFER,
            MATERIAL_RT_DEPTH_NONE, bit.bor(4, 8), 0, bgrx8888)
    end
    local x, y, w, h = 0, 0, ScrW(), ScrH()
    local scoped = IsValid(s.blurPanel)
    if scoped then
        local left, top = s.blurPanel:LocalToScreen(s.x, s.y)
        local pad = math.ceil(math.abs(s.strength) * 2 + math.abs(s.pull) + 20)
        x, y = math.max(0, math.floor(left) - pad), math.max(0, math.floor(top) - pad)
        w, h = math.min(w, math.ceil(left + s.w) + pad) - x, math.min(h, math.ceil(top + s.h) + pad) - y
        if w <= 0 or h <= 0 then return end
    end
    local variance = (radius * radius - 4) * 0.24
    local sum = 1
    for i = 1, 11, 2 do
        local a = math.exp(-0.5 * i * i / variance)
        local b = math.exp(-0.5 * (i + 1) ^ 2 / variance)
        local weight = a + b
        constants(gaussian, i + 4, i + (weight > 0 and b / weight or 0), weight)
        sum = sum + weight * 2
    end
    render.PushFilterMin(TEXFILTER.LINEAR)
    render.PushFilterMag(TEXFILTER.LINEAR)
    local input = render.GetScreenEffectTexture(0)
    for pass = 1, 2 do
        local target = pass == 1 and horizontal or soft
        gaussian:SetTexture("$texture1", input)
        constants(gaussian, 1, 2 - pass, pass - 1, 1 / sum)
        render.PushRenderTarget(target, x, y, w, h)
        render.SetMaterial(gaussian)
        render.DrawScreenQuad()
        render.PopRenderTarget()
        input = target
    end
    render.PopFilterMag()
    render.PopFilterMin()
    softRadius = not scoped and radius or nil
end

function gfx.effect(name, x, y, w, h, ...)
    local mat = effects[name]
    if not mat or w <= 0 or h <= 0 then return end
    if mat == effects.sweep or mat == effects.shimmer or mat == effects.motion or mat == effects.popup then
        gfx.ensureFb(true)
    end
    constants(mat, 1, ...)
    surface.SetDrawColor(255, 255, 255, 255)
    surface.SetMaterial(mat)
    rect(x, y, w, h, 0)
end

function gfx.edges(panel, w, h, vertical, depth, first, last, warp, softness, tint, background, fade)
    if not IsValid(panel) or math.min(w, h) < 2 or first + last <= 0 then return end
    local span = vertical and h or w
    depth = math.min(math.floor(depth + 0.5), math.floor(span * 0.5))
    if depth < 1 then return end
    local x, y = panel:LocalToScreen(0, 0)
    local l, t = math.max(0, x), math.max(0, y)
    local r, b = math.min(ScrW(), x + w), math.min(ScrH(), y + h)
    if r <= l or b <= t then return end
    local dx, dy = vertical and 0 or 1, vertical and 1 or 0
    local bw, bh = vertical and w or depth, vertical and depth or h
    local color = IsColor(background) and background or black
    local mat = effects.progressive
    constants(mat, 1, l + 0.5, t + 0.5, r - 0.5, b - 0.5)
    for pass = 1, 2 do
        gfx.ensureFb(true)
        surface.SetDrawColor(255, 255, 255, 255)
        local cross = pass == 1
        for side = 0, 1 do
            local strength = side == 0 and first or last
            if strength > 0 then
                local sign = 1 - 2 * side
                local start = side * (span - depth)
                local reach = math.min(depth * 0.41, warp * strength)
                constants(
                    mat,
                    5,
                    sign * dx,
                    sign * dy,
                    not cross and fade and math.min(1, strength * fade) or 0,
                    cross and 0.082 * strength or 0,
                    cross and dy or dx,
                    cross and dx or dy,
                    math.min(16, softness * strength),
                    cross and reach or 0,
                    color.r / 255,
                    color.g / 255,
                    color.b / 255,
                    cross and 0 or math.min(1, (tint or 0) * strength)
                )
                surface.SetMaterial(mat)
                rect(dx * start, dy * start, bw, bh, 0)
            end
        end
    end
end

local history
function gfx.snapshot()
    if not history then
        history = GetRenderTargetEx(
            "libnyx_history",
            ScrW(),
            ScrH(),
            RT_SIZE_FULL_FRAME_BUFFER,
            MATERIAL_RT_DEPTH_NONE,
            bit.bor(4, 8),
            0,
            IMAGE_FORMAT_BGRA8888
        )
        effects.sweep:SetTexture("$texture2", history)
    end
    render.CopyRenderTargetToTexture(history)
end

function gfx.sweep(x, y, w, h, cx, cy, radius, amplitude, width, gravity, phase, kind, sx, sy, corner, reveal, glow, rgb)
    render.PushFilterMin(TEXFILTER.LINEAR)
    render.PushFilterMag(TEXFILTER.LINEAR)
    gfx.effect("sweep", x, y, w, h,
        cx, cy, radius, amplitude,
        width or 90, gravity or 0, phase or 0, kind or 0,
        sx or x, sy or y, w, h,
        corner or 0, reveal and history and 1 or 0, glow or 1, rgb or 0
    )
    render.PopFilterMag()
    render.PopFilterMin()
end

local rampRenderTarget
function gfx.getSharedRampTexture()
    if not rampRenderTarget then
        rampRenderTarget = GetRenderTargetEx(
            "libnyx_ramp",
            256,
            1,
            RT_SIZE_LITERAL,
            MATERIAL_RT_DEPTH_NONE,
            bit.bor(4, 8),
            0,
            IMAGE_FORMAT_BGRA8888
        )
    end
    return rampRenderTarget
end

function gfx.updateSharedRampTexture(colA, colB)
    gfx.getSharedRampTexture()
    if not colA or not colB then return end

    render.PushRenderTarget(rampRenderTarget)
    render.Clear(0, 0, 0, 0, true, true)
    cam.Start2D()
    local w = rampRenderTarget:Width()
    for x = 0, w - 1 do
        local t = x / (w - 1)
        local r = Lerp(t, colA.r or 255, colB.r or 255)
        local g = Lerp(t, colA.g or 255, colB.g or 255)
        local b = Lerp(t, colA.b or 255, colB.b or 255)
        local a = Lerp(t, colA.a or 255, colB.a or 255)
        surface.SetDrawColor(r, g, b, a)
        surface.DrawRect(x, 0, 1, 1)
    end
    cam.End2D()
    render.PopRenderTarget()
end

local shapeMeta = {
    tl = 0,
    tr = 0,
    bl = 0,
    br = 0,
    outline = -1,
    rotation = 0,
    startAngle = 0,
    endAngle = 360,
    cursorX = -4096,
    cursorY = -4096,
    reach = 0,
    pull = 0,
    falloff = 1.6,
    strength = 12,
    speed = 1,
    saturation = 1.12,
    alpha = 1,
    state = 0,
    red = 1,
    green = 1,
    blue = 1,
    tint = 0.075,
    shine = 1,
    frost = 0.22,
    radius = 1.5,
    light = -2.35619449,
    depth = 0.38,
    dispersion = 0.12,
    smoothness = 1.2,
}
shapeMeta.__index = shapeMeta

function gfx.rect(x, y, w, h) return setmetatable({ x = x, y = y, w = w, h = h, shape = defaultShape }, shapeMeta) end

function gfx.circle(x, y, diameter)
    local r = diameter * 0.5
    return gfx.rect(x - r, y - r, diameter, diameter):Rad(r):Shape(gfx.SHAPE_CIRCLE)
end

function gfx.liquid(x, y, w, h)
    return setmetatable({ x = x, y = y, w = w, h = h, shape = defaultShape, glass = true }, shapeMeta)
end

function shapeMeta:Rad(r)
    self.tl, self.tr, self.bl, self.br = r, r, r, r
    return self
end

function shapeMeta:Radii(tl, tr, bl, br)
    self.tl, self.tr, self.bl, self.br = tl or 0, tr or 0, bl or 0, br or 0
    return self
end

function shapeMeta:Color(c, g, b, a)
    self.color = type(c) == "number" and Color(c, g or 255, b or 255, a or 255) or c
    return self
end

function shapeMeta:Shape(shape)
    self.shape = shape
    return self
end

function shapeMeta:Material(mat)
    self.texture = mat:GetTexture("$basetexture")
    return self
end

function shapeMeta:Texture(texture)
    self.texture = texture
    return self
end

function shapeMeta:Flags(flags)
    self.flags = flags
    return self
end

function shapeMeta:Outline(size)
    self.outline = size or 1
    return self
end

function shapeMeta:Blur(amount)
    if self.glass then return self:GlassBlur(1, amount or 4.5) end
    self.blur = math.max(0, amount or 1)
    return self
end

function shapeMeta:Shadow(spread, intensity)
    self.spread, self.intensity = spread or 30, intensity
    return self
end

function shapeMeta:Clip(panel)
    self.clip = panel
    return self
end

function shapeMeta:Rotation(angle)
    self.rotation = math.rad(angle or 0)
    return self
end

function shapeMeta:StartAngle(angle)
    self.startAngle = angle or 0
    return self
end

function shapeMeta:EndAngle(angle)
    self.endAngle = angle or 360
    return self
end

function shapeMeta:GradientNone()
    self.mode, self.ramp = 0, nil
    return self
end

function shapeMeta:GradientTiling(mode)
    self.tiling = mode
    return self
end

function shapeMeta:GradientLinear(x, y, angle, scale)
    self.mode, self.cx, self.cy, self.angle = 1, x, y, math.rad(angle or 0)
    self.scaleX, self.scaleY = scale, nil
    return self
end

function shapeMeta:GradientRadial(x, y, sx, sy)
    self.mode, self.cx, self.cy = 2, x, y
    self.scaleX, self.scaleY = sx, sy or sx
    return self
end

function shapeMeta:GradientConic(x, y, angle)
    self.mode, self.cx, self.cy, self.angle = 3, x, y, math.rad(angle or 0)
    return self
end

function shapeMeta:GradientTexture(texture)
    self.ramp = texture
    return self
end

local states = { hover = 1, focus = 1, focused = 1, pressed = 2, down = 2, disabled = 3 }

function shapeMeta:State(state)
    self.state = type(state) == "string" and (states[string.lower(state)] or 0) or math.Clamp(state or 0, 0, 3)
    return self
end

function shapeMeta:Refraction(px)
    self.strength = math.Clamp(px or 0, -16, 128)
    return self
end

function shapeMeta:Strength(value)
    self.strength = math.Clamp((value or 0) * 1000, 0, 128)
    return self
end

function shapeMeta:Speed(value)
    self.speed = value
    return self
end

function shapeMeta:Saturation(value)
    self.saturation = value
    return self
end

function shapeMeta:Tint(r, g, b)
    if IsColor(r) then
        r, g, b = r.r, r.g, r.b
    end
    self.red, self.green, self.blue = (r or 255) / 255, (g or 255) / 255, (b or 255) / 255
    return self
end

function shapeMeta:TintStrength(value)
    self.tint = math.Clamp(value or 0, 0, 1)
    return self
end

function shapeMeta:Shimmer(value)
    self.shine = math.max(0, value or 0)
    return self
end

function shapeMeta:Alpha(value)
    self.alpha = math.Clamp(value or 0, 0, 1)
    return self
end

function shapeMeta:GlassBlur(strength, radius, panel)
    self.blurPanel = panel
    self.frost, self.radius = math.Clamp(strength or 0, 0, 1), math.Clamp(radius or self.radius, 0, 16)
    return self
end

function shapeMeta:LightAngle(angle)
    self.light = angle
    return self
end

function shapeMeta:Dispersion(value)
    self.dispersion = math.Clamp(value or 0, 0, 1)
    return self
end

function shapeMeta:Depth(value)
    self.depth = math.Clamp(value or 0, 0, 1)
    return self
end
shapeMeta.Thickness = shapeMeta.Depth

function shapeMeta:EdgeSmooth(px)
    self.smoothness = math.max(px or 0, 0)
    return self
end

function shapeMeta:Droplet(width, x, y, radius, bridge)
    self.cursorX, self.cursorY = x, y
    self.reach, self.pull, self.falloff = -math.max(0.01, radius), math.Clamp(width, 1, self.w), math.max(0.01, bridge or 1)
    return self
end

function shapeMeta:Cursor(x, y, radius, strength, softness)
    self.cursorX, self.cursorY = (x or -4096) - self.x, (y or -4096) - self.y
    self.reach = math.max(radius or 0, 0)
    self.pull = math.Clamp((strength or 0) * 1000, 0, 64)
    self.falloff = math.max(softness or 1.6, 0.05)
    return self
end

function shapeMeta:CursorUV(u, v, radius, strength, softness)
    return self:Cursor(self.x + (u or -16) * self.w, self.y + (v or -16) * self.h, radius, strength, softness)
end

function shapeMeta:CursorOff()
    self.reach, self.pull = 0, 0
    return self
end

local cursors, cursorCount = {}, 0

function gfx.clearLiquidCursorState(key)
    if not cursors[key] then return end
    cursors[key] = nil
    cursorCount = cursorCount - 1
end

function shapeMeta:CursorSmooth(key, active, x, y, radius, strength, softness, enter, exit, follow)
    key = key or (self.x .. ":" .. self.y .. ":" .. self.w .. ":" .. self.h)
    local state = cursors[key]
    if not state then
        if cursorCount >= 256 then
            cursors, cursorCount = {}, 0
        end
        state = { blend = 0, x = x or self.x + self.w * 0.5, y = y or self.y + self.h * 0.5 }
        cursors[key], cursorCount = state, cursorCount + 1
    end
    local on = active and (radius or 0) > 0 and (strength or 0) > 0
    local dt = FrameTime()
    local t = math.min(dt * (follow or 24), 1)
    state.blend = Lerp(math.min(dt * (on and (enter or 20) or (exit or 14)), 1), state.blend, on and 1 or 0)
    state.x, state.y = Lerp(t, state.x, x or state.x), Lerp(t, state.y, y or state.y)
    if state.blend <= 0.001 then return self:CursorOff() end
    return self:Cursor(state.x, state.y, radius, (strength or 0) * state.blend, softness)
end

local function glassParams(s, mat)
    gfx.ensureFb()
    local frost, radius = s.frost, s.radius
    if s.flags and bit.band(s.flags, gfx.BLUR) ~= 0 and rawget(s, "frost") == nil then frost, radius = 1, 4.5 end
    local source = render.GetScreenEffectTexture(0)
    if radius > 2 then
        glassBlur(s, radius)
        source = soft
    end
    if values[mat].source ~= source then
        mat:SetTexture("$texture1", source)
        values[mat].source = source
    end
    local softness = math.min(radius * 0.5, 1)
    local tint = s.tint + (1 - s.tint) * frost * frost * 0.11
    local color = tint > 0 and s.tint / tint or 0
    local disabled = s.state == gfx.LIQUID_STATE_DISABLED
    local boost = disabled and 0 or s.state
    constants(
        mat,
        1,
        s.dispersion,
        RealTime() * s.speed,
        s.strength * (1 + boost * 0.1),
        s.alpha * (disabled and 0.52 or 1),
        math.min(2.5, s.shine * (1 + boost * 0.22)),
        disabled and 0.3 or s.saturation,
        tint,
        math.cos(s.light),
        Lerp(color, 1, s.red),
        Lerp(color, 1, s.green),
        Lerp(color, 1, s.blue),
        math.sin(s.light),
        0.48 * softness + 0.52 * frost,
        1.4,
        s.smoothness,
        s.depth
    )
end

local function prepare(s, mat, w, h, pad)
    local flags = s.flags or 0
    local shape = shapes[bit.band(flags, 112)] or shapes[s.shape] or shapes[defaultShape]
    local tl, tr, bl, br = math.max(0, s.tl), math.max(0, s.tr), math.max(0, s.bl), math.max(0, s.br)
    if bit.band(flags, 15) ~= 0 then
        if bit.band(flags, 1) ~= 0 then tl = 0 end
        if bit.band(flags, 2) ~= 0 then tr = 0 end
        if bit.band(flags, 4) ~= 0 then bl = 0 end
        if bit.band(flags, 8) ~= 0 then br = 0 end
    end
    local mx, my, mz, pull, falloff = 0, 0, 1, 0, 0
    if mat == liquid or mat == droplet then
        glassParams(s, mat)
        mx, my, mz, pull, falloff = s.cursorX, s.cursorY, s.reach, s.pull, s.falloff
    elseif mat == rounded or mat == textured then
        if mat == textured then
            mat:SetTexture("$basetexture", s.texture)
            mx = 1
        end
        if s.ramp then mat:SetTexture("$texture2", s.ramp) end
        if s.mode and s.mode > 0 then
            constants(
                mat,
                5,
                s.cx or 0.5,
                s.cy or 0.5,
                s.angle or 0,
                s.mode,
                s.scaleX or w,
                s.scaleY or h,
                s.ramp and 1 or 0,
                s.tiling or 0
            )
        elseif values[mat][8] ~= 0 then
            constants(mat, 8, 0)
        end
    elseif pad > 0 then
        tl, tr, bl, br = tl + pad, tr + pad, bl + pad, br + pad
        my = s.intensity or pad * 0.6
    end
    local scale = math.max(1, math.max(tl + tr, bl + br) / w, math.max(tl + bl, tr + br) / h)
    local matrix = matrices[mat]
    if not matrix then
        matrix = Matrix()
        matrices[mat] = matrix
    end
    matrix:SetUnpacked(
        bl / scale,
        w,
        s.outline,
        s.endAngle,
        br / scale,
        h,
        my,
        s.rotation,
        tr / scale,
        shape,
        mz,
        pull,
        tl / scale,
        mx,
        s.startAngle,
        falloff
    )
    mat:SetMatrix("$viewprojmat", matrix)
    surface.SetMaterial(mat)
end

function shapeMeta:GetMaterial()
    local mat = self.texture and textured or rounded
    if self.glass then mat = self.reach < 0 and droplet or liquid end
    prepare(self, mat, self.w, self.h, 0)
    return mat
end

function shapeMeta:Draw()
    local x, y, w, h = self.x, self.y, self.w, self.h
    local color = self.color or white
    if w <= 0 or h <= 0 or self.alpha <= 0 or color.a == 0 or self.startAngle == self.endAngle then return end
    if self.clip and not IsValid(self.clip) then return end
    local flags = self.flags or 0
    local manual = bit.band(flags, gfx.MANUAL_COLOR) ~= 0
    local amount = not self.glass and (self.blur or (bit.band(flags, gfx.BLUR) ~= 0 and 1))
    local previous
    if self.spread or self.clip then previous = DisableClipping(true) end
    if self.clip then
        local left, top = self.clip:LocalToScreen(0, 0)
        render.SetScissorRect(left, top, left + self.clip:GetWide(), top + self.clip:GetTall(), true)
    end
    if self.spread then
        local n = self.spread
        local sw, sh = w + 2 * n, h + 2 * n
        if amount then
            blur(math.min(16, amount * 4.5))
            prepare(self, shadowBlur, sw, sh, 2 * n)
            surface.SetDrawColor(255, 255, 255, 255)
            rect(x - n, y - n, sw, sh, 0)
        end
        prepare(self, shadow, sw, sh, 2 * n)
        if self.glass then
            surface.SetDrawColor(0, 0, 0, color.a * self.alpha * 0.48)
        elseif not manual then
            surface.SetDrawColor(color.r, color.g, color.b, color.a)
        end
        surface.DrawTexturedRectUV(x - n, y - n, sw, sh, -0.015625, -0.015625, 1.015625, 1.015625)
    end
    if self.glass then
        prepare(self, self.reach < 0 and droplet or liquid, w, h, 0)
        if not manual then surface.SetDrawColor(color.r, color.g, color.b, color.a) end
        rect(x, y, w, h, 1)
    elseif not self.spread then
        if amount then
            blur(math.min(16, amount * 4.5))
            prepare(self, blurred, w, h, 0)
            surface.SetDrawColor(255, 255, 255, 255)
            rect(x, y, w, h, 0)
        else
            self:GetMaterial()
            if not manual then surface.SetDrawColor(color.r, color.g, color.b, color.a) end
            if
                not self.texture
                and (
                    self.shape == gfx.SHAPE_CIRCLE
                    or bit.band(flags, 16) ~= 0
                    or x % 1 ~= 0
                    or y % 1 ~= 0
                    or w % 1 ~= 0
                    or h % 1 ~= 0
                )
            then
                rect(x, y, w, h, 0)
            else
                surface.DrawTexturedRectUV(x, y, w, h, -0.015625, -0.015625, 1.015625, 1.015625)
            end
        end
    end
    if self.clip then render.SetScissorRect(0, 0, 0, 0, false) end
    if previous ~= nil then DisableClipping(previous) end
end

local immediate = gfx.rect(0, 0, 0, 0)

local function drawRounded(x, y, w, h, col, flags, tl, tr, bl, br, texture, thickness, spread, intensity)
    if w <= 0 or h <= 0 or col and col.a == 0 then return end
    immediate.x, immediate.y, immediate.w, immediate.h = x, y, w, h
    immediate.tl, immediate.tr, immediate.bl, immediate.br = tl or 0, tr or 0, bl or 0, br or 0
    immediate.color, immediate.texture, immediate.outline = col, texture, thickness or -1
    immediate.shape, immediate.flags = defaultShape, flags or 0
    immediate.spread, immediate.intensity = spread, intensity
    immediate:Draw()
end

function gfx.drawBlur(x, y, w, h, flags, tl, tr, bl, br, thickness)
    drawRounded(x, y, w, h, white, bit.bor(flags or 0, gfx.BLUR), tl, tr, bl, br, nil, thickness)
end

function gfx.drawShadowsEx(x, y, w, h, col, flags, tl, tr, bl, br, spread, intensity, thickness)
    drawRounded(x, y, w, h, col or black, flags, tl, tr, bl, br, nil, thickness, spread or 30, intensity)
end

function gfx.draw(r, x, y, w, h, col, flags) return drawRounded(x, y, w, h, col, flags, r, r, r, r) end

function gfx.drawOutlined(r, x, y, w, h, col, thickness, flags)
    return drawRounded(x, y, w, h, col, flags, r, r, r, r, nil, thickness or 1)
end

function gfx.drawTexture(r, x, y, w, h, col, texture, flags)
    return drawRounded(x, y, w, h, col, flags, r, r, r, r, texture)
end

function gfx.drawMaterial(r, x, y, w, h, col, mat, flags)
    local tex = mat:GetTexture("$basetexture")
    if tex then return gfx.drawTexture(r, x, y, w, h, col, tex, flags) end
end

function gfx.drawCircle(x, y, r, col, flags)
    return gfx.draw(r / 2, x - r / 2, y - r / 2, r, r, col, bit.bor(flags or 0, gfx.SHAPE_CIRCLE))
end

function gfx.drawCircleOutlined(x, y, r, col, thickness, flags)
    return gfx.drawOutlined(r / 2, x - r / 2, y - r / 2, r, r, col, thickness, bit.bor(flags or 0, gfx.SHAPE_CIRCLE))
end

function gfx.drawCircleTexture(x, y, r, col, texture, flags)
    return gfx.drawTexture(r / 2, x - r / 2, y - r / 2, r, r, col, texture, bit.bor(flags or 0, gfx.SHAPE_CIRCLE))
end

function gfx.drawCircleMaterial(x, y, r, col, mat, flags)
    return gfx.drawMaterial(r / 2, x - r / 2, y - r / 2, r, r, col, mat, bit.bor(flags or 0, gfx.SHAPE_CIRCLE))
end

function gfx.drawShadows(r, x, y, w, h, col, spread, intensity, flags)
    return gfx.drawShadowsEx(x, y, w, h, col, flags, r, r, r, r, spread, intensity)
end

function gfx.drawShadowsOutlined(r, x, y, w, h, col, thickness, spread, intensity, flags)
    return gfx.drawShadowsEx(x, y, w, h, col, flags, r, r, r, r, spread, intensity, thickness or 1)
end

function gfx.setFlag(flags, flag, bool)
    flag = gfx[flag] or flag
    if tobool(bool) then
        return bit.bor(flags, flag)
    else
        return bit.band(flags, bit.bnot(flag))
    end
end

function gfx.setDefaultShape(shape) defaultShape = shapes[shape] and shape or gfx.SHAPE_FIGMA end

local wallpaper = material("wallpaper", "libnyx_wallpaper_ps30", nil, "vgui/white")
local glyph = material("glyph_blur", "libnyx_glyph_blur_ps30")
local textGlass = material("glass_text", "libnyx_glass_text_ps30", "vgui/white", "vgui/white")

local frontTexture, backTexture
function gfx.wallpaper(p, w, h, front, back, radius, blend, wave, energy, pull, time, origin)
    if w <= 0 or h <= 0 then return end
    local width = math.min(w, h) * 0.22
    if front.texture ~= frontTexture then
        wallpaper:SetTexture("$texture1", front.texture)
        frontTexture = front.texture
    end
    if back.texture ~= backTexture then
        wallpaper:SetTexture("$texture2", back.texture)
        backTexture = back.texture
    end
    constants(
        wallpaper,
        1,
        w * 0.5,
        origin or h * 0.5,
        wave or 0,
        energy or 0,
        width,
        pull or 0,
        time or 0,
        w / h / front.aspect,
        0,
        0,
        w,
        h,
        math.min(radius, w * 0.5, h * 0.5),
        wave and 1 or -blend,
        0,
        w / h / back.aspect
    )
    surface.SetDrawColor(255, 255, 255, 255)
    surface.SetMaterial(wallpaper)
    rect(0, 0, w, h, 0)
end

local maskW, maskH = 512, 256
local function maskTarget(name)
    return GetRenderTargetEx(
        "libnyx_mask_" .. name,
        maskW,
        maskH,
        RT_SIZE_LITERAL,
        MATERIAL_RT_DEPTH_NONE,
        bit.bor(4, 8),
        0,
        bgrx8888
    )
end

local buffers = { maskTarget("a"), maskTarget("b") }
local free = { maskTarget(1), maskTarget(2) }
local allocated = #free

function gfx.releaseGlyph(field)
    if field then free[#free + 1] = field.texture end
end

function gfx.glyph(p, text, font, paintMask)
    local w, h = maskW, maskH
    local scale = 1
    if not paintMask then
        surface.SetFont(font)
        w, h = surface.GetTextSize(text)
        scale = math.min(1, (maskW - 24) / math.max(1, w), (maskH - 16) / math.max(1, h))
    end
    render.PushRenderTarget(buffers[1])
    render.Clear(0, 0, 0, 255, false, false)
    cam.Start2D()
    if scale < 1 then
        local m = Matrix()
        m:SetUnpacked(
            scale,
            0,
            0,
            maskW * (1 - scale) * 0.5,
            0,
            scale,
            0,
            maskH * (1 - scale) * 0.5,
            0,
            0,
            1,
            0,
            0,
            0,
            0,
            1
        )
        cam.PushModelMatrix(m)
    end
    local ok, err = true
    if paintMask then
        ok, err = pcall(paintMask, p, w, h)
    else
        draw.SimpleText(text, font, maskW * 0.5, maskH * 0.5, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    if scale < 1 then cam.PopModelMatrix() end
    cam.End2D()
    render.PopRenderTarget()
    if not ok then error(err, 0) end

    local result = table.remove(free)
    if not result then
        allocated = allocated + 1
        result = maskTarget(allocated)
    end
    local input = buffers[1]
    for step = 1, 2 do
        local target = step == 2 and result or buffers[2]
        glyph:SetTexture("$texture1", input)
        constants(glyph, 1, step == 1 and 1 / maskW or 0, step == 2 and 1 / maskH or 0)
        render.PushRenderTarget(target)
        cam.Start2D()
        surface.SetDrawColor(255, 255, 255, 255)
        surface.SetMaterial(glyph)
        rect(0, 0, maskW, maskH, 0)
        cam.End2D()
        render.PopRenderTarget()
        input = target
    end
    return { texture = result, w = math.max(1, w * scale), h = math.max(1, h * scale), scale = scale }
end

local firstMask, lastMask
function gfx.glassText(p, w, h, a, b, t, opt)
    local x, y = p:LocalToScreen(0, 0)
    local progress = t
    t = t * t * (3 - 2 * t)
    local tw, th = Lerp(t, a.w, b.w), Lerp(t, a.h, b.h)
    local width = Lerp(t, a.reference or a.w, b.reference or b.w)
    local scale = math.min(w * (opt.fit or 1) / width, h / th)
    if not opt.fit then scale = math.min(scale, 1 / Lerp(t, a.scale, b.scale)) end
    local deform = opt.deform == false and 0 or math.Clamp(tonumber(opt.deform) or 1, 0, 1)
    local center = math.Clamp(h * (opt.center or 0.5), th * scale * 0.5, h - th * scale * 0.5)
    gfx.ensureFb(true)
    if a.texture ~= firstMask then
        textGlass:SetTexture("$basetexture", a.texture)
        firstMask = a.texture
    end
    if b.texture ~= lastMask then
        textGlass:SetTexture("$texture2", b.texture)
        lastMask = b.texture
    end
    constants(
        textGlass,
        1,
        4 / maskW,
        4 / maskH,
        progress,
        deform,
        opt.refraction or 15,
        opt.dispersion or 0.055,
        opt.tint or 0.405,
        opt.shine or 1,
        x,
        y,
        w,
        h,
        scale,
        a.w / tw,
        b.w / tw
    )
    surface.SetDrawColor(255, 255, 255, 255)
    surface.SetMaterial(textGlass)
    rect((w - maskW * scale) * 0.5, center - maskH * scale * 0.5, maskW * scale, maskH * scale, 0)
end

local mask = {}
libNyx.ui.draw = mask

function mask.beginMask(x, y, w, h, options)
    render.ClearStencil()
    render.SetStencilEnable(true)
    render.SetStencilWriteMask(255)
    render.SetStencilTestMask(255)
    render.SetStencilReferenceValue(1)
    render.SetStencilCompareFunction(STENCIL_ALWAYS)
    render.SetStencilPassOperation(STENCIL_REPLACE)
    render.SetStencilFailOperation(STENCIL_KEEP)
    render.SetStencilZFailOperation(STENCIL_KEEP)
    render.OverrideColorWriteEnable(true, false)
    render.OverrideAlphaWriteEnable(true, false)
    gfx.draw(options and options.radius or 12, x, y, w, h, white, options and options.shape or 0)
    render.OverrideAlphaWriteEnable(false, false)
    render.OverrideColorWriteEnable(false, false)
    render.SetStencilCompareFunction(STENCIL_EQUAL)
    render.SetStencilPassOperation(STENCIL_KEEP)
end

function mask.endMask() render.SetStencilEnable(false) end

libNyx.graphics = gfx

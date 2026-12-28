libNyx = libNyx or {}
libNyx.version = "2.0.5"

local components = {
    "panel",
    "card",
    "button",
    "action_button",
    "tabs",
    "counter",
    "badge",
    "slide_to_confirm",
    "range_slider",
    "switch",
    "checkbox",
    "button_group",
    "input",
    "date_reel",
    "carousel",
    "scroll_area",
    "accordion",
    "color_picker",
    "liquid_text",
    "ripple",
    "stepper",
    "progress",
    "search",
    "scroll_panel",
    "select",
    "dropdown_menu",
    "menu",
    "popover",
    "popup",
    "dialog",
    "toast",
    "sweep",
}

local modules = {
    "libnyx/lib/libnyx_graphics.lua",
    "libnyx/lib/libnyx_liquidglass.lua",
}
for _, name in ipairs(components) do
    modules[#modules + 1] = "libnyx/lib/libnyx_components/" .. name .. ".lua"
end
modules[#modules + 1] = "libnyx/lib/libnyx_glass_demo.lua"

if SERVER then
    AddCSLuaFile()
    AddCSLuaFile("libnyx/lib/libnyx_examples.lua")
    for _, path in ipairs(modules) do
        AddCSLuaFile(path)
    end
    for _, name in ipairs(file.Find("shaders/fxc/libnyx_*.vcs", "GAME")) do
        resource.AddSingleFile("shaders/fxc/" .. name)
    end
    for _, name in ipairs(file.Find("resource/fonts/Manrope-*.ttf", "GAME")) do
        resource.AddSingleFile("resource/fonts/" .. name)
    end
    for _, name in ipairs(file.Find("resource/fonts/nyx_*.ttf", "GAME")) do
        resource.AddSingleFile("resource/fonts/" .. name)
    end
    for _, name in ipairs(file.Find("materials/libnyx/libnyx_*.png", "GAME")) do
        resource.AddSingleFile("materials/libnyx/" .. name)
    end
    return
end

local start = SysTime()
libNyx.ui = libNyx.ui or {}

for _, path in ipairs(modules) do
    include(path)
end

print(string.format("[libNyx2] - Successfully loaded %d components in %.2f ms.", #components, (SysTime() - start) * 1000))
if libNyx.graphics.shadersReady then print("[libNyx2] - Shaders ready.") end

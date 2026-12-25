<p align="center">
  <img src="assets/glass.gif" width="100%" alt="libNyx 2. A switch, brightness slider and tabs move between two action buttons as they complete.">
</p>

<h1 align="center">libNyx 2 for Garry’s Mod</h1>

<p align="center">
  Liquid glass controls for Derma. Try 28 examples in game, tune the details and copy the GLua.
</p>

<p align="center">
  <a href="#install">Install</a> &nbsp;&nbsp;&nbsp;
  <a href="#the-component-browser">Component browser</a> &nbsp;&nbsp;&nbsp;
  <a href="#a-working-example">Working example</a> &nbsp;&nbsp;&nbsp;
  <a href="#components">Components</a> &nbsp;&nbsp;&nbsp;
  <a href="https://t.me/nyxteam_gmod">Telegram</a>
</p>

## Install

1. Extract the addon into `garrysmod/addons/`. Check that the loader is at `garrysmod/addons/_libnyx/lua/autorun/libnyx.lua`.
2. Keep `materials/`, `resource/` and `shaders/` alongside `lua/`. Restart the game or server after installing the addon.
3. Join a game and run **`libnyx_liquid`** in the client console.

The loader registers the panels automatically. On a server it also sends the client Lua files and adds the bundled resources to the download list.

## The component browser

Open **Components** and try a control directly on its card. Click the **arrow** in the lower right to open the full preview. The **sliders** icon opens Settings.

<p align="center">
  <img src="assets/settings.gif" width="100%" alt="The Slide to Confirm preview changes width and opacity before the thumb slides across to stop the alarm.">
</p>

For **Slide to Confirm**, lower **Threshold** and drag the thumb again. Notice how much earlier the action completes. Use **Reset** to return to the original settings.

Click the **copy** icon. Paste the snippet into your client-side Lua where you build the menu. Replace `parent` with the panel that should contain the control. The snippet creates one component at `(0, 0)`. Adjust `x` and `y` or dock it to fit your layout.

## A working example

Save this as `lua/autorun/client/nyx_capacity.lua` in your own addon. Run `nyx_capacity` in the client console. The stepper changes the number of occupied slots, and the bar follows it.

```lua
concommand.Add("nyx_capacity", function()
    local ui = libNyx.ui.glass
    local frame = vgui.Create("DFrame")
    frame:SetTitle("Party size")
    frame:SetSize(360, 202)
    frame:Center()
    frame:MakePopup()

    local slots = ui.progress(frame, {
        x = 24,
        y = 44,
        w = 312,
        h = 52,
        text = "Capacity",
        max = 8,
        value = 3,
    })

    ui.stepper(frame, {
        x = 78,
        y = 120,
        min = 1,
        max = 8,
        value = 3,
        onChange = function(_, value)
            slots:SetValue(value)
        end,
    })
end)
```

The example keeps its state in the window. Closing the frame removes both controls.

### Using VGUI directly

The constructors in `libNyx.ui.glass` return ordinary panels. You can also create a registered class and configure it immediately. For example, use this in place of the stepper inside the command above.

```lua
local close = vgui.Create("libNyxButton", frame)
close:Configure({
    x = 100,
    y = 116,
    text = "Close",
    onClick = function(self)
        self:GetParent():Close()
    end,
})
```

## Components

<p align="center">
  <img src="assets/menus.gif" width="100%" alt="A delivery selector opens, a button group reveals its actions, and a reminder popover expands from its trigger.">
</p>

Use `local ui = libNyx.ui.glass` to access the constructors below.

| Purpose | Constructors |
| --- | --- |
| Actions | `ui.button`, `ui.actionButton`, `ui.buttonGroup`, `ui.slideToConfirm` |
| Selection | `ui.tabs`, `ui.switch`, `ui.checkbox`, `ui.select` |
| Values | `ui.rangeSlider`, `ui.stepper`, `ui.dateReel`, `ui.colorPicker` |
| Text entry | `ui.input`, `ui.search` |
| Layout | `ui.card`, `ui.accordion`, `ui.carousel`, `ui.scrollArea` |
| Feedback | `ui.badge`, `ui.counter`, `ui.progress`, `ui.toast` |
| Overlays | `ui.dropdownMenu`, `ui.menu`, `ui.popover`, `ui.dialog` |
| Effects | `ui.liquidText`, `ui.ripple`, `ui.sweep` |

Most constructors take `(parent, options)`. Pass the triggering panel to `ui.dialog(anchor, options)`. For a colour wave, call `ui.sweep(parent, x, y, kind)` with coordinates local to the parent.

<details>
<summary><strong>Where to find the code</strong></summary>

- `lua/autorun/libnyx.lua` sets the load order and distributes client files.
- `lua/libnyx/lib/libnyx_components/` contains the registered panels. Start with `panel.lua` for shared input and value handling.
- `lua/libnyx/lib/libnyx_liquidglass.lua` contains fonts, icons, springs and glass drawing routines.
- `lua/libnyx/lib/libnyx_graphics.lua` handles rendering and shaders.
- `lua/libnyx/lib/libnyx_examples.lua` builds previews and exports snippets.
- `lua/libnyx/lib/libnyx_glass_demo.lua` contains the browser, settings and optics demo.

</details>

## Support

Message [Nyx Team on Telegram](https://t.me/nyxteam_gmod). Include the component name, the snippet you used and any client console error so we can reproduce the issue.

## Credits and license

libNyx is released under the MIT License. See `LICENSE` and `LICENSE-LiquidGlass` in the addon for the original copyright notices and terms.

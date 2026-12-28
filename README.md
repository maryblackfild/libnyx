<p align="center">
  <a href="https://www.youtube.com/watch?v=5Tzh4UVTQT0"><img src="assets/glass.gif" width="100%" alt="Watch the libNyx 2 trailer on YouTube. A glass switch, brightness slider and segmented control in motion."></a>
</p>

<h1 align="center">libNyx 2 for Garry's Mod</h1>

<p align="center">
  Build Derma menus with liquid glass. Try 28 examples in game, tune the controls and copy the GLua into your own addon.
</p>

<p align="center">
  <img src="assets/release.svg" width="516" alt="Garry's Mod, GLua, 28 examples, version 2.0.5">
</p>

<p align="center">
  <a href="https://www.youtube.com/watch?v=5Tzh4UVTQT0"><strong>Watch the trailer on YouTube</strong></a> &nbsp;&nbsp;&nbsp;
  <a href="#quick-start">Quick start</a> &nbsp;&nbsp;&nbsp;
  <a href="#gallery">Gallery</a> &nbsp;&nbsp;&nbsp;
  <a href="#components">Components</a> &nbsp;&nbsp;&nbsp;
  <a href="#faq">FAQ</a>
</p>

## Quick start

This repository contains the showcase and usage guide. To run the examples, install the **libNyx 2 addon** separately.

1. Place `_libnyx` in `garrysmod/addons/`. Keep its `lua`, `materials`, `resource` and `shaders` folders together.
2. Restart the game or server and join a map. The loader registers the panels and prepares the shaders automatically.
3. Run the following command in the **client console**.

```text
libnyx_liquid
```

## How it works

Open **Components** and try a control. Click the arrow on its card to see the full preview. Use the sliders icon to change its settings, then click **Copy**.

Paste the snippet into the client function that builds your menu. Replace `parent` with your frame or container. Create the control once when the menu opens.

<img src="assets/settings.gif" width="100%" alt="The Demo tab shows a glass lens moving across the background as its shape and optical settings change.">

**Try the glass shader.** In **Demo**, drag the lens across a sharp edge. Adjust **Refraction** to bend the edge, **Dispersion** to separate the colours at the rim and **Frost** to soften the view. Choose **World** to see how it looks over the map.

> [!TIP]
> **Components** copies a VGUI constructor. **Demo** copies drawing code for a client render hook such as `HUDPaint`. Run the drawing code only while the effect is visible.

## Gallery

### Liquid Text & Ripple

<img src="assets/liquid-ripple.gif" width="100%" alt="Liquid letters change from clean to simple to pure. A ripple spreads from the round button on the adjacent card and reveals the next wallpaper.">

Click the word to change the lettering and its background. On the other card, press the round button to send a wave through the image.

<details>
<summary><strong>GLua example</strong> &nbsp; Switch both cards together with <code>nyx_gallery</code></summary>

Save this as `lua/autorun/client/nyx_gallery.lua` in your addon. Reload the map and run `nyx_gallery` in the client console. Either card can start a transition. The second argument to `SetValue` keeps the receiving card from calling back.

```lua
concommand.Add("nyx_gallery", function()
    local ui = libNyx.ui.glass
    local frame = vgui.Create("DFrame")
    frame:SetTitle("Liquid Text & Ripple")
    frame:SetSize(560, 374)
    frame:Center()
    frame:MakePopup()

    local title = ui.liquidText(frame, {
        x = 20,
        y = 40,
        w = 252,
        h = 314,
        reference = "simple",
        fit = 0.74,
        words = { "clean", "simple", "pure", "libnyx" },
        images = {
            "libnyx/libnyx_text_1.png",
            "libnyx/libnyx_text_3.png",
            "libnyx/libnyx_text_2.png",
            "libnyx/libnyx_text_4.png",
        },
    })

    local ripple = ui.ripple(frame, {
        x = 288,
        y = 40,
        w = 252,
        h = 314,
        onChange = function(_, index)
            title:SetValue(index, true)
        end,
    })

    function title:OnChange(index)
        ripple:SetValue(index, true)
    end
end)
```

</details>

### Notes & Color Picker

<img src="assets/notes-picker.gif" width="100%" alt="A list of notes scrolls and folds into its header while a colour picker opens, saves a purple swatch and changes the active colour to cyan.">

| Notes | Color Picker |
| --- | --- |
| The Notes example uses `ui.scrollArea`. Click a note to edit it, use **+** to add one or click the header to collapse the list. | Open a swatch with `ui.colorPicker`. Drag across the colour field or enter a **HEX** value. Adjust **Alpha** and click **Save**. |

### Menus & popovers

<img src="assets/menus.gif" width="100%" alt="Options opens a dropdown, Remind me reveals a popover and Actions opens a compact menu.">

Use `ui.dropdownMenu` for commands with shortcuts, `ui.popover` for a choice that needs a little explanation and `ui.menu` for a short list of actions.

### Date reel and Slide to Confirm

<img src="assets/alarm.gif" width="100%" alt="A date reel scrolls behind a glass lens. A handle beside it slides across the track to stop the 07:30 alarm.">

Watch the numbers bend under the glass as the date changes. In the alarm, the handle picks up the orange glow of **Snooze** as it slides across the track.

<details>
<summary><strong>GLua example</strong> &nbsp; Stop and reset an alarm with <code>nyx_alarm</code></summary>

Save this as `lua/autorun/client/nyx_alarm.lua` in your addon. Run `nyx_alarm`, drag the handle to the end and turn the switch back on to reset it. This example only changes the state of the window.

```lua
concommand.Add("nyx_alarm", function()
    local ui = libNyx.ui.glass
    local frame = vgui.Create("DFrame")
    frame:SetTitle("07:30")
    frame:SetSize(360, 202)
    frame:Center()
    frame:MakePopup()

    local alarm = ui.switch(frame, {
        x = 26,
        y = 36,
        w = 308,
        text = "Morning alarm",
        value = true,
        color = Color(38, 201, 117),
    })

    local stop = ui.slideToConfirm(frame, {
        x = 26,
        y = 100,
        w = 308,
        text = "Slide to stop",
        threshold = 1,
        onConfirm = function()
            alarm:SetValue(false)
        end,
    })

    function alarm:OnChange(enabled)
        frame:SetTitle(enabled and "07:30" or "Alarm stopped")
        if enabled then stop:Reset() end
        stop.disabled = not enabled
    end
end)
```

</details>

## Components

Start with `local ui = libNyx.ui.glass`. Most constructors take a parent panel and an options table. They return a VGUI panel that you can position, dock or update.

| Purpose | Constructors |
| :--- | :--- |
| Actions | `ui.button` `ui.actionButton` `ui.buttonGroup` `ui.slideToConfirm` |
| Selection | `ui.tabs` `ui.switch` `ui.checkbox` `ui.select` |
| Values | `ui.rangeSlider` `ui.stepper` `ui.dateReel` `ui.colorPicker` |
| Text entry | `ui.input` `ui.search` |
| Layout | `ui.card` `ui.accordion` `ui.carousel` `ui.scrollArea` |
| Feedback | `ui.badge` `ui.counter` `ui.progress` `ui.toast` |
| Overlays | `ui.dropdownMenu` `ui.menu` `ui.popover` `ui.dialog` |
| Effects | `ui.liquidText` `ui.ripple` `ui.sweep` |

Pass the triggering panel to `ui.dialog(anchor, options)`. For a colour wave, call `ui.sweep(parent, x, y, kind)` with coordinates local to the parent.

<details>
<summary><strong>GLua example</strong> &nbsp; Link a stepper to a progress bar with <code>nyx_capacity</code></summary>

Save this as `lua/autorun/client/nyx_capacity.lua` in your addon. Run `nyx_capacity` and change the party size to see the bar update.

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

</details>

<details>
<summary><strong>GLua example</strong> &nbsp; Create a registered panel directly with <code>vgui.Create</code></summary>

Replace the switch declaration in the [alarm example](#date-reel-and-slide-to-confirm) with this block.

```lua
local alarm = vgui.Create("libNyxSwitch", frame)
alarm:Configure({
    x = 26,
    y = 36,
    w = 308,
    text = "Morning alarm",
    value = true,
    color = Color(38, 201, 117),
})
```

</details>

## FAQ

<details>
<summary><strong>Where can I customise and copy a component?</strong></summary>

Run `libnyx_liquid` and open **Components**. Click the arrow in the lower right corner of a card. Open the sliders, adjust the preview and click the copy icon.

</details>

<details>
<summary><strong>Where do I paste the code?</strong></summary>

Paste the component snippet into your client-side menu code after you create its parent panel. If your frame is called `frame`, change `parent` to `frame`. Use `x` and `y` to position it or dock it to the frame.

</details>

<details>
<summary><strong>Why is the console command missing?</strong></summary>

Check the install path. The loader should be at `garrysmod/addons/_libnyx/lua/autorun/libnyx.lua`. If the path is correct, check the first Lua error in the client console when the map loads.

</details>

<details>
<summary><strong>Where are the components and shaders defined?</strong></summary>

- `lua/autorun/libnyx.lua` sets the load order and distributes client files.
- `lua/libnyx/lib/libnyx_components/` contains the registered panels. Start with `panel.lua` for shared input and value handling.
- `lua/libnyx/lib/libnyx_liquidglass.lua` contains fonts, icons, springs and glass drawing routines.
- `lua/libnyx/lib/libnyx_graphics.lua` handles rendering and shaders.
- `lua/libnyx/lib/libnyx_examples.lua` builds previews and exports snippets.
- `lua/libnyx/lib/libnyx_glass_demo.lua` contains the browser, settings and optics demo.

</details>

<details>
<summary><strong>Where can I get help?</strong></summary>

Message [Nyx Team on Telegram](https://t.me/nyxteam_gmod). Include the component name, your snippet and any errors from the client console.

</details>

---

<p align="center">
  <a href="#quick-start">Back to quick start</a> &nbsp;&nbsp;&nbsp;
  <a href="https://t.me/nyxteam_gmod">Nyx Team on Telegram</a> &nbsp;&nbsp;&nbsp;
  <a href="LICENSE">MIT License</a>
</p>

<p align="center">
  <sub>Footage from the libNyx 2 trailers. See LICENSE and LICENSE-LiquidGlass in the addon for licensing terms.</sub>
</p>

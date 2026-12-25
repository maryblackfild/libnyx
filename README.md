<p align="center">
  <img src="assets/glass.gif" width="100%" alt="libNyx 2. A lock screen responds to the theme, brightness and notification controls.">
</p>

<h1 align="center">Liquid glass for Garry’s Mod</h1>

<p align="center">
  <img src="assets/release.svg" width="516" alt="Garry’s Mod, GLua, 28 examples, version 2.0.0">
</p>

<p align="center">
  Try a control in game, adjust it while it’s running and copy the GLua into your Derma menu.
</p>

<p align="center">
  <a href="#quick-start"><strong>Quick start</strong></a> &nbsp;&nbsp;&nbsp;
  <a href="#how-it-works">How it works</a> &nbsp;&nbsp;&nbsp;
  <a href="#components">Components</a> &nbsp;&nbsp;&nbsp;
  <a href="#working-examples">Examples</a> &nbsp;&nbsp;&nbsp;
  <a href="#faq">FAQ</a> &nbsp;&nbsp;&nbsp;
  <a href="https://t.me/nyxteam_gmod">Telegram ↗</a>
</p>

## Quick start

1. Place the `_libnyx` folder in `garrysmod/addons/`. Keep `lua`, `materials`, `resource` and `shaders` together.
2. Restart the game or server. Join a game and open the **client console**.
3. Run this command to open the browser.

```text
libnyx_liquid
```

The loader registers the VGUI panels automatically. On a server it also sends the client Lua files and adds the bundled resources to the download list.

<details>
<summary><strong>The command isn’t showing up</strong></summary>

Check for an extra folder after extraction. The loader should be at `garrysmod/addons/_libnyx/lua/autorun/libnyx.lua`. If the path is correct, check the first Lua error in the console when the game starts.

</details>

## How it works

| 1. Pick a control | 2. Make it yours | 3. Use it in your menu |
| :--- | :--- | :--- |
| Open **Components**. Try a card, then click the arrow in its lower right corner. | Click the **sliders** icon. Change a setting and try the control again in the preview. | Click **Copy**. Paste the snippet into your client-side menu code and replace `parent` with your container panel. |

<p align="center">
  <img src="assets/settings.gif" width="100%" alt="The lens grows, rounds off and moves over two rows of colour as refraction and frost change.">
</p>

Open **Demo** to work on the glass itself. Drag the lens across a colour boundary. Increase **Refraction** to bend the edge, then add **Frost** to soften it. Click **World** to try the same settings over the map.

> [!TIP]
> **Components** copies a panel constructor. Run it once when you build the menu. **Demo** copies drawing code. Run it in a client drawing hook such as `HUDPaint` while the effect is visible.

## Components

<p align="center">
  <img src="assets/menus.gif" width="100%" alt="Bring your interface to life. A delivery selector, action menu and reminder popover open and respond to a selection.">
</p>

| Choose a value | Run an action | Set a reminder |
| :--- | :--- | :--- |
| **Select** keeps the chosen delivery speed visible after the list closes. | **Dropdown Menu** puts Rename, Duplicate, Share and Delete under a single button. | **Popover** gives a choice a little more context without leaving the current view. |

### Component reference

Start with `local ui = libNyx.ui.glass`. Most constructors take a parent panel and an options table.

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

## Working examples

<p align="center">
  <img src="assets/alarm.gif" width="100%" alt="Five more minutes. The repeat tabs and snooze stepper change, the time rolls from 07:30 to 07:35, and the handle travels to the end to stop the alarm.">
</p>

### Connect a switch to a confirmation slider

The alarm animation combines tabs, a stepper, a switch and two actions. Try the stop gesture on its own with the example below. Save it as `lua/autorun/client/nyx_alarm.lua` in your addon, then run <kbd>nyx_alarm</kbd> in the client console.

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

Drag the handle to the end, then turn the switch back on to try again. A quick flick past halfway also confirms. The example changes only the state of this window.

<details>
<summary><strong>Link a stepper to a progress bar</strong> &nbsp; <code>nyx_capacity</code></summary>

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
<summary><strong>Create a registered panel directly</strong> &nbsp; <code>vgui.Create</code></summary>

The constructors return VGUI panels. To use the class directly, replace the switch declaration in the alarm example with this block.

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

Run `libnyx_liquid`, open **Components** and click the arrow on a card. Use the sliders icon to edit the preview, then click the copy icon at the bottom right.

</details>

<details>
<summary><strong>Where do I paste the code?</strong></summary>

Paste the component snippet into the client Lua function that builds your menu, after creating the parent panel. Replace `parent` with your panel variable, then set `x` and `y` or dock the component. For an example, see [the alarm window](#working-examples).

</details>

<details>
<summary><strong>Where can I get help?</strong></summary>

Message [Nyx Team on Telegram](https://t.me/nyxteam_gmod). Include the component name, your snippet and any error from the client console.

</details>

<details>
<summary><strong>Where does each part of the library live?</strong></summary>

- `lua/autorun/libnyx.lua` sets the load order and distributes client files.
- `lua/libnyx/lib/libnyx_components/` contains the registered panels. Start with `panel.lua` for shared input and value handling.
- `lua/libnyx/lib/libnyx_liquidglass.lua` contains fonts, icons, springs and glass drawing routines.
- `lua/libnyx/lib/libnyx_graphics.lua` handles rendering and shaders.
- `lua/libnyx/lib/libnyx_examples.lua` builds previews and exports snippets.
- `lua/libnyx/lib/libnyx_glass_demo.lua` contains the browser, settings and optics demo.

</details>

---

<p align="center">
  <strong>libNyx 2</strong> &nbsp;&nbsp; <a href="https://t.me/nyxteam_gmod">Nyx Team</a> &nbsp;&nbsp; <a href="#quick-start">Back to quick start ↑</a>
</p>

<p align="center">
  <sub>MIT License. See LICENSE and LICENSE-LiquidGlass in the addon for copyright notices and terms.</sub><br>
  <sub>The animations illustrate example layouts built around the controls. Open the in-game browser to try the live panels.</sub>
</p>

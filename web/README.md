# WacOS web preview

A clickable preview of the WacOS desktop that runs in any browser. It shows how the shell should look and behave; it does not run real Windows, Android or Mac software.

Run it locally:

    python3 -m http.server 8000 -d web

then open http://localhost:8000.

- `index.html` loads the stylesheet and five plain scripts, with no build step.
- `css/wacos.css` holds the design tokens (glass, blur, colors, radii) shared with `docs/design/mockups`.
- `js/core.js` has helpers, saved settings and the simulated app layers.
- `js/wm.js` is the window manager (drag, resize, minimize, zoom, overview).
- `js/apps.js` and `js/settings.js` define the apps and System Settings.
- `js/shell.js` is the boot and lock screen, menu bar and its panels, island, Dock, Applications panel, search, Control Center, notification banners and desktop widgets.

## Where the look comes from

The look and behaviour follow MacDock 3.4 (github.com/gadgetcue/MacDock) and macOS 27:

- Dark Liquid Glass by default: a smoked tint over a live blur, with a rim that is bright along the top and bottom edges and fades toward the sides (MacDock `GlassRim.cs`).
- Menu bar with a system button, bold app name, readouts (network, CPU, RAM), status icons that open panels (Wi-Fi, Sound, Battery, Weather, calendar with world clock, notifications) and an island in the middle.
- Island: shows the timer, a screen recording or the player; click it for the player, timer, calendar, notifications, clipboard and a small command helper.
- Widgets in a two-column grid on the left, with a gallery (Edit Widgets), three sizes, drag to move and right-click to resize or remove.
- Compact Dock: magnification with neighbours, drag to reorder, right-click menu, Downloads stack (Fan, Grid or List), minimized windows as thumbnails, working Trash, auto-hide, position lock.
- Control Center as separate glass pills in two columns, with Edit Controls (add, remove, drag to reorder).
- Applications panel with category chips (or full screen), Spotlight-style search, Mission Control (F3).
- System Settings grouped under section headers with a profile row, like MacDock Settings.

Not carried over from MacDock: resizing Control Center tiles, the curved warp of the genie effect (windows squeeze into the Dock instead), Stage Manager, screenshots and recording to a file, dictation, phone notifications, app folders in the Dock and StandBy.

The test script is `web/test/t2.py` (Playwright, 49 checks).

Memory, CPU, network, battery and weather figures, network and device names, app names and track names are examples. No sound plays.

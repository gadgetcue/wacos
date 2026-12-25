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
- `js/shell.js` is the boot and lock screen, menu bar, Dock, launcher, search, Control Center and Notification Center.

Memory figures, networks, devices and app names are examples.

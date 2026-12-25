# WacOS design

How WacOS should look and behave. The shell team builds against these.

- **Live canvas (17 screens):** https://claude.ai/artifact/Rs1avg5jBimYzWPMRn3orv (private to the project owner)
- **Interactive web preview:** see `/web` in this repo, or https://claude.ai/artifact/HSwET9pAwHbihoMDDA72RH (private to the project owner)
- `mockups/` holds the source of every screen (`*.dc.html`), the shared stylesheet `wacos.css` with the color, glass, pill and icon tokens, and `canvas.json` with the layout.
- `mockups/build/` holds the Python scripts and icon paths that generated the screens. Paths inside the scripts point at the original working folder and need adjusting before a re-run.

## Design rules

- Mac-style layout: top menu bar, floating glass Dock, round window buttons on the left, pill controls, cards with 20 to 28 px corners.
- Original artwork only: own "W" logo, own wallpaper, own outline icons (24 px grid, 1.7 px round strokes), Inter typeface. Nothing taken from Apple.
- Glass is for the floating layer only (menu bar, Dock, panels, sheets). Window content stays solid.
- Light and dark mode share one set of tokens (see `:root` and `.dark` in `wacos.css`).
- "App layers": Linux is always on; Windows, Android and Mac layers start on demand and sleep when idle. Apps carry a platform tag. The Mac layer is marked Experimental and kernel anti-cheat games are flagged.
- App names and memory figures in the mockups are placeholders.

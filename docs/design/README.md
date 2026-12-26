# WacOS design

How WacOS should look and behave. The shell team builds against these.

- **Live canvas (36 screens):** https://claude.ai/artifact/Rs1avg5jBimYzWPMRn3orv (private to the project owner)
- **Interactive web preview:** see `/web` in this repo, or https://claude.ai/artifact/HSwET9pAwHbihoMDDA72RH (private to the project owner)
- `mockups/` holds every screen (`*.dc.html`), the shared stylesheet `wacos.css` and `canvas.json` with the layout.
- The screens are not drawn by hand. `mockups/build/snap.py` opens the web preview in Chrome, puts it in each state and saves a frozen copy, so the mockups and the preview cannot drift apart. After changing `/web`, run `python3 docs/design/mockups/build/snap.py` (needs Playwright and Chrome).

## Design rules

- The look follows the owner's MacDock 3.4 (github.com/gadgetcue/MacDock, MIT) and macOS 27: dark smoked Liquid Glass over a desert wallpaper, 30 px menu bar with network, CPU and RAM readouts, a black island in the centre, a two-column widget grid on the left, a compact magnifying Dock, Control Center as two columns of glass pill tiles with Edit Controls, an Applications panel with category chips, and System Settings with a searchable sidebar.
- Glass is on the floating layer (menu bar, Dock, panels, widgets, sidebars). As in MacDock's GlassLens, the backdrop is blurred, then bent near the edges like a lens (index 1.5) with a slight colour split and a little grain, and the rim is bright at the top and bottom and gone at the sides. Settings: Clear to Tinted, Edge bending, Glass rim, Remove grain, Glass in app windows, Reduce transparency. Edge bending needs Chrome or Edge (`web/js/glass.js`); other browsers get the plain blur.
- Fully rounded pills for controls, cards with about 22 px corners, accent #0A84FF by default with seven system colours to pick from.
- Original artwork only: own "W" logo, own CSS/SVG wallpapers, own app icons in the macOS 27 style (a squircle tile with a few filled, layered shapes) and own outline symbols (24 px grid, 1.7 px round strokes), Inter typeface. No Apple icons, wallpapers or fonts.
- Dark is the default appearance. Light uses the same tokens (see `:root` and `.dark` in `wacos.css`).
- "App layers": Linux is always on; Windows, Android and Mac layers start on demand and sleep when idle. Apps carry a platform tag. The Mac layer is marked Experimental and kernel anti-cheat games are flagged.
- App names, weather, battery, CPU, network, memory figures and music tracks are sample data.

## Added on 26 December

Nothing from the earlier list is left out: Stage Manager, the curved genie effect, resizable Control Center tiles, screenshots and recordings saved as files, dictation, phone notifications, Dock folders and StandBy are all in the preview. Phone pairing is acted out with sample messages, and dictation needs a browser with speech recognition and microphone permission.

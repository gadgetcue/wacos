// What System Settings shows: the sidebar, and for every page its groups of rows.
//
// A row is one option. Its kind is "t":
//   toggle  on/off                      pick   a choice from "opts" ([[value, label], ...]; "dyn": ask the system for the list)
//   slider  a number from min to max    text   a typed value
//   link    opens another page          button runs "run" (a command) or "act" (a shell action)
//   info    shows a value read from the system
// "k" is the option's key. Without "sys" the value lives in the shell's settings file (Prefs.opt); with "sys" it is read
// from the system by /usr/bin/wacos-setting. Every change is also passed to "wacos-setting set", which applies the
// system side where there is one.
.pragma library
.import "IslandPages.js" as Island

var sidebar = [
	{ id: "wifi", name: "Wi-Fi", icon: "wifi", tint: "#2f7bf6", group: 0 },
	{ id: "bluetooth", name: "Bluetooth", icon: "bt", tint: "#2f7bf6", group: 0 },
	{ id: "network", name: "Network", icon: "web", tint: "#2f7bf6", group: 0 },
	{ id: "vpn", name: "VPN", icon: "shield", tint: "#2f7bf6", group: 0 },
	{ id: "battery", name: "Battery", icon: "batt", tint: "#34c759", group: 0 },
	{ id: "general", name: "General", icon: "settings", tint: "#8e8e93", group: 1 },
	{ id: "accessibility", name: "Accessibility", icon: "access", tint: "#2f7bf6", group: 1 },
	{ id: "appearance", name: "Appearance", icon: "moon", tint: "#1c1c1f", group: 1 },
	{ id: "dock", name: "Desktop & Dock", icon: "dock", tint: "#1c1c1f", group: 1 },
	{ id: "displays", name: "Displays", icon: "display", tint: "#2f7bf6", group: 1 },
	{ id: "menubar", name: "Menu Bar", icon: "menubar", tint: "#8e8e93", group: 1 },
	{ id: "island", name: "Dynamic Island", icon: "island", tint: "#1c1c1f", group: 1 },
	{ id: "siri", name: "Siri", icon: "sparkle", tint: "#5856d6", group: 1 },
	{ id: "spotlight", name: "Spotlight", icon: "search", tint: "#8e8e93", group: 1 },
	{ id: "wallpaper", name: "Wallpaper", icon: "photos", tint: "#30b0c7", group: 1 },
	{ id: "notifications", name: "Notifications", icon: "bell", tint: "#ff3b30", group: 2 },
	{ id: "sound", name: "Sound", icon: "vol", tint: "#ff2d55", group: 2 },
	{ id: "focus", name: "Focus", icon: "moon", tint: "#5856d6", group: 2 },
	{ id: "screentime", name: "Screen Time", icon: "clock", tint: "#5856d6", group: 2 },
	{ id: "lock", name: "Lock Screen", icon: "lock", tint: "#1c1c1f", group: 3 },
	{ id: "privacy", name: "Privacy & Security", icon: "shield", tint: "#2f7bf6", group: 3 },
	{ id: "password", name: "Login Password", icon: "finger", tint: "#ff3b30", group: 3 },
	{ id: "users", name: "Users & Groups", icon: "users", tint: "#2f7bf6", group: 3 },
	{ id: "games", name: "Game Center", icon: "games", tint: "#34c759", group: 4 },
	{ id: "icloud", name: "iCloud", icon: "cloud", tint: "#30b0c7", group: 4 },
	{ id: "accounts", name: "Internet Accounts", icon: "at", tint: "#2f7bf6", group: 4 },
	{ id: "keyboard", name: "Keyboard", icon: "keyboard", tint: "#8e8e93", group: 5 },
	{ id: "trackpad", name: "Trackpad", icon: "trackpad", tint: "#8e8e93", group: 5 },
	{ id: "printers", name: "Printers & Scanners", icon: "printer", tint: "#8e8e93", group: 5 },
	{ id: "mac", name: "Mac Apps", icon: "mac", tint: "#8e8e93", group: 6 },
	{ id: "windows", name: "Windows Apps", icon: "win", tint: "#2f7bf6", group: 6 },
	{ id: "android", name: "Android Apps", icon: "android", tint: "#34c759", group: 6 }
]

var CORNER = [["off", "Off"], ["mission", "Mission Control"], ["desktop", "Show Desktop"], ["launchpad", "Launchpad"], ["notifications", "Notification Centre"], ["cc", "Control Centre"], ["lock", "Lock Screen"], ["sleep", "Put Display to Sleep"]]
var SPEED = [["slow", "Slow"], ["normal", "Normal"], ["fast", "Fast"], ["veryfast", "Very fast"]]
var MINUTES = [[0, "Never"], [1, "1 minute"], [2, "2 minutes"], [5, "5 minutes"], [10, "10 minutes"], [15, "15 minutes"], [30, "30 minutes"], [60, "1 hour"]]

var POWER = [["suspend", "Sleep"], ["ignore", "Do nothing"], ["lock", "Lock the screen"], ["hibernate", "Hibernate"], ["poweroff", "Shut down"]]

var pages = {
	// ---------- Network, Battery ----------
	network: { groups: [
		{ rows: [
			{ t: "link", label: "IP Address & DNS", page: "address" },
			{ t: "link", label: "Personal Hotspot", page: "hotspot" },
			{ t: "link", label: "Proxy", page: "proxy" },
			{ t: "link", label: "Data Usage", page: "usage" },
			{ t: "toggle", k: "airplane", sys: true, label: "Airplane mode", detail: "Turns off Wi-Fi and Bluetooth." }
		] }
	] },
	address: { parent: "network", name: "IP Address & DNS", groups: [] },
	hotspot: { parent: "network", name: "Personal Hotspot", groups: [] },
	usage: { parent: "network", name: "Data Usage", groups: [] },
	proxy: { parent: "network", name: "Proxy", groups: [
		{ note: "Used by apps that follow the system's proxy, such as the browser.", rows: [
			{ t: "toggle", k: "proxy-on", sys: true, label: "Use a proxy server" },
			{ t: "text", k: "proxy-host", sys: true, label: "Server", hint: "proxy.example.com" },
			{ t: "text", k: "proxy-port", sys: true, label: "Port", hint: "8080" }
		] }
	] },
	battery: { groups: [
		{ title: "Low Power Mode", rows: [
			{ t: "pick", k: "low-power-auto", d: 0, label: "Turn on Low Power Mode", opts: [[0, "Never"], [10, "At 10% or below"], [20, "At 20% or below"], [30, "At 30% or below"], [50, "At 50% or below"], [100, "Whenever on battery"]] }
		] },
		{ title: "Sleep", rows: [
			{ t: "pick", k: "display-off-after", d: 0, label: "Turn the display off when inactive for", opts: MINUTES },
			{ t: "pick", k: "sleep-after", d: 0, label: "Put the computer to sleep when inactive for", opts: MINUTES },
			{ t: "pick", k: "display-off-battery", d: -1, label: "On battery, turn the display off after", opts: [[-1, "Same as above"]].concat(MINUTES) },
			{ t: "pick", k: "sleep-battery", d: -1, label: "On battery, put the computer to sleep after", opts: [[-1, "Same as above"]].concat(MINUTES) },
			{ t: "pick", k: "sleep-kind", d: "suspend", label: "Sleep means", detail: "Hibernating keeps your open apps without using any power. It needs swap space.", opts: [["suspend", "Sleep"], ["hibernate", "Hibernate"]] }
		] },
		{ title: "Lid and Power Button", rows: [
			{ t: "pick", k: "lid", sys: true, label: "When the lid is closed", opts: POWER },
			{ t: "pick", k: "power-button", sys: true, label: "When the power button is pressed", opts: POWER }
		] }
	] },

	// ---------- General ----------
	general: { groups: [
		{ rows: [
			{ t: "link", label: "About", page: "about" },
			{ t: "link", label: "Software Update", page: "update" },
			{ t: "link", label: "Storage", page: "storage" },
			{ t: "link", label: "Backup", page: "backup" },
			{ t: "link", label: "Startup Disk", page: "startup" }
		] },
		{ rows: [
			{ t: "link", label: "Date, Time & Language", page: "datetime" },
			{ t: "link", label: "Apps & Login Items", page: "login" },
			{ t: "link", label: "Default Apps", page: "defaults" },
			{ t: "link", label: "AutoPlay", page: "autoplay" },
			{ t: "link", label: "Screenshots", page: "capture" },
			{ t: "link", label: "Sharing", page: "sharing" },
			{ t: "link", label: "Finder", page: "finder" },
			{ t: "link", label: "Transfer or Reset", page: "reset" },
			{ t: "link", label: "Advanced", page: "advanced" }
		] }
	] },
	datetime: { parent: "general", name: "Date, Time & Language", groups: [
		{ rows: [
			{ t: "toggle", k: "time-auto", sys: true, label: "Set time and date automatically" },
			{ t: "pick", k: "timezone", sys: true, dyn: true, label: "Time zone" },
			{ t: "toggle", k: "clock-24h", d: false, label: "24-hour time" }
		] },
		{ title: "Language & Region", note: "Changes apply after signing out and in again.", rows: [
			{ t: "pick", k: "language", sys: true, dyn: true, label: "Language" },
			{ t: "pick", k: "formats", sys: true, dyn: true, label: "Dates, numbers and money in the style of" }
		] }
	] },
	login: { parent: "general", name: "Apps & Login Items", groups: [] },
	defaults: { parent: "general", name: "Default Apps", groups: [
		{ rows: [
			{ t: "pick", k: "default-browser", sys: true, dyn: true, label: "Web browser" },
			{ t: "pick", k: "app-email", sys: true, dyn: true, label: "Email" },
			{ t: "pick", k: "app-maps", sys: true, dyn: true, label: "Maps" },
			{ t: "pick", k: "app-calendar", sys: true, dyn: true, label: "Calendar files" }
		] },
		{ rows: [
			{ t: "pick", k: "app-pictures", sys: true, dyn: true, label: "Pictures" },
			{ t: "pick", k: "app-videos", sys: true, dyn: true, label: "Videos" },
			{ t: "pick", k: "app-music", sys: true, dyn: true, label: "Music" },
			{ t: "pick", k: "app-pdf", sys: true, dyn: true, label: "PDF documents" },
			{ t: "pick", k: "app-text", sys: true, dyn: true, label: "Text files" },
			{ t: "pick", k: "app-archives", sys: true, dyn: true, label: "Archives" }
		] }
	] },
	capture: { parent: "general", name: "Screenshots", groups: [
		{ title: "After Taking a Picture", rows: [
			{ t: "toggle", k: "shot-copy", d: true, label: "Copy it to the clipboard" },
			{ t: "toggle", k: "shot-notify", d: true, label: "Show a notification", detail: "Used when the floating thumbnail is off." },
			{ t: "toggle", k: "shot-open", d: false, label: "Open the picture" },
			{ t: "pick", k: "shot-keep", d: 0, label: "Move old screenshots to the Trash", detail: "Only pictures this tool saved in the folder above.", opts: [[0, "Never"], [1, "After a day"], [7, "After a week"], [30, "After a month"]] }
		] },
		{ title: "Capture Toolbar", rows: [
			{ t: "toggle", k: "capture-thumbnail", d: true, label: "Show a floating thumbnail" },
			{ t: "toggle", k: "capture-remember", d: true, label: "Remember the last selection" },
			{ t: "toggle", k: "capture-pointer", d: false, label: "Show the mouse pointer", detail: "Recordings show it until you change this." },
			{ t: "pick", k: "capture-timer", d: 0, label: "Timer", opts: [[0, "None"], [5, "5 seconds"], [10, "10 seconds"]] }
		] },
		{ title: "Screen Recording", rows: [
			{ t: "toggle", k: "capture-mic", d: false, label: "Record the microphone" },
			{ t: "pick", k: "capture-mic-device", d: "", dyn: true, label: "Microphone", needs: ["capture-mic", true, false] },
			{ t: "toggle", k: "capture-audio", d: false, label: "Record the system's sound" },
			{ t: "pick", k: "capture-quality", d: 1, label: "Quality", opts: [[0, "Low"], [1, "Medium"], [2, "High"]] },
			{ t: "pick", k: "capture-fps", d: 30, label: "Frame rate (up to)", opts: [[15, "15 per second"], [24, "24 per second"], [30, "30 per second"], [60, "60 per second"]] },
			{ t: "toggle", k: "capture-copy-video", d: false, label: "Copy the recording to the clipboard" }
		] },
		{ rows: [ { t: "link", label: "Keyboard Shortcuts", page: "shortcuts" } ] }
	] },
	autoplay: { parent: "general", name: "AutoPlay", groups: [
		{ rows: [
			{ t: "pick", k: "autoplay", d: "open", label: "When a USB drive or card is plugged in", opts: [["open", "Open it in Finder"], ["mount", "Make it ready and tell me"], ["off", "Do nothing"]] }
		] }
	] },
	backup: { parent: "general", name: "Backup", groups: [] },
	startup: { parent: "general", name: "Startup Disk", groups: [] },
	advanced: { parent: "general", name: "Advanced", groups: [] },
	details: { parent: "about", name: "Warranty & Details", groups: [] },
	sharing: { parent: "general", name: "Sharing", groups: [
		{ rows: [
			{ t: "text", k: "computer-name", sys: true, label: "Computer name", detail: "Other devices on the network see this name." }
		] }
	] },
	reset: { parent: "general", name: "Transfer or Reset", groups: [
		{ rows: [
			{ t: "button", label: "Reset all settings", detail: "Puts every option in System Settings back to how it was at first. Your files and apps stay.", text: "Reset Settings…", act: "resetSettings" },
			{ t: "button", label: "Install WacOS on this computer", detail: "Opens the installer. Use this from the live system.", text: "Open Installer", run: ["sh", "-c", "pkexec calamares || calamares"] }
		] }
	] },
	finder: { parent: "general", name: "Finder", groups: [
		{ title: "Windows", rows: [
			{ t: "pick", k: "finder-new", d: "home", label: "New windows show", opts: [["home", "Home"], ["last", "Last location"], ["recents", "Recents"]] },
			{ t: "pick", k: "finder-view", d: "icons", label: "Open folders in", opts: [["icons", "Icons"], ["list", "List"], ["columns", "Columns"], ["gallery", "Gallery"]] }
		] },
		{ title: "Files", rows: [
			{ t: "toggle", k: "finder-ext", d: true, label: "Show all filename extensions" },
			{ t: "toggle", k: "finder-hidden", d: false, label: "Show hidden files" },
			{ t: "toggle", k: "finder-folders-first", d: true, label: "Keep folders on top when sorting by name" },
			{ t: "toggle", k: "finder-pathbar", d: true, label: "Show path bar" },
			{ t: "toggle", k: "finder-info", d: false, label: "Show info on folders", detail: "The number of items under each folder's name." },
			{ t: "toggle", k: "finder-expand", d: true, label: "Opening an archive unpacks it", detail: "Into a folder beside it, named after the archive." },
			{ t: "toggle", k: "finder-trash-warn", d: true, label: "Warn before emptying the Trash" }
		] },
		{ title: "Show these items in the sidebar", rows: [
			{ t: "toggle", k: "finder-side-recents", d: true, label: "Recents" },
			{ t: "toggle", k: "finder-side-favourites", d: true, label: "Favourites" },
			{ t: "toggle", k: "finder-side-smart", d: true, label: "Smart Folders" },
			{ t: "toggle", k: "finder-side-tags", d: true, label: "Tags" },
			{ t: "toggle", k: "finder-side-trash", d: true, label: "Trash" }
		] }
	] },

	// ---------- Accessibility ----------
	accessibility: { groups: [
		{ title: "Pointer", rows: [
			{ t: "pick", k: "pointer-size", sys: true, label: "Pointer size", opts: [[24, "Normal"], [32, "Large"], [48, "Larger"], [64, "Largest"]] },
			{ t: "toggle", k: "shake-pointer", sys: true, label: "Shake mouse pointer to locate", detail: "Move the pointer quickly back and forth to make it bigger." },
			{ t: "toggle", k: "find-pointer", sys: true, label: "Circle around the pointer", detail: "Hold Super and Control to show it." },
			{ t: "toggle", k: "show-clicks", sys: true, label: "Show clicks", detail: "Rings spread from the pointer at every click." },
			{ t: "toggle", k: "mouse-keys", sys: true, label: "Mouse keys", detail: "Move the pointer with the number pad." }
		] },
		{ title: "Display", rows: [
			{ t: "toggle", k: "anim-effects", d: true, label: "Animation effects", detail: "Off: windows, menus and panels appear at once." },
			{ t: "pick", k: "color-filter", d: "off", label: "Colour filter", opts: [["off", "Off"], ["inverted", "Inverted"], ["protanopia", "Red-green (protanopia)"], ["deuteranopia", "Red-green (deuteranopia)"], ["tritanopia", "Blue-yellow (tritanopia)"]] },
			{ t: "toggle", k: "magnifier", d: false, label: "Magnifier", detail: "Zooms the screen. Hold Super and press + or - to change the zoom." },
			{ t: "pick", k: "text-size", d: 100, label: "Text size", opts: [[90, "Small"], [100, "Normal"], [115, "Large"], [130, "Larger"]] },
			{ t: "toggle", k: "contrast", d: false, label: "Increase contrast", detail: "Stronger text and lines, and panels that are nearly solid." }
		] },
		{ title: "Vision", rows: [
			{ t: "toggle", k: "screen-reader", sys: true, label: "Screen reader", detail: "Orca reads out what is on the screen." }
		] },
		{ title: "Hearing", rows: [
			{ t: "toggle", k: "mono-audio", sys: true, label: "Mono audio", detail: "Plays both channels in both ears." },
			{ t: "toggle", k: "visual-bell", sys: true, label: "Flash the screen for alert sounds" }
		] },
		{ title: "Keyboard", rows: [
			{ t: "toggle", k: "sticky-keys", sys: true, label: "Sticky keys", detail: "Press Shift, Control, Alt or Super one after another in place of holding them." },
			{ t: "toggle", k: "slow-keys", sys: true, label: "Slow keys", detail: "A key must be held for a moment before it counts." },
			{ t: "toggle", k: "bounce-keys", sys: true, label: "Bounce keys", detail: "Ignores the same key pressed again too quickly." }
		] }
	] },

	// ---------- Appearance (below the built-in rows) ----------
	appearance: { groups: [
		{ title: "Text", rows: [
			{ t: "pick", k: "ui-font", d: "Inter Variable", dyn: true, label: "Typeface", detail: "Used by the menu bar, the Dock, Settings and the built-in apps." },
			{ t: "button", label: "Add a font", detail: "A .ttf or .otf file, for every app.", text: "Import…", act: "importFont" }
		] },
		{ title: "Scroll Bars", rows: [
			{ t: "pick", k: "scrollbars", sys: true, label: "Show scroll bars in apps", opts: [["auto", "When scrolling"], ["always", "Always"]] },
			{ t: "pick", k: "scroll-click", sys: true, label: "Click in the scroll bar to", opts: [["page", "Jump to the next page"], ["spot", "Jump to the spot that is clicked"]] }
		] },
		{ title: "Windows", rows: [
			{ t: "pick", k: "win-radius", d: 16, label: "Window corners", opts: [[8, "Small"], [16, "Medium"], [26, "Large"]] },
			{ t: "toggle", k: "menu-anim", d: true, label: "Animate menus and panels", detail: "Fade, a slight zoom and a short slide. Off: a plain fade." },
			{ t: "pick", k: "side-icon", d: 22, label: "Sidebar icon size", opts: [[18, "Small"], [22, "Medium"], [26, "Large"]] },
			{ t: "pick", k: "highlight", d: "accent", label: "Text highlight colour", opts: [["accent", "Accent colour"], ["#3b8dff", "Blue"], ["#a550e6", "Purple"], ["#ff4f8b", "Pink"], ["#ff453a", "Red"], ["#ff9f0a", "Orange"], ["#ffd60a", "Yellow"], ["#30d158", "Green"], ["#8e8e93", "Graphite"]] },
			{ t: "pick", k: "folder-color", d: "#3b9bff", label: "Folder colour", opts: [["#3b9bff", "Blue"], ["accent", "Accent colour"], ["#a550e6", "Purple"], ["#ff4f8b", "Pink"], ["#ff453a", "Red"], ["#ff9f0a", "Orange"], ["#ffd60a", "Yellow"], ["#30d158", "Green"], ["#8e8e93", "Graphite"]] }
		] }
	] },

	// ---------- Desktop & Dock (below the built-in rows) ----------
	dock: { groups: [
		{ title: "Dock", rows: [
			{ t: "slider", k: "dock-mag", d: 1.6, min: 1.15, max: 2.2, label: "Magnification size" },
			{ t: "slider", k: "dock-radius", d: 24, min: 6, max: 34, label: "Corner rounding" },
			{ t: "pick", k: "dock-position", d: "bottom", label: "Position on screen", opts: [["left", "Left"], ["bottom", "Bottom"], ["right", "Right"]] },
			{ t: "toggle", k: "dock-show", d: true, label: "Show Dock" },
			{ t: "pick", k: "dock-screens", d: "all", label: "Show the Dock on", opts: [["all", "All displays"], ["main", "The main display only"]] },
			{ t: "toggle", k: "dock-autohide", d: false, label: "Automatically hide and show the Dock" },
			{ t: "toggle", k: "dock-launchpad", d: true, label: "Show Launchpad button in Dock" },
			{ t: "toggle", k: "dock-trash", d: true, label: "Show Trash in Dock" },
			{ t: "toggle", k: "dock-downloads", d: true, label: "Show Downloads in Dock" },
			{ t: "toggle", k: "dock-minimised", d: true, label: "Show minimised windows in Dock" },
			{ t: "toggle", k: "dock-dots", d: true, label: "Show indicators for open apps" },
			{ t: "toggle", k: "dock-bounce", d: true, label: "Animate opening apps" },
			{ t: "toggle", k: "dock-previews", d: true, label: "Show window previews", detail: "Rest the pointer on an open app's icon to see its windows." },
			{ t: "pick", k: "preview-trigger", d: "hover", label: "Show window previews when you", needs: ["dock-previews", true, true], opts: [["hover", "Rest the pointer on an icon"], ["click", "Click an icon"]] },
			{ t: "toggle", k: "preview-multi-only", d: true, label: "Previews only for apps with several windows", needs: ["dock-previews", true, true] },
			{ t: "toggle", k: "fan-click", d: true, label: "Open folders on click", detail: "Off: a folder in the Dock also opens when the pointer rests on it." },
			{ t: "toggle", k: "dock-lock-all", d: false, label: "Lock icon positions" },
			{ t: "pick", k: "stack-style", d: "fan", label: "Show folders in the Dock as", opts: [["fan", "Fan"], ["grid", "Grid"], ["list", "List"]] },
			{ t: "toggle", k: "stage-manager", d: false, label: "Stage Manager", detail: "Keeps the app you are using in the middle and the others as pictures at the left." },
			{ t: "toggle", k: "stage-recents", d: true, label: "Show recent apps on the left", needs: ["stage-manager", true, false] },
			{ t: "pick", k: "stage-windows", d: "all", label: "Show windows from an application", needs: ["stage-manager", true, false], opts: [["all", "All at once"], ["one", "One at a time"]] },
			{ t: "pick", k: "reveal-desktop", d: "stage", label: "Click wallpaper to show the desktop", opts: [["always", "Always"], ["stage", "In Stage Manager"], ["never", "Never"]] }
		] },
		{ title: "Windows", rows: [
			{ t: "toggle", k: "tile-edges", sys: true, label: "Drag windows to screen edges to tile" },
			{ t: "toggle", k: "tile-top", sys: true, label: "Drag windows to the top of the screen to fill it" },
			{ t: "pick", k: "min-effect", d: "genie", label: "Minimise windows using", opts: [["genie", "Genie effect"], ["scale", "Scale effect"], ["off", "No effect"]] },
			{ t: "pick", k: "min-speed", d: "normal", label: "Minimise speed", opts: SPEED },
			{ t: "pick", k: "open-effect", d: "scale", label: "Open and close windows using", opts: [["scale", "Scale"], ["glide", "Glide"], ["fade", "Fade"], ["off", "No effect"]] },
			{ t: "pick", k: "alt-tab", sys: true, label: "The app switcher shows", detail: "Alt + Tab.", opts: [["all", "Windows of all desktops"], ["here", "Windows of this desktop"]] },
			{ t: "toggle", k: "alt-tab-min", sys: true, label: "Show minimised windows in the app switcher" },
			{ t: "pick", k: "default-browser", sys: true, dyn: true, label: "Default web browser" }
		] },
		{ title: "Quick Look", rows: [
			{ t: "toggle", k: "quicklook", d: true, label: "Preview files with Space" },
			{ t: "toggle", k: "quicklook-tools", d: true, label: "Rotate button on pictures" }
		] },
		{ title: "Widgets", rows: [
			{ t: "link", label: "Desktop widgets", page: "widgets" },
			{ t: "link", label: "App Icons", page: "icons" }
		] },
		{ title: "Mission Control", rows: [
			{ t: "slider", k: "desktops", sys: true, min: 1, max: 8, step: 1, label: "Desktops", detail: "How many desktops Mission Control shows." },
			{ t: "toggle", k: "desktops-wrap", sys: true, label: "Go from the last desktop on to the first" },
			{ t: "link", label: "Hot Corners", page: "corners" },
			{ t: "link", label: "Launchpad", page: "launchpad" }
		] }
	] },
	widgets: { parent: "dock", name: "Widgets", groups: [
		{ rows: [
			{ t: "toggle", k: "desktop-widgets-hidden", d: false, label: "Hide widgets on the desktop", detail: "Add and arrange them with Edit Widgets on the desktop's right-click menu." },
			{ t: "toggle", k: "desktop-widget-expand", d: true, label: "Open a larger view on click" },
			{ t: "toggle", k: "widget-press-motion", d: true, label: "Hover and press animation" },
			{ t: "toggle", k: "desktop-widget-stacks", d: true, label: "Stack widgets", detail: "Drop one widget onto another of the same size." },
			{ t: "toggle", k: "desktop-widget-smartstack", d: true, label: "Smart Stack", detail: "A stack shows what you usually open at this time of day. Counted only on this computer." },
			{ t: "toggle", k: "desktop-widget-island-look", d: false, label: "Black background on larger views" },
			{ t: "toggle", k: "widget-focus-clear", d: false, label: "Clear widgets during Focus" },
			{ t: "toggle", k: "screen-time", d: true, label: "Count screen time", detail: "For the Screen Time and Activity widgets. Kept on this computer." },
			{ t: "pick", k: "battery-widget-fx", d: "pulse", label: "Charging animation", opts: [["pulse", "Pulse"], ["refill", "Refill"], ["shimmer", "Shimmer"], ["ripples", "Ripples"], ["orbit", "Orbit"], ["glow", "Glow"], ["particles", "Particles"], ["sparks", "Sparks"], ["fill", "Fill"], ["off", "None"]] }
		] },
		{ title: "Internet", rows: [
			{ t: "toggle", k: "net-weather", d: true, label: "Weather" },
			{ t: "toggle", k: "net-news", d: false, label: "News", detail: "Google News." },
			{ t: "toggle", k: "net-stocks", d: false, label: "Stocks", detail: "Yahoo Finance." },
			{ t: "toggle", k: "net-gold", d: false, label: "Gold rate", detail: "Yahoo Finance, approximate." },
			{ t: "toggle", k: "net-cricket", d: false, label: "Cricket scores", detail: "ESPN." },
			{ t: "toggle", k: "net-funds", d: false, label: "Mutual fund prices", detail: "AMFI." },
			{ t: "pick", k: "weather-temp", d: "c", label: "Temperature", opts: [["c", "Celsius"], ["f", "Fahrenheit"]] },
			{ t: "pick", k: "news-region", d: "IN", label: "News region", opts: [["IN", "India"], ["US", "United States"], ["GB", "United Kingdom"], ["AU", "Australia"], ["CA", "Canada"], ["SG", "Singapore"]] },
			{ t: "pick", k: "gold-currency", d: "INR", label: "Gold rate in", opts: [["INR", "Rupees"], ["USD", "US dollars"], ["GBP", "Pounds"], ["EUR", "Euros"], ["AED", "Dirhams"]] }
		] }
	] },
	corners: { parent: "dock", name: "Hot Corners", groups: [
		{ rows: [
			{ t: "pick", k: "corner-tl", d: "off", label: "Top left", opts: CORNER },
			{ t: "pick", k: "corner-tr", d: "off", label: "Top right", opts: CORNER },
			{ t: "pick", k: "corner-bl", d: "off", label: "Bottom left", opts: CORNER },
			{ t: "pick", k: "corner-br", d: "off", label: "Bottom right", opts: CORNER }
		] },
		{ rows: [
			{ t: "pick", k: "corner-key", d: "none", label: "Hold this key too", detail: "A corner then only acts while the key is held.", opts: [["none", "None"], ["shift", "Shift"], ["ctrl", "Control"], ["alt", "Alt"]] }
		] }
	] },
	launchpad: { parent: "dock", name: "Launchpad", groups: [
		{ rows: [
			{ t: "toggle", k: "lp-hover", d: true, label: "Hover animation", detail: "Icons lift under the pointer. Off: a plain highlight." },
			{ t: "pick", k: "lp-size", d: 64, label: "Icon size", opts: [[52, "Small"], [64, "Medium"], [76, "Large"]] },
			{ t: "button", label: "Launchpad (all apps)", text: "Open Now", act: "launchpad" }
		] }
	] },

	weather: { parent: "menubar", name: "Weather & World Clock", groups: [] },
	icons: { parent: "dock", name: "App Icons", groups: [] },

	// ---------- Displays (below the built-in rows) ----------
	displays: { groups: [
		{ title: "Display", rows: [
			{ t: "pick", k: "resolution", sys: true, dyn: true, label: "Resolution" },
			{ t: "pick", k: "refresh-rate", sys: true, dyn: true, label: "Refresh rate" },
			{ t: "pick", k: "display-scale", sys: true, label: "Scale", opts: [["100", "100%"], ["125", "125%"], ["150", "150%"], ["175", "175%"], ["200", "200%"]] },
			{ t: "pick", k: "display-rotation", sys: true, label: "Rotation", opts: [["none", "Standard"], ["right", "90°"], ["inverted", "180°"], ["left", "270°"]] }
		] },
		{ title: "Night Light", rows: [
			{ t: "toggle", k: "night-light", d: false, label: "Night Light", detail: "Makes the screen warmer, which is easier on the eyes in the evening." },
			{ t: "slider", k: "night-strength", d: 50, min: 10, max: 100, label: "Strength" },
			{ t: "toggle", k: "night-schedule", d: false, label: "Night Light on a schedule" },
			{ t: "text", k: "night-on", d: "20:00", label: "Turn on at" },
			{ t: "text", k: "night-off", d: "07:00", label: "Turn off at" }
		] }
	] },

	// ---------- Menu Bar ----------
	menubar: { groups: [
		{ rows: [
			{ t: "toggle", k: "bar-show", d: true, label: "Show the menu bar" },
			{ t: "toggle", k: "bar-autohide", d: false, label: "Automatically hide and show the menu bar", needs: ["bar-show", true, true] },
			{ t: "toggle", k: "bar-menus", d: true, label: "Show the front app's menus" },
			{ t: "pick", k: "bar-screens", d: "all", label: "Show the menu bar on", opts: [["all", "All displays"], ["main", "The main display only"]] },
			{ t: "pick", k: "bar-spread", d: false, label: "Item spacing", opts: [[false, "Close together"], [true, "Spread out"]] },
			{ t: "slider", k: "bar-pad", d: 10, min: 0, max: 40, step: 1, unit: " px", label: "Space at the ends of the menu bar" },
			{ t: "toggle", k: "bar-lock", d: false, label: "Lock the menu bar's items", detail: "Items can then not be removed with a right click." },
			{ t: "toggle", k: "bar-battery-pct", d: true, label: "Show battery percentage" },
			{ t: "pick", k: "battery-icon", d: 0, label: "Battery icon", opts: [[0, "Current"], [1, "Bolt cut-out"], [2, "Green with white bolt"], [3, "Bolt beside"], [4, "Percentage inside"]] },
			{ t: "toggle", k: "bar-lenovo", d: true, label: "Charging modes in the battery menu", detail: "Conservation Mode and Rapid Charge, on laptops that have them." },
			{ t: "link", label: "Order & Icons of Other Apps", page: "barorder" }
		] },
		{ title: "Clock", rows: [
			{ t: "toggle", k: "clock-date", d: true, label: "Show the date" },
			{ t: "toggle", k: "clock-day", d: true, label: "Show the day of the week" },
			{ t: "toggle", k: "clock-seconds", d: false, label: "Show seconds" },
			{ t: "toggle", k: "clock-24h", d: false, label: "24-hour time" },
			{ t: "pick", k: "clock-click", d: "cc", label: "Clicking the time opens", opts: [["cc", "Control Centre"], ["calendar", "Calendar"], ["notifications", "Notification Centre"], ["clock", "Clock"]] },
			{ t: "pick", k: "date-click", d: "same", label: "Clicking the date opens", opts: [["same", "Same as the time"], ["cc", "Control Centre"], ["calendar", "Calendar"], ["notifications", "Notification Centre"], ["clock", "Clock"]] }
		] },
		{ title: "Show in the menu bar", rows: [
			{ t: "toggle", k: "bar-cpu", d: true, label: "CPU usage" },
			{ t: "toggle", k: "bar-ram", d: true, label: "Memory (RAM) usage" },
			{ t: "toggle", k: "bar-disk", d: false, label: "Disk usage" },
			{ t: "toggle", k: "bar-net", d: false, label: "Network speed" },
			{ t: "pick", k: "bar-net-mode", d: "both", label: "Network speed shows", opts: [["both", "Download and upload"], ["down", "Download only"], ["up", "Upload only"]] },
			{ t: "toggle", k: "bar-net-arrows", d: true, label: "Arrows next to network speed", needs: ["bar-net", true, false] },
			{ t: "toggle", k: "bar-temp", d: false, label: "Temperature" },
			{ t: "toggle", k: "bar-weather-text", d: false, label: "Weather as text with the readouts" },
			{ t: "toggle", k: "bar-weather", d: true, label: "Weather" },
			{ t: "toggle", k: "bar-worldclock", d: true, label: "World Clock" },
			{ t: "toggle", k: "bar-calendar", d: true, label: "Calendar" },
			{ t: "toggle", k: "bar-bt", d: true, label: "Bluetooth" },
			{ t: "toggle", k: "bar-sound", d: true, label: "Sound" },
			{ t: "toggle", k: "bar-network", d: true, label: "Wi-Fi or network" },
			{ t: "toggle", k: "bar-battery", d: true, label: "Battery" },
			{ t: "toggle", k: "bar-search", d: true, label: "Spotlight" },
			{ t: "toggle", k: "bar-cc", d: true, label: "Control Centre" },
			{ t: "toggle", k: "bar-bell", d: true, label: "Notification Centre" }
		] },
		{ rows: [ { t: "link", label: "Weather & World Clock", page: "weather" } ] },
		{ title: "Control Centre", rows: [
			{ t: "toggle", k: "cc-privacy", d: true, label: "Show when an app uses the microphone", detail: "An orange dot in the menu bar." },
			{ t: "button", label: "Put the tiles back as they were", text: "Reset Control Centre", act: "resetControlCentre" },
			{ t: "toggle", k: "cc-icon-anim", d: true, label: "Animate icons", detail: "Icons move when their button is clicked." }
		] }
	] },

	barorder: { parent: "menubar", name: "Order & Icons of Other Apps", groups: [] },

	spotlight: { groups: [
		{ rows: [
			{ t: "toggle", k: "spot-apps", d: true, label: "Applications" },
			{ t: "toggle", k: "spot-files", d: true, label: "Files and folders" },
			{ t: "toggle", k: "spot-settings", d: true, label: "System Settings" },
			{ t: "toggle", k: "spot-calc", d: true, label: "Calculator" },
			{ t: "toggle", k: "spot-web", d: true, label: "Search the web" }
		] },
		{ rows: [ { t: "link", label: "Keyboard Shortcuts", page: "shortcuts" } ] }
	] },

	// ---------- Notifications, Sound, Focus ----------
	notifications: { groups: [
		{ rows: [
			{ t: "toggle", k: "notif-on", d: true, label: "Show notifications" },
			{ t: "toggle", k: "notif-sound", d: true, label: "Play a sound for notifications" },
			{ t: "toggle", k: "notif-lock", d: false, label: "Show notifications on the lock screen" },
			{ t: "pick", k: "notif-time", d: 5, label: "Banners stay for", opts: [[3, "3 seconds"], [5, "5 seconds"], [8, "8 seconds"], [15, "15 seconds"]] }
		] }
	] },
	sound: { groups: [
		{ title: "Sound Effects", rows: [
			{ t: "toggle", k: "sound-startup", d: true, label: "Play a sound on startup" },
			{ t: "toggle", k: "sound-feedback", d: true, label: "Play feedback when volume is changed" }
		] }
	] },
	focus: { groups: [] },
	screentime: { groups: [] },

	// ---------- Lock Screen ----------
	lock: { groups: [
		{ rows: [
			{ t: "button", label: "Lock the screen now", detail: "You can also press Super + L.", text: "Lock Now", act: "lock" },
			{ t: "pick", k: "lock-after", d: 0, label: "Lock the screen when inactive for", opts: MINUTES },
			{ t: "pick", k: "display-off-after", d: 0, label: "Turn the display off when inactive for", opts: MINUTES },
			{ t: "toggle", k: "lock-sleep", d: true, label: "Ask for the password after sleep" },
			{ t: "toggle", k: "lock-clock-24h", d: false, label: "24-hour clock on the lock screen" },
			{ t: "toggle", k: "lock-blur", d: true, label: "Blur the wallpaper on the lock screen" },
			{ t: "text", k: "lock-message", d: "", label: "Message on the lock screen" }
		] }
	] },

	privacy: { groups: [
		{ title: "Security", rows: [
			{ t: "toggle", k: "firewall", sys: true, label: "Firewall", detail: "Blocks incoming connections that no app asked for. Asks for your password." }
		] },
		{ title: "Privacy", rows: [
			{ t: "toggle", k: "privacy-recents", d: true, label: "Keep a list of recent files" },
			{ t: "button", label: "Recent files and searches", text: "Clear History", act: "clearRecents" },
			{ t: "info", label: "Diagnostics", value: "WacOS sends nothing" }
		] }
	] },
	password: { groups: [
		{ rows: [
			{ t: "toggle", k: "lock-sleep", d: true, label: "Ask for the password after sleep" },
			{ t: "button", label: "Lock the screen", text: "Lock Now", act: "lock" }
		] }
	] },
	users: { groups: [] },

	games: { groups: [
		{ rows: [
			{ t: "toggle", k: "game-quiet", d: true, label: "Silence notifications while a game is in full screen" },
			{ t: "info", label: "Game Mode", value: "On while a game asks for it (Feral GameMode)" }
		] }
	] },
	icloud: { groups: [
		{ rows: [
			{ t: "button", label: "iCloud on the web", detail: "Mail, Photos, Drive and Notes in the browser. Apple has no iCloud app for this system.", text: "Open", run: ["xdg-open", "https://www.icloud.com"] },
			{ t: "button", label: "iCloud Drive", text: "Open", run: ["xdg-open", "https://www.icloud.com/iclouddrive"] },
			{ t: "button", label: "OneDrive", text: "Open", run: ["xdg-open", "https://onedrive.live.com"] }
		] }
	] },
	accounts: { groups: [
		{ rows: [
			{ t: "button", label: "Apple Account", text: "Open", run: ["xdg-open", "https://account.apple.com"] },
			{ t: "button", label: "Google Account", text: "Open", run: ["xdg-open", "https://myaccount.google.com"] },
			{ t: "button", label: "Microsoft account", text: "Open", run: ["xdg-open", "https://account.microsoft.com"] }
		] }
	] },

	// ---------- Keyboard, Trackpad ----------
	keyboard: { groups: [
		{ rows: [
			{ t: "link", label: "Dictation", page: "dictation" },
			{ t: "slider", k: "key-repeat-rate", sys: true, min: 2, max: 60, step: 1, label: "Key repeat rate", detail: "Repeats a second while a key is held." },
			{ t: "slider", k: "key-repeat-delay", sys: true, min: 150, max: 1200, step: 10, label: "Delay until repeat", detail: "Shorter on the left." },
			{ t: "link", label: "Keyboard Languages", page: "layouts" },
			{ t: "link", label: "Keyboard Shortcuts", page: "shortcuts" }
		] },
		{ rows: [ { t: "link", label: "Mouse", page: "mouse" } ] }
	] },
	layouts: { parent: "keyboard", name: "Keyboard Languages", groups: [] },
	shortcuts: { parent: "keyboard", name: "Keyboard Shortcuts", groups: [] },
	mouse: { parent: "keyboard", name: "Mouse", groups: [
		{ rows: [
			{ t: "slider", k: "mouse-speed", sys: true, min: -1, max: 1, label: "Pointer speed" },
			{ t: "toggle", k: "mouse-left-handed", sys: true, label: "Primary button on the right", detail: "For left-handed use." },
			{ t: "toggle", k: "mouse-natural", sys: true, label: "Natural scrolling" },
			{ t: "toggle", k: "mouse-accel", sys: true, label: "Pointer acceleration", detail: "The pointer moves further when the mouse moves faster." },
			{ t: "slider", k: "mouse-scroll", sys: true, min: 0.2, max: 3, label: "Scroll speed" },
			{ t: "toggle", k: "mouse-middle", sys: true, label: "Press both buttons for a middle click" }
		] }
	] },
	trackpad: { groups: [
		{ title: "Point & Click", rows: [
			{ t: "toggle", k: "pad-on", sys: true, label: "Trackpad" },
			{ t: "slider", k: "pad-speed", sys: true, min: -1, max: 1, label: "Tracking speed" },
			{ t: "toggle", k: "pad-tap", sys: true, label: "Tap to click" },
			{ t: "toggle", k: "pad-two-finger-click", sys: true, label: "Secondary click with two fingers" },
			{ t: "toggle", k: "pad-corner-click", sys: true, label: "Click bottom-right corner to right-click" },
			{ t: "toggle", k: "pad-typing", sys: true, label: "Ignore the trackpad while typing" },
			{ t: "toggle", k: "pad-accel", sys: true, label: "Pointer acceleration" },
			{ t: "toggle", k: "pad-drag", sys: true, label: "Tap and drag", detail: "Tap, then touch again and move to drag." },
			{ t: "toggle", k: "pad-drag-lock", sys: true, label: "Keep dragging when the finger is lifted", detail: "Tap once more to let go." }
		] },
		{ title: "Gestures", rows: [
			{ t: "toggle", k: "ges-mission", d: true, label: "Mission Control", detail: "Swipe up with three fingers." },
			{ t: "toggle", k: "ges-expose", d: true, label: "App Exposé", detail: "Swipe down with three fingers." },
			{ t: "toggle", k: "ges-next-app", d: true, label: "Swipe between apps", detail: "Swipe left or right with three fingers." },
			{ t: "toggle", k: "ges-launchpad", d: true, label: "Applications", detail: "Pinch with four fingers." },
			{ t: "toggle", k: "ges-desktop", d: true, label: "Show Desktop", detail: "Spread four fingers apart." },
			{ t: "toggle", k: "ges-stage", d: true, label: "Stage Manager", detail: "Swipe up with five fingers." }
		] },
		{ title: "Scroll & Zoom", rows: [
			{ t: "toggle", k: "pad-natural", sys: true, label: "Natural scrolling" },
			{ t: "toggle", k: "pad-two-finger-scroll", sys: true, label: "Scroll with two fingers" },
			{ t: "slider", k: "pad-scroll", sys: true, min: 0.2, max: 3, label: "Scroll speed" }
		] },
		{ title: "More Gestures", rows: [
			{ t: "info", label: "Swipe up with three fingers", value: "Mission Control" },
			{ t: "info", label: "Swipe sideways with three fingers", value: "Switch desktops" },
			{ t: "link", label: "Hot Corners", page: "corners" }
		] }
	] },
	printers: { groups: [
		{ rows: [
			{ t: "button", label: "Add a printer or scanner", detail: "Opens the printing service's page, where printers on the network and on USB are listed.", text: "Add…", run: ["xdg-open", "http://localhost:631/admin"] }
		] }
	] }	,
	// ---------- Wallpaper and Screen Saver (drawn by settings/PageWallpaper.qml and PageSaver.qml) ----------
	"wallpaper-auto": { parent: "wallpaper", name: "Auto Change", groups: [] },
	"wallpaper-online": { parent: "wallpaper", name: "Online Gallery", groups: [] },
	"wallpaper-aerial": { parent: "wallpaper", name: "Moving Wallpapers", groups: [] },
	"wallpaper-location": { parent: "wallpaper", name: "Download Location", groups: [] },
	"wallpaper-credits": { parent: "wallpaper", name: "Credits", groups: [] },
	"screensaver": { parent: "wallpaper", name: "Screen Saver", groups: [] },
	"screensaver-standby": { parent: "screensaver", name: "StandBy", groups: [] },
	"screensaver-media": { parent: "screensaver", name: "Photos and Videos", groups: [] }
}

// The card at the top of a page: what the page is for.
var heads = {
	general: "Manage your overall setup and preferences for WacOS, such as software updates, language, storage and more.",
	wifi: "Set up Wi-Fi to wirelessly connect your computer to the internet. Turn on Wi-Fi, then choose a network to join.",
	bluetooth: "Connect to accessories you can use for activities such as streaming music, typing and gaming.",
	accessibility: "Personalise your computer in ways that work best for you with features for vision, hearing and motor.",
	privacy: "Control which apps can use your location, camera, microphone and files, and manage this computer's protection.",
	vpn: "Keep your connection private, or reach the network of your work or school.",
	screentime: "See how long you use this computer and each app, and set limits.",
	spotlight: "Search apps, files and settings from anywhere with one shortcut.",
	focus: "Focus on what you are doing by silencing notifications.",
	password: "Choose how you sign in to this computer and how it is locked.",
	games: "Game Mode and controllers for the games on this computer.",
	icloud: "Reach your cloud folders from this computer.",
	accounts: "The accounts this computer knows for mail, contacts and calendars.",
	reset: "Put your settings back to how they were, or install WacOS on this computer.",
	mac: "Run apps made for the Mac. Install them the way you would on a Mac.",
	windows: "Run apps and games made for Windows.",
	android: "Run apps and games made for Android."
}
// Icon and colour of the pages that are not in the sidebar.
var faces = {
	about: ["info", "#8e8e93"], update: ["restart", "#8e8e93"], storage: ["disk", "#8e8e93"], datetime: ["clock", "#2f7bf6"],
	sharing: ["airdrop", "#2f7bf6"], finder: ["files", "#2f7bf6"], reset: ["rotate", "#8e8e93"], corners: ["expand", "#2f7bf6"],
	launchpad: ["apps", "#8e8e93"], mouse: ["pin", "#8e8e93"], login: ["apps", "#2f7bf6"], address: ["web", "#2f7bf6"], hotspot: ["wifi", "#34c759"], usage: ["web", "#8e8e93"], proxy: ["web", "#8e8e93"],
	defaults: ["apps", "#8e8e93"], autoplay: ["disk", "#2f7bf6"], backup: ["rotate", "#34c759"], startup: ["disk", "#8e8e93"], advanced: ["settings", "#8e8e93"],
	details: ["shield", "#34c759"], barorder: ["menubar", "#8e8e93"], layouts: ["keyboard", "#2f7bf6"], shortcuts: ["keyboard", "#8e8e93"], capture: ["photos", "#30b0c7"],
	"wallpaper-auto": ["rotate", "#30b0c7"], "wallpaper-online": ["web", "#30b0c7"], "wallpaper-aerial": ["photos", "#30b0c7"],
	"wallpaper-location": ["disk", "#30b0c7"], "wallpaper-credits": ["info", "#8e8e93"],
	weather: ["sun", "#2f7bf6"], icons: ["apps", "#bf5af2"],
	screensaver: ["photos", "#5e5ce6"], "screensaver-standby": ["clock", "#5e5ce6"], "screensaver-media": ["photos", "#5e5ce6"]
}
// The hand-made part of a page: a file in shell/settings/.
var files = {
	wifi: "PageWifi.qml", bluetooth: "PageBluetooth.qml", network: "PageNetwork.qml", battery: "PageBattery.qml",
	appearance: "PageAppearance.qml", dock: "PageDock.qml", displays: "PageDisplays.qml", wallpaper: "PageWallpaper.qml",
	notifications: "PageNotifications.qml", sound: "PageSound.qml", focus: "PageFocus.qml", mac: "PageMac.qml",
	windows: "PageWindows.qml", android: "PageAndroid.qml", about: "PageAbout.qml", users: "PageUsers.qml",
	storage: "PageStorage.qml", update: "PageUpdate.qml", printers: "PagePrinters.qml",
	vpn: "PageVpn.qml", screentime: "PageTime.qml", password: "PagePassword.qml", lock: "PageLock.qml", games: "PageGames.qml", address: "PageAddress.qml",
	hotspot: "PageHotspot.qml", usage: "PageUsage.qml", login: "PageLogin.qml", backup: "PageBackup.qml", startup: "PageStartup.qml",
	advanced: "PageAdvanced.qml", details: "PageDetails.qml", barorder: "PageBarOrder.qml", layouts: "PageLayouts.qml", shortcuts: "PageShortcuts.qml", capture: "PageCapture.qml",
	"wallpaper-auto": "PageWallpaper.qml", "wallpaper-online": "PageWallpaper.qml", "wallpaper-aerial": "PageWallpaper.qml",
	"wallpaper-location": "PageWallpaper.qml", "wallpaper-credits": "PageWallpaper.qml",
	weather: "PageWeather.qml", icons: "PageIcons.qml",
	screensaver: "PageSaver.qml", "screensaver-standby": "PageSaver.qml", "screensaver-media": "PageSaver.qml"
}
// What the hand-made parts hold, so that search finds it.
var extra = {
	wifi: ["Wi-Fi", "Networks", "Password of a network"], bluetooth: ["Bluetooth", "Devices", "Pair a device"], network: ["IP address", "Computer name"],
	battery: ["Battery level", "Power source", "Energy mode"], appearance: ["Light or dark appearance", "Accent colour", "Settings style", "Liquid Glass", "Clear or tinted glass", "Edge bending", "Glass in app windows", "Glass rim"],
	dock: ["Dock size", "Magnification", "Show widgets on the desktop"], displays: ["Brightness", "Resolution", "Main display", "Mirror displays", "Arrange displays", "HDR", "Colour profile"], wallpaper: ["Wallpaper", "Screen saver", "Moving wallpapers", "Colours", "Fill screen"],
	"wallpaper-auto": ["Change the wallpaper automatically"], "wallpaper-online": ["Online gallery"], "wallpaper-aerial": ["Moving wallpaper downloads"],
	screensaver: ["Start after being idle", "Screen saver style"], "screensaver-standby": ["StandBy screens", "Clock faces"], "screensaver-media": ["Photo folder", "Video folder"],
	notifications: ["Clear all notifications"], sound: ["Output volume", "Mute", "Output device", "Microphone"], focus: ["Do Not Disturb"],
	mac: ["Install a Mac app"], windows: ["Install a Windows app"], android: ["Install an Android app"], about: ["Processor", "Memory", "Graphics"],
	users: ["Add a user", "Your name", "Your picture", "Delete a user"], vpn: ["VPN connections", "Import a VPN file", "WireGuard", "OpenVPN"],
	screentime: ["Time spent in apps", "App limits"], password: ["Change password"], lock: ["Lock screen picture"], games: ["Controllers"],
	address: ["IP address", "DNS servers", "Router"], hotspot: ["Share the internet connection"], usage: ["Data used", "Metered connection"],
	login: ["Open at login", "Remove an app"], backup: ["Back up settings", "Restore settings"], startup: ["Restart to startup options"],
	advanced: ["Restart the desktop"], details: ["Serial number", "Warranty"], barorder: ["Order of menu bar items"], layouts: ["Add a keyboard language"],
	shortcuts: ["Spotlight", "Launchpad", "Mission Control", "Screenshot", "Force quit"], capture: ["Screenshot folder", "Recording folder"],
	weather: ["City", "Temperature", "Wind speed", "World clock cities"], icons: ["Custom icon pack", "Original icons"],
	storage: ["Free space", "Size of your folders"], update: ["Check for updates"], printers: ["Printers"]
}

function entry(id) { for (var i = 0; i < sidebar.length; i++) if (sidebar[i].id === id) return sidebar[i]; return null }
function face(id) {
	var e = entry(id)
	if (e) return { icon: e.icon, tint: e.tint }
	return faces[id] ? { icon: faces[id][0], tint: faces[id][1] } : null
}
function page(id) { return pages[id] || { groups: [] } }
function title(id) {
	if (pages[id] && pages[id].name) return pages[id].name
	var e = entry(id)
	if (e) return e.name
	return ({ about: "About", update: "Software Update", storage: "Storage", capture: "Screenshots & Recording" })[id] || "Settings"
}
function parentOf(id) {
	if (pages[id] && pages[id].parent) return pages[id].parent
	return ({ about: "general", update: "general", storage: "general", capture: "general" })[id] || ""
}
function rootOf(id) { for (var i = 0; i < 6 && parentOf(id); i++) id = parentOf(id); return id }
// "General > Storage": where a page is.
function path(id) { var p = parentOf(id); return p ? path(p) + " › " + title(id) : title(id) }
// Pages with an option that matches every word of the query, best first: [{ page, name, rows: [{ label, detail }] }].
function search(query) {
	var words = query.toLowerCase().split(/\s+/).filter(function (w) { return w })
	if (!words.length) return []
	function hit(text) { text = text.toLowerCase(); return words.every(function (w) { return text.indexOf(w) >= 0 }) }
	var ids = [], out = []
	sidebar.forEach(function (e) { ids.push(e.id) })
	for (var id in pages) if (ids.indexOf(id) < 0) ids.push(id)
	for (var f in files) if (ids.indexOf(f) < 0) ids.push(f)
	ids.forEach(function (id) {
		var name = title(id), rows = [], named = hit(name)
		;(extra[id] || []).forEach(function (l) { if (named || hit(name + " " + l) && !hit(name)) rows.push({ label: l }) })
		page(id).groups.forEach(function (g) { g.rows.forEach(function (r) {
			if (r.t === "link") return
			if (named || hit(r.label + " " + (r.detail || "") + " " + (g.title || ""))) rows.push({ label: r.label, detail: r.detail })
		}) })
		if (rows.length || named) out.push({ page: id, name: path(id), named: named, rows: rows.length ? rows.slice(0, 12) : [{ label: name }] })
	})
	out.sort(function (a, b) { return (b.named ? 1 : 0) - (a.named ? 1 : 0) })
	return out
}

for (var k in Island.pages) pages[k] = Island.pages[k]
for (var h in Island.heads) heads[h] = Island.heads[h]
for (var f in Island.faces) faces[f] = Island.faces[f]

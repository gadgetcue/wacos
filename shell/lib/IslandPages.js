.pragma library

// Settings pages for the Dynamic Island, Siri and dictation. Same row format as SettingsPages.js.
var pages = {
	"island": { groups: [
		{ rows: [
			{ t: "button", label: "Open the Dynamic Island", text: "Open", run: ["qs", "-p", "/usr/share/wacos/shell", "ipc", "call", "island", "toggle"] },
			{ t: "pick", k: "island-behaviour", d: "macdock", label: "Opening the Island", opts: [["macdock", "On hover (MacDock)"], ["macos", "On click (macOS)"]] },
			{ t: "pick", k: "island-layout", d: "macdock", label: "Layout", opts: [["macdock", "MacDock"], ["classic", "Classic"]] },
			{ t: "pick", k: "island-glass", d: "frosted", label: "Glass", opts: [["liquid", "Liquid"], ["frosted", "Frosted"], ["off", "Off"]] },
			{ t: "slider", k: "island-size", d: 100, label: "Size", min: 80, max: 150, step: 5, unit: "%" },
			{ t: "pick", k: "island-tile-size", d: "medium", label: "Tile size", opts: [["small", "Small"], ["medium", "Medium"], ["large", "Large"]] },
			{ t: "pick", k: "island-monitor", d: "0", label: "Island display", opts: [["0", "Main display"], ["1", "Second display"], ["2", "Third display"]] },
			{ t: "toggle", k: "island-weather-idle", d: false, label: "Weather beside the idle Island" },
			{ t: "toggle", k: "island-note-pill", d: true, label: "Quick note button" },
			{ t: "toggle", k: "spot-island", d: false, label: "Search opens in the Island" },
			{ t: "text", k: "island-places", d: "", label: "Card for each Wi-Fi network", detail: "Such as Office=calendar, Home=media" },
			{ t: "text", k: "island-music-app", d: "", label: "Music app", detail: "Opened by Play when nothing is playing" },
			{ t: "link", label: "Focus modes", page: "island-focus" },
			{ t: "pick", k: "island-idle-shape", d: "pill", label: "When nothing is happening", opts: [["dot", "Dot"], ["pill", "Pill"], ["time", "Time"], ["hidden", "Hidden"]] }
		] },
		{ title: "Top of the opened Island", rows: [
			{ t: "toggle", k: "island-top-clock", d: true, label: "Clock and date" },
			{ t: "toggle", k: "island-top-battery", d: true, label: "Battery" },
			{ t: "toggle", k: "island-np-strip", d: true, label: "Now Playing strip" },
			{ t: "toggle", k: "island-tabbar", d: true, label: "Tab bar" },
			{ t: "toggle", k: "island-tab-labels", d: false, label: "Always show tab names" },
			{ t: "toggle", k: "island-open-alerts", d: true, label: "Open on a chosen tab" },
			{ t: "pick", k: "island-tab-default", d: "alerts", label: "Opening tab", opts: [["alerts", "Alerts"], ["nowplaying", "Playing"], ["timer", "Focus"], ["stopwatch", "Timers"], ["clipboard", "Clipboard"], ["files", "Files"], ["apps", "Apps"], ["weather", "Weather"], ["calendar", "Calendar"], ["activity", "Activity"], ["battery", "Battery"], ["note", "Note"], ["controls", "Controls"], ["worldclock", "Clock"]] },
			{ t: "text", k: "island-tabs", d: "", label: "Tab order", detail: "Names in order, separated by commas. Put - before one to hide it." }
		] },
		{ rows: [
			{ t: "link", label: "Smart Stack and cards", page: "island-widgets" },
			{ t: "link", label: "Tools, teleprompter, sports and stocks", page: "island-tools" },
			{ t: "link", label: "Now Playing", page: "island-media" },
			{ t: "link", label: "Alerts", page: "island-alerts" },
			{ t: "link", label: "Pop-ups", page: "island-popups" },
			{ t: "link", label: "Gestures and shortcuts", page: "island-gestures" },
			{ t: "link", label: "Internet", page: "island-internet" },
			{ t: "link", label: "Focus, habits and extras", page: "island-extras" }
		] }
	] },
	"island-widgets": { parent: "island", name: "Smart Stack and cards", groups: [
		{ rows: [
			{ t: "toggle", k: "island-stack", d: true, label: "Smart Stack" },
			{ t: "toggle", k: "island-stack-depth", d: true, label: "Show the cards waiting behind" },
			{ t: "pick", k: "island-rows", d: 1, label: "Rows of cards", opts: [[1, "1"], [2, "2"], [3, "3"]] },
			{ t: "text", k: "island-row2", d: "rings,tools,system", label: "Cards on the second row" },
			{ t: "text", k: "island-row3", d: "controls,multitimer,weather", label: "Cards on the third row" },
			{ t: "toggle", k: "island-smart-rotate", d: false, label: "Rotate by itself" },
			{ t: "toggle", k: "island-suggestions", d: true, label: "Start on the card that matters now" },
			{ t: "pick", k: "island-tint", d: "none", label: "Card colour", opts: [["none", "None"], ["wallpaper", "Accent"], ["blue", "Blue"], ["green", "Green"], ["orange", "Orange"], ["pink", "Pink"], ["purple", "Purple"], ["teal", "Teal"]] },
			{ t: "info", label: "Order, hiding and colour per card", value: "Open the Island and press the pencil" }
		] },
		{ title: "Cards", rows: [
			{ t: "toggle", k: "island-calendar", d: true, label: "Calendar" },
			{ t: "toggle", k: "island-ics", d: false, label: "Read a calendar file" },
			{ t: "text", k: "island-ics-path", d: "", label: "Calendar file (.ics)" },
			{ t: "toggle", k: "island-weather", d: true, label: "Weather" },
			{ t: "toggle", k: "island-worldclock", d: true, label: "World clock" },
			{ t: "text", k: "island-clocks", d: "London=Europe/London,New York=America/New_York,Tokyo=Asia/Tokyo", label: "Clocks", detail: "Name=Zone, separated by commas" },
			{ t: "toggle", k: "island-notes", d: true, label: "Reminders and Quick Note" },
			{ t: "toggle", k: "island-screenshot", d: true, label: "Screenshot" },
			{ t: "toggle", k: "island-toggles", d: true, label: "Tools" },
			{ t: "toggle", k: "island-battery", d: true, label: "Batteries" },
			{ t: "toggle", k: "island-glance", d: true, label: "System activity" },
			{ t: "toggle", k: "island-gpu", d: true, label: "Show temperature" },
			{ t: "toggle", k: "island-storage-categories", d: true, label: "Storage" },
			{ t: "toggle", k: "island-network", d: true, label: "Connectivity" },
			{ t: "toggle", k: "island-month", d: true, label: "Month calendar" },
			{ t: "toggle", k: "island-sun", d: true, label: "Sunrise and sunset" },
			{ t: "toggle", k: "island-moon", d: true, label: "Moon phase" },
			{ t: "toggle", k: "island-yearprogress", d: true, label: "Time progress" },
			{ t: "toggle", k: "island-countdown", d: true, label: "Countdown" },
			{ t: "toggle", k: "island-calc", d: true, label: "Calculator and converter" },
			{ t: "toggle", k: "island-recentfiles", d: true, label: "Recent files" },
			{ t: "toggle", k: "island-liveactivity", d: true, label: "Your own live activity" },
			{ t: "toggle", k: "island-multitimer", d: true, label: "Timers and laps" },
			{ t: "toggle", k: "island-shotstrip", d: true, label: "Recent screenshots" },
			{ t: "toggle", k: "island-controls", d: true, label: "Controls" },
			{ t: "toggle", k: "island-siri", d: true, label: "Siri" },
			{ t: "toggle", k: "island-search", d: true, label: "Search" },
			{ t: "toggle", k: "island-translate", d: true, label: "Translate and currency" },
			{ t: "toggle", k: "screentime-on", d: true, label: "Screen Time (needs its widget)" },
			{ t: "toggle", k: "aiusage-on", d: true, label: "AI Usage (needs its widget)" }
		] }
	] },
	"island-media": { parent: "island", name: "Now Playing", groups: [
		{ rows: [
			{ t: "toggle", k: "island-media", d: true, label: "Now Playing" },
			{ t: "toggle", k: "island-pop-track", d: true, label: "Show a new track" },
			{ t: "toggle", k: "island-lyrics", d: true, label: "Lyrics", detail: "Needs internet features" },
			{ t: "toggle", k: "island-lyrics-pill", d: true, label: "Sung line in the closed Island" },
			{ t: "text", k: "island-music-app", d: "", label: "Music app", detail: "App id to open when nothing plays" }
		] }
	] },
	"island-alerts": { parent: "island", name: "Alerts", groups: [
		{ rows: [
			{ t: "pick", k: "notif-style", d: "island", label: "Show notifications in", opts: [["island", "Island"], ["banner", "Banner"], ["both", "Both"]] },
			{ t: "text", k: "island-glow-apps", d: "", label: "Glow for these apps", detail: "App names, separated by commas" },
			{ t: "toggle", k: "island-notifs", d: true, label: "Alerts in the Island" },
			{ t: "toggle", k: "island-notifs-group", d: true, label: "Group by app" },
			{ t: "toggle", k: "island-notifs-stack", d: true, label: "Stack a group" },
			{ t: "toggle", k: "island-sender-photos", d: true, label: "Sender photos" },
			{ t: "toggle", k: "island-initials-avatar", d: true, label: "Initials for people" },
			{ t: "toggle", k: "island-quicklook", d: true, label: "Show more and actions on hover" },
			{ t: "toggle", k: "island-snooze", d: true, label: "Snooze" }
		] },
		{ title: "Live activities", rows: [
			{ t: "toggle", k: "island-activities", d: true, label: "Live activities" },
			{ t: "toggle", k: "island-timer", d: true, label: "Timer" },
			{ t: "toggle", k: "island-downloads", d: true, label: "Downloads" },
			{ t: "toggle", k: "island-copyprogress", d: true, label: "Copy progress" },
			{ t: "toggle", k: "island-meeting", d: true, label: "Calls" },
			{ t: "toggle", k: "island-capture", d: true, label: "Screen recording" },
			{ t: "toggle", k: "island-privacy", d: true, label: "Microphone, camera and screen use" },
			{ t: "toggle", k: "island-privacy-apps", d: true, label: "Name the app" }
		] }
	] },
	"island-popups": { parent: "island", name: "Pop-ups", groups: [
		{ title: "Sound and screen", rows: [
			{ t: "toggle", k: "island-volume", d: true, label: "Volume" },
			{ t: "toggle", k: "island-brightness", d: true, label: "Brightness" },
			{ t: "toggle", k: "island-devpop-audio", d: true, label: "Sound output changed" },
			{ t: "toggle", k: "island-pop-micmute", d: true, label: "Microphone muted" }
		] },
		{ title: "Power", rows: [
			{ t: "toggle", k: "island-power", d: true, label: "Charger connected or removed" },
			{ t: "pick", k: "island-charge-fx", d: "particles", label: "Charging animation", opts: [["particles", "Particles"], ["pulse", "Pulse"], ["ripples", "Ripples"], ["sparks", "Sparks"], ["orbit", "Orbit"], ["glow", "Glow"], ["off", "Off"]] },
			{ t: "toggle", k: "island-lowbattery", d: true, label: "Low battery" },
			{ t: "toggle", k: "island-battery-10", d: true, label: "Very low battery" },
			{ t: "toggle", k: "island-pop-full", d: true, label: "Fully charged" }
		] },
		{ title: "Devices and network", rows: [
			{ t: "toggle", k: "island-devpop-bt", d: true, label: "Bluetooth devices" },
			{ t: "toggle", k: "island-devpop-battery", d: true, label: "Bluetooth battery" },
			{ t: "toggle", k: "island-pop-wifi", d: true, label: "Wi-Fi" },
			{ t: "toggle", k: "island-pop-vpn", d: true, label: "VPN" },
			{ t: "toggle", k: "island-pop-airplane", d: true, label: "Airplane Mode" },
			{ t: "toggle", k: "island-pop-usb", d: true, label: "USB devices" },
			{ t: "toggle", k: "island-pop-drive", d: true, label: "External drives" }
		] },
		{ title: "Actions", rows: [
			{ t: "toggle", k: "island-locks", d: true, label: "Caps Lock and Num Lock" },
			{ t: "toggle", k: "island-dndpop", d: true, label: "Do Not Disturb" },
			{ t: "toggle", k: "island-copypop", d: true, label: "Copied" },
			{ t: "toggle", k: "island-pop-screenshot", d: true, label: "Screenshot" },
			{ t: "toggle", k: "island-pop-recording", d: true, label: "Recording" },
			{ t: "toggle", k: "island-pop-layout", d: true, label: "Keyboard layout" },
			{ t: "toggle", k: "island-load-alert", d: true, label: "High processor load" },
			{ t: "toggle", k: "island-sounds", d: false, label: "Pop-up sounds" },
			{ t: "toggle", k: "island-mac-sounds", d: true, label: "Timer chime" }
		] }
	] },
	"island-gestures": { parent: "island", name: "Gestures and shortcuts", groups: [
		{ rows: [
			{ t: "toggle", k: "island-gestures", d: true, label: "Scroll down to open, up to close" },
			{ t: "toggle", k: "island-gesture-natural", d: true, label: "Natural direction" },
			{ t: "toggle", k: "island-pinch", d: true, label: "Pinch" },
			{ t: "toggle", k: "island-quickbar", d: true, label: "Hold for quick actions" },
			{ t: "toggle", k: "island-tap-pulse", d: true, label: "Pulse when tapped" },
			{ t: "toggle", k: "island-shelf", d: true, label: "Drop files on the Island" },
			{ t: "toggle", k: "island-actions", d: true, label: "Actions for dropped files" },
			{ t: "toggle", k: "island-share", d: true, label: "Share dropped files" },
			{ t: "toggle", k: "island-clipboard", d: false, label: "Clipboard history" },
			{ t: "toggle", k: "island-clippins", d: true, label: "Pin clipboard items" },
			{ t: "toggle", k: "island-pinned", d: true, label: "Pinned apps tab" }
		] },
		{ title: "Shortcuts", rows: [
			{ t: "info", label: "Open the Island", value: "Super + I" },
			{ t: "info", label: "Quick Note", value: "Super + N" },
			{ t: "info", label: "Calculator", value: "Super + Shift + C" },
			{ t: "info", label: "Siri", value: "Super + S" },
			{ t: "info", label: "Dictation", value: "Ctrl + Alt + D" }
		] }
	] },
	"island-internet": { parent: "island", name: "Internet", groups: [
		{ rows: [
			{ t: "toggle", k: "island-net", d: false, label: "Allow internet features", detail: "Lyrics, translate and currency" },
			{ t: "text", k: "island-translate-from", d: "en", label: "Translate from" },
			{ t: "text", k: "island-translate-to", d: "es", label: "Translate to" }
		] }
	] },
	"island-extras": { parent: "island", name: "Focus and habits", groups: [
		{ title: "Focus", rows: [
			{ t: "toggle", k: "island-dnd", d: true, label: "Do Not Disturb button" },
			{ t: "toggle", k: "island-pomodoro", d: true, label: "Pomodoro" },
			{ t: "slider", k: "island-pomo-focus", d: 25, label: "Focus (minutes)", min: 5, max: 90, step: 5 },
			{ t: "slider", k: "island-pomo-break", d: 5, label: "Break (minutes)", min: 1, max: 30, step: 1 },
			{ t: "slider", k: "island-focus-goal", d: 120, label: "Daily focus goal (minutes)", min: 30, max: 480, step: 5 }
		] },
		{ title: "Habits", rows: [
			{ t: "toggle", k: "island-rings", d: true, label: "Rings" },
			{ t: "toggle", k: "island-water", d: false, label: "Water reminder" },
			{ t: "slider", k: "island-water-every", d: 60, label: "Every (minutes)", min: 15, max: 180, step: 5 },
			{ t: "slider", k: "island-water-goal", d: 8, label: "Glasses a day", min: 1, max: 16, step: 1 },
			{ t: "toggle", k: "island-stand", d: false, label: "Stand reminder" },
			{ t: "slider", k: "island-stand-every", d: 45, label: "Every (minutes)", min: 15, max: 120, step: 5 }
		] }
	] },
	"island-tools": { parent: "island", name: "Tools and cards", groups: [
		{ title: "Screen and pictures", rows: [
			{ t: "toggle", k: "island-picker", d: true, label: "Colour picker" },
			{ t: "toggle", k: "island-ocr", d: true, label: "Copy text from the screen" },
			{ t: "toggle", k: "island-imgconvert", d: false, label: "Picture converter" },
			{ t: "toggle", k: "island-imgreduce", d: false, label: "Picture shrinker" },
			{ t: "toggle", k: "island-timezones", d: true, label: "Time zones in the calculator", detail: "Try: 14:30 ist in pst" }
		] },
		{ title: "Teleprompter", rows: [
			{ t: "toggle", k: "island-prompter", d: true, label: "Teleprompter card" },
			{ t: "button", label: "Read the script now", text: "Open", run: ["qs", "-p", "/usr/share/wacos/shell", "ipc", "call", "island", "prompter"] },
			{ t: "slider", k: "island-prompter-size", d: 20, label: "Text size", min: 14, max: 34, step: 1 }
		] },
		{ title: "Sports and stocks (use the internet)", rows: [
			{ t: "toggle", k: "island-sports", d: false, label: "Sports score pop-ups" },
			{ t: "pick", k: "island-sports-league", d: "soccer/eng.1", label: "League", opts: [["soccer/eng.1", "Premier League"], ["soccer/esp.1", "La Liga"], ["basketball/nba", "NBA"], ["football/nfl", "NFL"], ["hockey/nhl", "NHL"], ["baseball/mlb", "MLB"]] },
			{ t: "text", k: "island-sports-team", d: "", label: "Team" },
			{ t: "toggle", k: "island-stocks", d: false, label: "Watchlist" },
			{ t: "text", k: "island-stock-symbols", d: "AAPL, MSFT, NVDA", label: "Symbols", detail: "Up to four" }
		] },
		{ title: "Shortcuts inside the Island", rows: [
			{ t: "text", k: "island-pins", d: "", label: "Apps tab", detail: "App names separated by commas. Empty: the Dock's apps." },
			{ t: "text", k: "island-quick-actions", d: "", label: "Long-press actions", detail: "Screenshot, Quick note, Timer, Calculator, Dictation, Siri, Do Not Disturb. Empty: all." },
			{ t: "toggle", k: "island-pinout", d: true, label: "Drag a card out to keep it on the desktop" },
			{ t: "toggle", k: "island-btpair", d: true, label: "Bluetooth pairing requests" }
		] }
	] },
	"siri": { groups: [
		{ rows: [
			{ t: "toggle", k: "island-siri", d: true, label: "Siri" },
			{ t: "button", label: "Ask Siri now", text: "Ask", run: ["qs", "-p", "/usr/share/wacos/shell", "ipc", "call", "island", "siri"] },
			{ t: "info", label: "Keyboard shortcut", value: "Super + S" }
		] },
		{ title: "Answers from", rows: [
			{ t: "pick", k: "siri-service", d: "device", label: "Service", opts: [["device", "This computer"], ["gemini", "Google Gemini"], ["openai", "OpenAI"], ["anthropic", "Anthropic Claude"], ["groq", "Groq"], ["openrouter", "OpenRouter"], ["mistral", "Mistral"], ["deepseek", "DeepSeek"], ["xai", "xAI Grok"], ["ollama", "Ollama"], ["lmstudio", "LM Studio"]] },
			{ t: "button", label: "API key for the chosen service", text: "Enter key", run: ["qs", "-p", "/usr/share/wacos/shell", "ipc", "call", "island", "siriKey"] },
			{ t: "pick", k: "siri-model", d: "qwen", label: "Model on this computer", opts: [["qwen", "Qwen 1.5B (1.1 GB)"], ["gemma", "Gemma 1B (0.8 GB)"], ["smollm", "SmolLM2 360M (0.4 GB)"]] },
			{ t: "button", label: "Download the model", text: "Download", run: ["qs", "-p", "/usr/share/wacos/shell", "ipc", "call", "island", "siriModel"] },
			{ t: "text", k: "siri-model-name", d: "", label: "Model name at the service", detail: "Empty picks one by itself" },
			{ t: "text", k: "siri-model-dir", d: "", label: "Model folder", detail: "Empty: our own folder" },
			{ t: "button", label: "Space used by models", text: "Show", run: ["qs", "-p", "/usr/share/wacos/shell", "ipc", "call", "island", "siriSpace"] },
			{ t: "button", label: "Delete the model on this computer", text: "Delete", run: ["qs", "-p", "/usr/share/wacos/shell", "ipc", "call", "island", "siriModelDelete"] },
			{ t: "toggle", k: "siri-web", d: false, label: "Look things up on the web", detail: "Gemini, OpenAI and Claude" },
			{ t: "text", k: "siri-instructions", d: "", label: "Custom instructions" },
			{ t: "toggle", k: "siri-continue", d: true, label: "Continue conversations" },
			{ t: "slider", k: "siri-idle-min", d: 5, label: "Forget after (minutes)", min: 1, max: 60, step: 1 }
		] },
		{ title: "Voice", rows: [
			{ t: "toggle", k: "siri-wake", d: false, label: "Listen for the wake phrase", detail: "Keeps the microphone on" },
			{ t: "text", k: "siri-wake-phrase", d: "hey siri", label: "Wake phrase" },
			{ t: "pick", k: "siri-speak", d: "talk", label: "Speak answers", opts: [["talk", "When I talk"], ["always", "Always"], ["never", "Never"]] },
			{ t: "pick", k: "siri-voice-source", d: "device", label: "Voice from", opts: [["device", "This computer"], ["openai", "OpenAI"], ["gemini", "Gemini"]] },
			{ t: "pick", k: "siri-voice", d: "amy", label: "Voice", opts: [["amy", "Amy"], ["ryan", "Ryan"], ["alba", "Alba"], ["system", "Simple"], ["alloy", "Alloy (OpenAI)"], ["Kore", "Kore (Gemini)"]] },
			{ t: "text", k: "siri-voice-style", d: "", label: "Speaking style", detail: "Online voices only" },
			{ t: "pick", k: "siri-voice-speed", d: 1, label: "Speed", opts: [[0.8, "Slow"], [1, "Normal"], [1.2, "Fast"], [1.5, "Faster"]] },
			{ t: "button", label: "Download the chosen voice", text: "Download", run: ["qs", "-p", "/usr/share/wacos/shell", "ipc", "call", "island", "siriVoice"] },
			{ t: "pick", k: "siri-voice-pitch", d: 1, label: "Pitch", opts: [[0.85, "Low"], [1, "Normal"], [1.15, "High"]] },
			{ t: "button", label: "Hear a sample", text: "Play", run: ["qs", "-p", "/usr/share/wacos/shell", "ipc", "call", "island", "siriSample"] }
		] }
	] },
	"dictation": { parent: "keyboard", name: "Dictation", groups: [
		{ rows: [
			{ t: "toggle", k: "dictation", d: true, label: "Dictation" },
			{ t: "button", label: "Start dictating", text: "Start", run: ["qs", "-p", "/usr/share/wacos/shell", "ipc", "call", "island", "dictate"] },
			{ t: "info", label: "Keyboard shortcut", value: "Ctrl + Alt + D" },
			{ t: "pick", k: "dictation-engine", d: "zipformer", label: "Engine", opts: [["zipformer", "Fast (live words)"], ["whisper", "Whisper (more accurate)"]] },
			{ t: "pick", k: "dictation-language", d: "en", label: "Language", opts: [["en", "English"], ["hi", "Hindi"], ["es", "Spanish"], ["fr", "French"], ["de", "German"], ["it", "Italian"], ["pt", "Portuguese"], ["ja", "Japanese"], ["zh", "Chinese"]] },
			{ t: "pick", k: "dictation-mode", d: "realtime", label: "Typing", opts: [["realtime", "As you speak"], ["accurate", "All at the end"]] },
			{ t: "pick", k: "dictation-speed", d: "fast", label: "Whisper", opts: [["fast", "Fast (tiny)"], ["careful", "Careful (base)"], ["best", "Best (small, 610 MB)"]] },
			{ t: "text", k: "dictation-hold-key", d: "", label: "Hold to talk", detail: "A key to hold while speaking, such as Ctrl+Alt+H. Empty: off." },
			{ t: "text", k: "dictation-model-dir", d: "", label: "Your own Whisper model", detail: "A folder with a sherpa-onnx Whisper model. Empty: ours." },
			{ t: "toggle", k: "dictation-whisper-correct", d: false, label: "Correct each phrase with Whisper", detail: "Runs on the processor" },
			{ t: "toggle", k: "dictation-menubar", d: false, label: "Show a microphone in the menu bar" },
			{ t: "button", label: "Speech models", text: "Download", run: ["qs", "-p", "/usr/share/wacos/shell", "ipc", "call", "island", "dictationModels"] },
			{ t: "button", label: "Delete speech models", text: "Delete", run: ["qs", "-p", "/usr/share/wacos/shell", "ipc", "call", "island", "speechDelete"] },
			{ t: "button", label: "Speech files", text: "Open folder", run: ["sh", "-c", "mkdir -p \"$HOME/.local/share/wacos/speech\" && wacos-app files \"$HOME/.local/share/wacos/speech\""] },
			{ t: "toggle", k: "dictation-correct", d: true, label: "Punctuation words and capitals" },
			{ t: "toggle", k: "dictation-live", d: true, label: "Show words while you speak" },
			{ t: "info", label: "Spoken marks", value: "period, comma, question mark, new line" }
		] }
	] }
}

// The card at the top of a page, and the icons of the pages that are not in the sidebar.
var heads = {
	island: "Music, timers, alerts and pop-ups at the top of the screen.",
	siri: "Ask by voice or by typing. Everyday commands stay on this computer.",
	dictation: "Speak and have the words typed into the app you are using. Speech stays on this computer."
}
var faces = {
	"island-tools": ["viewfinder", "#30b0c7"], "island-focus": ["moon", "#5856d6"],
	"island-widgets": ["apps", "#2f7bf6"], "island-media": ["music", "#ff2d55"], "island-alerts": ["bell", "#ff3b30"], "island-popups": ["info", "#5856d6"],
	"island-gestures": ["trackpad", "#8e8e93"], "island-internet": ["web", "#2f7bf6"], "island-extras": ["focus", "#34c759"], dictation: ["mic", "#ff3b30"]
}

// One group of switches per Focus mode: what may still show on the Island.
pages["island-focus"] = { parent: "island", name: "Focus modes", groups: [ { rows: [ { t: "pick", k: "island-focus-mode", d: "off", label: "Focus mode", opts: [["off", "Off"], ["work", "Work"], ["personal", "Personal"], ["sleep", "Sleep"]] } ] } ].concat(
	[["work", "Work", "reminder activity system power"], ["personal", "Personal", "notif reminder activity system device power copy"], ["sleep", "Sleep", "reminder"]].map(function(m) {
		return { title: m[1] + " lets through", rows: [["notif", "App notifications"], ["reminder", "Reminders and timers"], ["activity", "Downloads and activities"], ["system", "Volume, brightness and keys"], ["device", "Device pop-ups"], ["power", "Charging and battery"], ["copy", "Copied"]].map(function(k) {
			return { t: "toggle", k: "island-focus-" + m[0] + "-" + k[0], d: m[2].split(" ").indexOf(k[0]) >= 0, label: k[1] }
		}) }
	})) }

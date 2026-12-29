.pragma library
// The desktop widget catalogue, after MacDock's (DesktopWidgetsDraw.cs): id, name, description, family file, group.
// "net" marks a widget that goes online; those stay off until turned on.
var types = [
	["clock", "Clock", "An analog clock.", "Clocks", "Clocks"],
	["digital", "Digital Clock", "The time in large digits.", "Clocks", "Clocks"],
	["digitalseconds", "Clock with Seconds", "Digits that tick, with the date.", "Clocks", "Clocks"],
	["digitalflip", "Flip Clock", "Hours and minutes on flip cards.", "Clocks", "Clocks"],
	["digitalstacked", "Stacked Clock", "Hours over minutes, extra large.", "Clocks", "Clocks"],
	["digitaldate", "Date and Time", "The day of the month beside the time.", "Clocks", "Clocks"],
	["digitalminimal", "Minimal Clock", "Only the time.", "Clocks", "Clocks"],
	["digitalroll", "Rolling Clock", "Digits roll over as the seconds pass.", "Clocks", "Clocks"],
	["digitalfold", "Animated Flip Clock", "Flip cards that fold over each minute.", "Clocks", "Clocks"],
	["digitalmorph", "Morphing Clock", "Each new digit grows out of the last.", "Clocks", "Clocks"],
	["digitalring", "Sweep Clock", "A smooth ring of seconds around the time.", "Clocks", "Clocks"],
	["digitalaurora", "Aurora Clock", "Glowing digits that drift through colours.", "Clocks", "Clocks"],
	["worldclock", "World Clock", "The time in your cities.", "Clocks", "Clocks"],
	["timer", "Timer", "Timer and stopwatch.", "Clocks", "Clocks"],
	["calendar", "Calendar", "This month at a glance.", "Plan", "Productivity"],
	["agenda", "Up Next", "Your coming events.", "Plan", "Productivity"],
	["reminders", "Reminders", "Your list; click a circle to tick one off.", "Plan", "Productivity"],
	["notes", "Notes", "Your notes; click to open one.", "Plan", "Productivity"],
	["stickies", "Stickies", "A coloured note on the desktop.", "Plan", "Productivity"],
	["journal", "Journal", "One note a day.", "Plan", "Productivity"],
	["calculator", "Calculator", "Click the keys; open it to type.", "Tools", "Productivity"],
	["prompter", "Teleprompter", "Your script; click to read it as it scrolls.", "Tools", "Productivity"],
	["shortcuts", "Shortcuts", "Your pinned apps, one click away.", "Tools", "Productivity"],
	["actions", "Quick Actions", "Note, screenshot, recording, search, timers and reminders.", "Tools", "Productivity"],
	["switches", "Quick Switches", "Wi-Fi, Bluetooth and Focus.", "Tools", "Productivity"],
	["contacts", "Contacts", "Your favourites, with call and mail.", "Lists", "Productivity"],
	["mail", "Mail", "Opens your mail app.", "Lists", "Productivity"],
	["phone", "Phone", "Opens your phone link app for calls and messages.", "Lists", "Productivity"],
	["weather", "Weather", "Conditions and forecast for your place.", "Weather", "Information", "net"],
	["battery", "Battery", "This computer and its Bluetooth devices.", "System", "System"],
	["system", "System", "Processor, memory and network.", "System", "System"],
	["netdisk", "Network, Disk", "Speeds and free space.", "System", "System"],
	["pcmanager", "PC Manager", "Memory, storage and cleanup.", "System", "System"],
	["activitymon", "Activity Monitor", "CPU, memory, network and disk.", "System", "System"],
	["screentime", "Screen Time", "How long apps were in front, counted on this computer.", "Usage", "System"],
	["aiusage", "AI Usage", "Time today in Claude, ChatGPT, Gemini and other AI apps.", "Usage", "System"],
	["activity", "Activity", "Rings: screen time, active hours, reminders.", "Usage", "System"],
	["findmy", "Find My", "This computer and its battery.", "Lists", "System"],
	["quicklook", "Quick Look", "Click a recent file to open it.", "Tools", "System"],
	["wallpaper", "Wallpaper", "Change the wallpaper from previews, with previous, shuffle and next.", "Media", "System"],
	["music", "Music", "What is playing, with controls.", "Media", "Media and fun"],
	["applemusic", "Now Playing", "Album art, progress and controls for what is playing.", "Media", "Media and fun"],
	["podcasts", "Podcasts", "What is playing, with skip back and ahead.", "Media", "Media and fun"],
	["photos", "Photos", "A slideshow of a folder.", "Media", "Media and fun"],
	["books", "Books", "Your epub and pdf folder, with progress.", "Lists", "Media and fun"],
	["tv", "TV", "A watchlist.", "Lists", "Media and fun"],
	["games", "Game Center", "Opens your game launchers.", "Lists", "Media and fun"],
	["islandcard", "Island Card", "A Dynamic Island card on the desktop.", "Media", "Media and fun"],
	["browser", "Favourites", "Your browser bookmarks.", "Info", "Information"],
	["tips", "Tips", "A new tip for WacOS.", "Info", "Information"],
	["maps", "Maps", "Saved places and searches.", "Lists", "Information"],
	["home", "Home", "Links to smart-home pages.", "Lists", "Information"],
	["news", "News", "Headlines for your region. Off until you turn it on.", "Online", "Online", "net"],
	["stocks", "Stocks", "Prices from the internet. Off until you turn it on.", "Online", "Online", "net"],
	["gold", "Gold Rate", "24K and 22K per 10 g. Off until you turn it on.", "Online", "Online", "net"],
	["cricket", "Cricket", "Live and recent scores. Off until you turn it on.", "Online", "Online", "net"],
	["funds", "Mutual Funds", "Your funds and totals; live NAV is off until asked.", "Online", "Online", "net"],
	// Faces for the Dynamic Island. Their group is not one of the gallery's, so they are not offered there.
	["sun", "Sun", "Sunrise and sunset.", "Extras", "Island"],
	["moonphase", "Moon", "The phase of the moon.", "Extras", "Island"],
	["countdown", "Countdown", "Days to a date.", "Extras", "Island"],
	["yearprogress", "Year", "How much of the year has passed.", "Extras", "Island"],
	["month", "Month", "This month.", "Extras", "Island"],
	["storage", "Storage", "Free space.", "Extras", "Island"]
]
var groups = ["Clocks", "Productivity", "System", "Media and fun", "Information", "Online"]
function info(type) { for (var i = 0; i < types.length; i++) if (types[i][0] === type) return types[i]; return null }
function known(type) { return info(type) !== null }
function name(type) { var t = info(type); return t ? t[1] : type }
function family(type) { var t = info(type); return t ? t[3] : "" }

// Sizes in logical pixels, as in MacDock: small 164x164, medium 344x164, large 344x344, on a grid of 90.
var small = 164, wide = 344, gap = 16, step = 90
function w(size) { return size === 0 ? small : wide }
function h(size) { return size === 2 ? wide : small }

var red = "#ff453a", orange = "#ff9f0a", green = "#30d158", blue = "#0a84ff", yellow = "#ffd60a", purple = "#bf5af2", indigo = "#5e5ce6", pink = "#fa2d48", teal = "#40c8e0", mint = "#63e6e2", gray = "#8e8e93"
var papers = ["#ffe86e", "#ffb8d0", "#b4eca0", "#acd6ff", "#dac4ff", "#ffc478", "#ff9a8e", "#9be8dc", "#e8d4b0", "#fafaf8", "#ced0d6", "#40424a"]

function pad(n) { return n < 10 ? "0" + n : "" + n }
function mmss(v, tenths) {
	var s = Math.floor(v), hrs = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), sec = s % 60
	var out = hrs >= 1 ? hrs + ":" + pad(m) + ":" + pad(sec) : pad(m) + ":" + pad(sec)
	return tenths ? out + "." + Math.floor((v - s) * 10) : out
}
function span(secs) { var m = Math.round(secs / 60); return m >= 60 ? Math.floor(m / 60) + "h " + (m % 60) + "m" : m + "m" }
function speed(b) { return b >= 1048576 ? (b / 1048576).toFixed(1) + " MB/s" : b >= 1024 ? Math.round(b / 1024) + " KB/s" : Math.round(b) + " B/s" }
function gb(b) { return Math.round(b / 1073741824) + " GB" }
function clock(d, h24, seconds) {
	var hh = d.getHours(), m = pad(d.getMinutes()), s = seconds ? ":" + pad(d.getSeconds()) : ""
	return h24 ? pad(hh) + ":" + m + s : ((hh % 12) === 0 ? 12 : hh % 12) + ":" + m + s
}
function ampm(d) { return d.getHours() < 12 ? "AM" : "PM" }
var days = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
var months = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
// Whole days from one date to another, by the calendar: a day the clocks change is not 24 hours long.
function daysBetween(a, b) { return Math.round((new Date(b.getFullYear(), b.getMonth(), b.getDate(), 12) - new Date(a.getFullYear(), a.getMonth(), a.getDate(), 12)) / 86400000) }
// "yyyy-MM-dd" (with or without a time) as local noon. new Date() reads a bare date as UTC, a day early west of London.
function localDay(k) { var p = String(k).slice(0, 10).split("-"); return new Date(+p[0], +p[1] - 1, +p[2], 12) }
// A new line of a list widget. Fields are kept joined by "|". Only Contacts and Home have several, typed with
// commas; a place or a film title keeps its commas.
function newRow(type, text) {
	var t = String(text).replace(/\|/g, "/")
	var p = (type === "contacts" || type === "home" ? t.split(",") : [t]).map(function (s) { return s.trim() })
	if (p[0] === "") return ""
	if (type === "home" && p[1] && !/^https?:\/\//.test(p[1])) p[1] = "http://" + p[1]
	return p.slice(0, 3).join("|")
}
function dayKey(d) { return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()) }

// Weather codes (WMO, as Open-Meteo gives them) to a word and a picture.
function condition(code) {
	var n = { 0: "Clear", 1: "Mostly Clear", 2: "Partly Cloudy", 3: "Cloudy", 45: "Fog", 48: "Fog", 51: "Drizzle", 53: "Drizzle", 55: "Drizzle", 56: "Freezing Drizzle", 57: "Freezing Drizzle", 61: "Rain", 63: "Rain", 65: "Heavy Rain", 66: "Freezing Rain", 67: "Freezing Rain", 71: "Snow", 73: "Snow", 75: "Heavy Snow", 77: "Snow", 80: "Showers", 81: "Showers", 82: "Heavy Showers", 85: "Snow Showers", 86: "Snow Showers", 95: "Thunderstorm", 96: "Thunderstorm", 99: "Thunderstorm" }
	return n[code] || ""
}
function skyKind(code) { return code <= 1 ? "clear" : code === 2 ? "partly" : code <= 48 ? (code >= 45 ? "fog" : "cloud") : code <= 67 || (code >= 80 && code <= 82) ? "rain" : code <= 86 ? "snow" : "storm" }

// The weather widget's background, top and bottom colour (MacDock's WeatherArt.cs). "edge": within 40 minutes of
// sunrise or sunset.
function skyColors(code, day, edge) {
	if (code <= 2 && edge) return ["#35467f", "#c9744f"]
	if (code >= 95) return ["#22233a", "#4b4a68"]
	if ((code >= 71 && code <= 77) || code === 85 || code === 86) return day ? ["#59718f", "#8da2ba"] : ["#262f45", "#4a566e"]
	if (code >= 51) return day ? ["#35485e", "#607589"] : ["#161e2e", "#35445a"]
	if (code >= 45) return day ? ["#56646f", "#85939c"] : ["#20262e", "#444e58"]
	if (code === 3) return day ? ["#4c6179", "#7f93a7"] : ["#1b2232", "#3a455a"]
	return day ? ["#2569c4", "#62a6e4"] : ["#080d26", "#2a3a68"]
}

// Tips for WacOS.
var tips = [
	"Right-click the desktop and choose Edit Widgets to add, move or remove widgets.",
	"Drop one widget onto another of the same size to make a stack, then scroll to page through it.",
	"Click a widget to open its larger view. Click outside it or press Esc to close it.",
	"Open a .dmg file to install a Mac app: drag it onto Applications in the window that appears.",
	"Windows apps open with a double click on their .exe file.",
	"Drag an app out of the Dock to remove it, or drag one in to keep it there.",
	"Move the pointer to a screen corner to use Hot Corners. Choose what each does in Settings.",
	"Press the Super key to search apps and files.",
	"Control Centre in the menu bar holds Wi-Fi, Bluetooth, Focus, brightness and sound.",
	"Settings > Appearance changes the glass from clear to tinted.",
	"Colour tags in Files help you find things again: right-click a file to tag it.",
	"The pill at the top of the screen shows what is playing. Rest the pointer on it for controls.",
	"Night Light in Settings > Displays warms the screen in the evening.",
	"A widget stack with Smart Stack on shows the right widget for the time of day.",
	"Online widgets such as News and Stocks stay off until you turn them on."
]

// Cities for the World Clock: name and time zone (the Clock app keeps the same names).
var cities = { "New Delhi": "Asia/Kolkata", "Mumbai": "Asia/Kolkata", "Bengaluru": "Asia/Kolkata", "Kolkata": "Asia/Kolkata", "London": "Europe/London", "Dublin": "Europe/Dublin", "Lisbon": "Europe/Lisbon", "Reykjavik": "Atlantic/Reykjavik", "Paris": "Europe/Paris", "Madrid": "Europe/Madrid", "Berlin": "Europe/Berlin", "Rome": "Europe/Rome", "Amsterdam": "Europe/Amsterdam", "Stockholm": "Europe/Stockholm", "Zurich": "Europe/Zurich", "Athens": "Europe/Athens", "Cairo": "Africa/Cairo", "Johannesburg": "Africa/Johannesburg", "Lagos": "Africa/Lagos", "Nairobi": "Africa/Nairobi", "Istanbul": "Europe/Istanbul", "Moscow": "Europe/Moscow", "Riyadh": "Asia/Riyadh", "Dubai": "Asia/Dubai", "Tehran": "Asia/Tehran", "Karachi": "Asia/Karachi", "Kathmandu": "Asia/Kathmandu", "Dhaka": "Asia/Dhaka", "Colombo": "Asia/Colombo", "Bangkok": "Asia/Bangkok", "Jakarta": "Asia/Jakarta", "Singapore": "Asia/Singapore", "Hong Kong": "Asia/Hong_Kong", "Beijing": "Asia/Shanghai", "Shanghai": "Asia/Shanghai", "Perth": "Australia/Perth", "Tokyo": "Asia/Tokyo", "Seoul": "Asia/Seoul", "Adelaide": "Australia/Adelaide", "Sydney": "Australia/Sydney", "Melbourne": "Australia/Melbourne", "Brisbane": "Australia/Brisbane", "Auckland": "Pacific/Auckland", "New York": "America/New_York", "Washington": "America/New_York", "Toronto": "America/Toronto", "Miami": "America/New_York", "Chicago": "America/Chicago", "Mexico City": "America/Mexico_City", "Denver": "America/Denver", "Phoenix": "America/Phoenix", "Los Angeles": "America/Los_Angeles", "San Francisco": "America/Los_Angeles", "Seattle": "America/Los_Angeles", "Vancouver": "America/Vancouver", "Anchorage": "America/Anchorage", "Honolulu": "Pacific/Honolulu", "Sao Paulo": "America/Sao_Paulo", "Buenos Aires": "America/Argentina/Buenos_Aires", "Santiago": "America/Santiago", "Lima": "America/Lima", "Bogota": "America/Bogota" }

// A sum typed on the Calculator widget: + - × ÷ % and brackets. Returns a string, or null when it is not a sum yet.
function evaluate(e) {
	if (!e) return "0"
	var s = e.replace(/×/g, "*").replace(/÷/g, "/").replace(/−/g, "-").replace(/%/g, "/100")
	if (!/^[0-9+\-*/(). ]+$/.test(s)) return null
	var pos = 0
	function peek() { return s.charAt(pos) }
	function num() {
		if (peek() === "(") { pos++; var v = sum(); if (peek() !== ")") throw 1; pos++; return v }
		if (peek() === "-") { pos++; return -num() }
		var m = /^[0-9]*\.?[0-9]+|^[0-9]+\.?/.exec(s.slice(pos)); if (!m) throw 1
		pos += m[0].length; return parseFloat(m[0])
	}
	function term() { var v = num(); while (peek() === "*" || peek() === "/") { var o = s.charAt(pos++), r = num(); v = o === "*" ? v * r : v / r } return v }
	function sum() { var v = term(); while (peek() === "+" || peek() === "-") { var o = s.charAt(pos++), r = term(); v = o === "+" ? v + r : v - r } return v }
	try {
		var v = sum(); if (pos < s.length || !isFinite(v)) return null
		return String(Math.round(v * 1e10) / 1e10)
	} catch (x) { return null }
}

// The Web app's Favourites before any have been changed, and everything it has saved as a bookmark:
// its Favourites, then its other bookmarks, as its file (web.json) holds them.
var startFavs = [
	{ t: "Wikipedia", u: "https://www.wikipedia.org/" }, { t: "GitHub", u: "https://github.com/" },
	{ t: "YouTube", u: "https://www.youtube.com/" }, { t: "DuckDuckGo", u: "https://duckduckgo.com/" },
	{ t: "Reddit", u: "https://www.reddit.com/" }, { t: "OpenStreetMap", u: "https://www.openstreetmap.org/" },
	{ t: "Flathub", u: "https://flathub.org/" }, { t: "Internet Archive", u: "https://archive.org/" }]
function webBookmarks(extra) {
	const all = (extra.favs || startFavs).concat(extra.marks || [])
	return all.filter((b, i) => all.findIndex(o => o.u === b.u) === i)
}

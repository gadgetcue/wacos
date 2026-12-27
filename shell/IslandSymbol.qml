import QtQuick

// For a sender with no icon of its own: a coloured tile with the symbol of its kind, as MacDock draws.
// The first rule that matches the app's name wins, then the title; a bell otherwise.
Rectangle {
	id: tile
	property var note: null
	property real size: 40
	width: size; height: size; radius: size * 0.26
	readonly property var rules: [
		["heart", "#ff2d55", /fitness|workout|calories|exercise|health|heart|sleep|steps/],
		["headphones", "#8e8e93", /airpods|earbuds|buds|beats|headphone|headset/],
		["phone", "#30d158", /missed call|incoming call|dialer|calling|phone call/],
		["phone", "#8e8e93", /iphone|ipad|android|phone$|kde ?connect/],
		["laptop", "#8e8e93", /macbook|laptop/],
		["mail", "#0a84ff", /mail|outlook|inbox|thunderbird|geary|evolution/],
		["bubble", "#30d158", /message|sms|signal|slack|teams|chat|whatsapp|telegram|discord|element|messenger/],
		["cal", "#ff3b30", /calendar|meeting|event|invite/],
		["check", "#ff9f0a", /reminder|todo|to-do|task/],
		["clock", "#3a3a3c", /alarm|timer|clock|stopwatch/],
		["notes", "#ffb800", /\bnotes?\b|sticky/],
		["photos", "#ff375f", /photos|gallery|memories/],
		["camera", "#8e8e93", /camera|screenshot|capture/],
		["music", "#ff2d55", /music|podcast|spotify|soundcloud/],
		["play", "#5856d6", /video|player|stream|youtube|netflix|\btv\b/],
		["pin", "#34c759", /maps|navigation|location/],
		["sun", "#32ade6", /weather|forecast|rain|temperature/],
		["settings", "#8e8e93", /settings|preferences/],
		["globe", "#0a84ff", /browser|firefox|chrome|brave|opera|edge|web/],
		["key", "#636366", /password|keychain|authenticator|verification code|\botp\b/],
		["sparkle", "#bf5af2", /siri|assistant|chatgpt|claude|gemini/],
		["reload", "#0a84ff", /update|upgrade|install|restart/],
		["shield", "#30d158", /security|antivirus|firewall|protection/],
		["batt", "#30d158", /battery|charging|charger|power|energy/],
		["down", "#0a84ff", /download/],
		["wifi", "#0a84ff", /wi-?fi|network|bluetooth|vpn|hotspot|connected/],
		["coin", "#30b0c7", /bank|payment|wallet|transaction/]
	]
	readonly property var found: {
		if (!note) return ["bell", "#8e8e93"]
		for (const text of [String(note.appName || ""), String(note.summary || "")]) {
			const low = text.toLowerCase()
			const r = rules.find(x => x[2].test(low))
			if (r) return r
		}
		return ["bell", "#8e8e93"]
	}
	color: found[1]
	Ico { anchors.centerIn: parent; name: tile.found[0]; size: tile.size * 0.56; color: "#ffffff" }
}

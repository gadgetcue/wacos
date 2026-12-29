.pragma library

// A file's address for Qt. A name may hold characters that mean something else in an address: left as
// they are, "#" or "?" cut the path short (Files then showed the top of the disk instead of the folder).
function url(path) { return "file://" + encodeURI(path).replace(/#/g, "%23").replace(/\?/g, "%3F") }

// The same for a FolderListModel, which reads the path as an address a second time.
function folder(path) { return url(path.replace(/%/g, "%25").replace(/#/g, "%23").replace(/\?/g, "%3F")) }

// The path in one href of the recent-files list (recently-used.xbel): the address is percent-encoded, and then
// written into XML, where "&" and "'" (left as they are in an address) turn into "&amp;" and "&apos;".
function fromXbel(href) {
	const named = { amp: "&", apos: "'", quot: "\"", lt: "<", gt: ">" }
	return decodeURIComponent(href.replace(/^file:\/\//, "").replace(/&(amp|apos|quot|lt|gt);/g, (all, n) => named[n]))
}

// What was typed in a browser's address field, as the address to open, or "" for words to search for.
function webAddress(text) {
	const t = text.trim()
	// "error: not found" is a search, though it starts like an address. Only real addresses may hold spaces.
	const scheme = /^[a-z][a-z0-9+.-]*:/i.test(t) && !/^localhost:|^[^\/\s]+\.[a-z]{2,}:\d/i.test(t)
	if (scheme && (!/\s/.test(t) || /^(https?:\/\/|file:\/|data:[a-z]+\/|javascript:|mailto:\S)/i.test(t))) return t
	if (/\s/.test(t)) return ""
	if (/^\d+\.\d+\.\d+\.\d+(:\d+)?(\/|$)/.test(t) || /^localhost(:\d+)?(\/|$)/i.test(t)) return "http://" + t
	// The last part of a name has a letter in it: "3.14" is a number, not a site.
	return /^[^\/\s]+\.(?=[0-9-]*[a-z])[a-z0-9-]{2,}(:\d+)?(\/|$)/i.test(t) ? "https://" + t : ""
}

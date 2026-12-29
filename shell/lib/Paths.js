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

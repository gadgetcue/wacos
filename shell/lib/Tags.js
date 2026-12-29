.pragma library
// The #tags written in a note's text: a whole word after a #, in small letters.
function of(text) {
	return ((text || "").match(/(^|[^\w#])#[\w\u00c0-\uffff-]+/g) || []).map(m => m.substring(m.indexOf("#")).toLowerCase())
}

// Loads one of the shell's script libraries (shell/lib/*.js, written for QML) into Node.
const fs = require("fs"), path = require("path"), vm = require("vm")
module.exports = (name, extra = {}) => {
	const src = fs.readFileSync(path.join(__dirname, "../../shell/lib", name + ".js"), "utf8").replace(/^\.pragma library$/m, "")
	const names = [...src.matchAll(/^(?:function|const|var|let) (\w+)/gm)].map(m => m[1])
	const context = vm.createContext(Object.assign({}, extra))
	return vm.runInContext(src + "\n;({" + [...new Set(names)].join(",") + "})", context)
}
// Objects made inside the library come from another realm; compare them as plain data.
module.exports.plain = v => v === undefined ? v : JSON.parse(JSON.stringify(v))

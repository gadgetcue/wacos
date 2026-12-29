import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"
import "../lib/SettingsPages.js" as Pages

// The rows of a page that come from lib/SettingsPages.js.
ColumnLayout {
	id: gp
	property var win
	property string page: ""
	property bool follows: false      // something stands above these rows
	property string find: ""          // label of the row a search result leads to
	signal found(var item)
	spacing: 0
	readonly property var def: Pages.page(page)
	property var sys: ({})
	property var dyn: ({})
	readonly property var sysKeys: { const k = []; for (const g of def.groups) for (const r of g.rows) { if (r.sys && k.indexOf(r.k) < 0) k.push(r.k) } return k }
	readonly property var dynKeys: { const k = []; for (const g of def.groups) for (const r of g.rows) if (r.dyn) k.push(r.k); return k }
	function val(r) {
		if (r.sys) { const v = sys[r.k]; return v === undefined || v === null ? r.d : v }
		return Prefs.opt(r.k, r.d)
	}
	function put(r, v, quiet) {
		if (r.sys) { const s = Object.assign({}, sys); s[r.k] = v; sys = s } else Prefs.setOpt(r.k, v)
		if (!quiet) Quickshell.execDetached(["wacos-setting", "set", r.k, String(v)])
	}
	// "needs": [key, wanted value or list, default]: the row is greyed until another option has that value.
	function allowed(r) {
		if (!r.needs) return true
		const v = Prefs.opt(r.needs[0], r.needs[2])
		return Array.isArray(r.needs[1]) ? r.needs[1].indexOf(v) >= 0 : v === r.needs[1]
	}
	Process {
		running: gp.sysKeys.length > 0
		command: ["wacos-setting", "get"].concat(gp.sysKeys)
		stdout: StdioCollector { onStreamFinished: { try { gp.sys = JSON.parse(text) } catch (e) {} } }
	}
	Process {
		running: gp.dynKeys.length > 0
		command: ["sh", "-c", "for k in \"$@\"; do printf '%s\\t' \"$k\"; wacos-setting options \"$k\"; done", "sh"].concat(gp.dynKeys)
		stdout: StdioCollector {
			onStreamFinished: {
				const d = {}
				for (const line of text.split("\n")) { const i = line.indexOf("\t"); if (i > 0) { try { d[line.slice(0, i)] = JSON.parse(line.slice(i + 1)) } catch (e) {} } }
				gp.dyn = d
			}
		}
	}
	Repeater {
		model: gp.def.groups
		SetGroup {
			id: grp
			required property var modelData
			required property int index
			title: modelData.title || ""
			note: modelData.note || ""
			atTop: index === 0 && !gp.follows
			Repeater {
				model: grp.modelData.rows
				SetRow {
					id: orow
					required property var modelData
					required property int index
					readonly property var r: modelData
					readonly property var v: gp.val(r)
					readonly property var options: r.dyn ? (gp.dyn[r.k] || []) : (r.opts || [])
					readonly property var face: r.t === "link" ? Pages.face(r.page) : null
					first: index === 0
					label: r.label
					detail: r.detail || ""
					value: r.t === "info" ? String(r.k ? (orow.v === undefined ? "" : orow.v) : (r.value || "")) : ""
					go: r.t === "link"
					icon: face ? face.icon : ""
					tint: face ? face.tint : "#8e8e93"
					enabled: gp.allowed(r)
					opacity: enabled ? 1 : 0.45
					onClicked: gp.win.go(r.page, 1)
					Component.onCompleted: if (gp.find !== "" && r.label === gp.find) gp.found(orow)
					Loader {
						anchors.verticalCenter: parent ? parent.verticalCenter : undefined
						sourceComponent: ({ toggle: cToggle, pick: cPick, slider: cSlider, text: cText, button: cButton })[orow.r.t] || null
						Component { id: cToggle; WSwitch { on: orow.v === true || orow.v === "true"; onToggled: nv => gp.put(orow.r, nv) } }
						Component { id: cPick; WPopUp { options: orow.options; value: orow.v; onPicked: nv => gp.put(orow.r, nv) } }
						Component {
							id: cSlider
							Row {
								spacing: 8
								readonly property real lo: orow.r.min || 0
								readonly property real hi: orow.r.max === undefined ? 1 : orow.r.max
								Text {
									visible: !!orow.r.step || !!orow.r.unit
									anchors.verticalCenter: parent.verticalCenter
									text: Math.round(Number(orow.v)) + (orow.r.unit || ""); color: SetUi.dim; font { family: Theme.font; weight: Font.Medium; pixelSize: SetUi.second; features: ({ tnum: 1 }) }
								}
								WSlider {
									width: 230
									value: (Number(orow.v) - parent.lo) / (parent.hi - parent.lo)
									onMoved: f => { let nv = parent.lo + f * (parent.hi - parent.lo); if (orow.r.step) nv = Math.round(nv / orow.r.step) * orow.r.step; gp.put(orow.r, nv, true) }
									onReleased: Quickshell.execDetached(["wacos-setting", "set", orow.r.k, String(gp.val(orow.r))])
								}
							}
						}
						Component { id: cText; WField { text: orow.v === undefined || orow.v === null ? "" : String(orow.v); placeholder: orow.r.hint || ""; onEdited: if (text !== String(orow.v)) gp.put(orow.r, text) } }
						Component { id: cButton; WButton { text: orow.r.text || "Open"; destructive: !!orow.r.danger; onClicked: { if (orow.r.act) gp.win.act(orow.r.act); else Shell.run(orow.r.run) } } }
					}
				}
			}
		}
	}
}

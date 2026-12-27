// Scripts the Web app runs inside pages: Reader, Adaptive Dark Mode, Hide Distracting Items.
// Each is the text of one expression; a page answers through its return value, or through a
// console line that starts with "__wacos__" (see WebPage.qml).
.pragma library

var findArticle = "function __wf(){var best=null,score=0,els=document.querySelectorAll('article,main,section,div,td');"
 + "for(var i=0;i<els.length&&i<1500;i++){var e=els[i];if(e.closest('#__wacos_reader'))continue;var ps=e.querySelectorAll(':scope>p,:scope>div>p,:scope>section>p'),len=0;"
 + "for(var j=0;j<ps.length;j++)len+=(ps[j].textContent||'').length;if(e.tagName==='ARTICLE')len*=1.3;if(len>score){score=len;best=e}}return{el:best,score:score}}";

// true when the page has an article worth showing in Reader
var readerCheck = "(function(){" + findArticle + "return __wf().score>1200})()";

function readerCss(o) {
	var themes = { white: ["#fbfbfd", "#1d1d1f", "#06c"], sepia: ["#f8f1e3", "#4f321c", "#a0522d"], gray: ["#4a4a4d", "#e3e3e6", "#8ab4ff"], night: ["#121214", "#b8b8bd", "#6aa5ff"] };
	var fonts = { sans: "'Inter Variable',Inter,'Noto Sans',system-ui,sans-serif", serif: "'Noto Serif',Georgia,'Times New Roman',serif", mono: "'JetBrains Mono',monospace" };
	var t = themes[o.theme] || themes.white;
	return ":host{all:initial;position:fixed;inset:0;z-index:2147483647;overflow:auto;background:" + t[0] + ";color:" + t[1] + ";font-family:" + (fonts[o.font] || fonts.sans) + ";font-size:" + (o.size || 19) + "px;line-height:1.62}"
	 + "article{max-width:44em;margin:0 auto;padding:72px 28px 120px}h1.t{font-size:1.9em;line-height:1.2;margin:0 0 .35em;font-weight:700}"
	 + ".by{opacity:.6;font-size:.8em;margin:0 0 2.2em;padding-bottom:1.2em;border-bottom:1px solid color-mix(in srgb," + t[1] + " 18%,transparent)}"
	 + "p{margin:0 0 1.15em}h1,h2,h3,h4{line-height:1.25;margin:1.6em 0 .6em}a{color:" + t[2] + ";text-decoration:none}a:hover{text-decoration:underline}"
	 + "img,video,figure{max-width:100%;height:auto;border-radius:10px;margin:1em auto;display:block}figcaption{font-size:.8em;opacity:.65;text-align:center}"
	 + "blockquote{margin:1.2em 0;padding-left:1em;border-left:3px solid color-mix(in srgb," + t[1] + " 30%,transparent);opacity:.9}"
	 + "pre,code{font-family:'JetBrains Mono',monospace;font-size:.85em}pre{overflow:auto;padding:14px;border-radius:10px;background:color-mix(in srgb," + t[1] + " 8%,transparent)}"
	 + "table{border-collapse:collapse;font-size:.9em}td,th{border:1px solid color-mix(in srgb," + t[1] + " 20%,transparent);padding:6px 10px}";
}

function readerShow(o) {
	return "(function(){" + findArticle + "var old=document.getElementById('__wacos_reader');if(old)old.remove();var f=__wf();if(!f.el)return false;"
	 + "var c=f.el.cloneNode(true);c.querySelectorAll('script,style,noscript,nav,aside,form,iframe,button,input,select,textarea,footer,svg,link,template').forEach(function(n){n.remove()});"
	 + "var bad=/comment|share|social|promo|related|sidebar|footer|advert|banner|newsletter|cookie|subscribe|popup|toolbar|breadcrumb|\\bnav\\b|\\bmenu\\b/i;"
	 + "c.querySelectorAll('*').forEach(function(n){var k=(n.className&&n.className.baseVal===undefined?n.className:'')+' '+(n.id||'');if(bad.test(k)&&(n.textContent||'').length<600){n.remove();return}"
	 + "for(var a=n.attributes,i=a.length-1;i>=0;i--){var nm=a[i].name;if(nm!=='href'&&nm!=='src'&&nm!=='srcset'&&nm!=='alt'&&nm!=='colspan'&&nm!=='rowspan')n.removeAttribute(nm)}});"
	 + "c.querySelectorAll('a[href]').forEach(function(a){try{a.href=new URL(a.getAttribute('href'),location.href).href}catch(e){}});"
	 + "c.querySelectorAll('img[src]').forEach(function(a){try{a.src=new URL(a.getAttribute('src'),location.href).href}catch(e){}});"
	 + "var h=document.querySelector('h1'),title=(h&&h.textContent.trim())||document.title,m=document.querySelector('meta[name=author],meta[property=\"article:author\"]');"
	 + "var c1=c.querySelector('h1');if(c1&&c1.textContent.trim()===title)c1.remove();"
	 + "var host=document.createElement('div');host.id='__wacos_reader';var s=host.attachShadow({mode:'open'});"
	 + "var st=document.createElement('style');st.textContent=" + JSON.stringify(readerCss(o)) + ";s.appendChild(st);"
	 + "var ar=document.createElement('article'),t=document.createElement('h1');t.className='t';t.textContent=title;ar.appendChild(t);"
	 + "var by=document.createElement('div');by.className='by';by.textContent=((m&&m.content)?m.content+' · ':'')+location.hostname.replace(/^www\\./,'');ar.appendChild(by);"
	 + "while(c.firstChild)ar.appendChild(c.firstChild);s.appendChild(ar);document.documentElement.appendChild(host);"
	 + "host.__ov=document.documentElement.style.overflow;document.documentElement.style.overflow='hidden';return true})()";
}
function readerStyle(o) {
	return "(function(){var h=document.getElementById('__wacos_reader');if(h&&h.shadowRoot)h.shadowRoot.querySelector('style').textContent=" + JSON.stringify(readerCss(o)) + "})()";
}
var readerHide = "(function(){var h=document.getElementById('__wacos_reader');if(h){document.documentElement.style.overflow=h.__ov||'';h.remove()}})()";

// true when the page is drawn light (so a dark version can be offered)
var darkCheck = "(function(){function lum(c){var m=c.match(/[\\d.]+/g);if(!m)return null;if(m.length>3&&parseFloat(m[3])<0.5)return null;return(0.2126*m[0]+0.7152*m[1]+0.0722*m[2])/255}"
 + "if(document.getElementById('__wacos_dark'))return false;var b=document.body?lum(getComputedStyle(document.body).backgroundColor):null;"
 + "if(b===null)b=lum(getComputedStyle(document.documentElement).backgroundColor);if(b===null)b=1;return b>0.6})()";
var darkApply = "(function(){if(document.getElementById('__wacos_dark'))return;var s=document.createElement('style');s.id='__wacos_dark';"
 + "s.textContent='html{background-color:#fff !important;filter:invert(1) hue-rotate(180deg) !important}img,video,picture,canvas,iframe,embed,object,svg image,[style*=\"background-image\"]{filter:invert(1) hue-rotate(180deg) !important}#__wacos_reader{filter:invert(1) hue-rotate(180deg) !important}';"
 + "(document.head||document.documentElement).appendChild(s)})()";
var darkRemove = "(function(){var s=document.getElementById('__wacos_dark');if(s)s.remove()})()";

// Hide Distracting Items: the pointer outlines what it is over, a click hides it, Escape ends.
var hideStart = "(function(){if(window.__wacosHide)return;var box=document.createElement('div');box.style.cssText='position:fixed;z-index:2147483646;pointer-events:none;border:2px solid #3b8dff;background:rgba(59,141,255,.18);border-radius:8px;transition:all .08s ease-out;display:none';"
 + "document.documentElement.appendChild(box);var cur=null;"
 + "function sel(e){var p=[];while(e&&e!==document.body&&e.nodeType===1){if(e.id&&document.querySelectorAll('#'+CSS.escape(e.id)).length===1){p.unshift('#'+CSS.escape(e.id));return p.join('>')}"
 + "var i=1,s=e;while((s=s.previousElementSibling))if(s.tagName===e.tagName)i++;p.unshift(e.tagName.toLowerCase()+':nth-of-type('+i+')');e=e.parentElement}return 'body>'+p.join('>')}"
 + "function mv(ev){var t=document.elementFromPoint(ev.clientX,ev.clientY);if(!t||t===document.body||t===document.documentElement){box.style.display='none';cur=null;return}cur=t;var r=t.getBoundingClientRect();"
 + "box.style.display='block';box.style.left=r.left+'px';box.style.top=r.top+'px';box.style.width=r.width+'px';box.style.height=r.height+'px'}"
 + "function ck(ev){ev.preventDefault();ev.stopPropagation();if(!cur)return;var s=sel(cur);cur.style.setProperty('display','none','important');box.style.display='none';console.log('__wacos__'+JSON.stringify({hide:s}))}"
 + "function ky(ev){if(ev.key==='Escape'){window.__wacosHide();console.log('__wacos__'+JSON.stringify({hideDone:true}))}}"
 + "document.addEventListener('mousemove',mv,true);document.addEventListener('click',ck,true);document.addEventListener('keydown',ky,true);"
 + "window.__wacosHide=function(){document.removeEventListener('mousemove',mv,true);document.removeEventListener('click',ck,true);document.removeEventListener('keydown',ky,true);box.remove();window.__wacosHide=null}})()";
var hideStop = "(function(){if(window.__wacosHide)window.__wacosHide()})()";
function hideApply(selectors) {
	return "(function(){var s=document.getElementById('__wacos_hidden');if(!s){s=document.createElement('style');s.id='__wacos_hidden';(document.head||document.documentElement).appendChild(s)}"
	 + "s.textContent=" + JSON.stringify(selectors.map(function (x) { return x + "{display:none !important}"; }).join("")) + "})()";
}

// A short description of the page, for the Reading List.
var describe = "(function(){var m=document.querySelector('meta[name=description],meta[property=\"og:description\"]');return m?m.content.slice(0,160):((document.body&&document.body.innerText)||'').replace(/\\s+/g,' ').slice(0,160)})()";


// ---------- passwords and AutoFill ----------
// Watches the page's sign-in fields. It tells the app when a name and password are sent, and when a sign-in
// field is clicked, so saved names can be offered. Runs apart from the page's own scripts.
var loginWatch = `(function () {
	const say = o => console.log("__wacos__" + JSON.stringify(o));
	const shown = e => !!(e.offsetWidth || e.offsetHeight) && getComputedStyle(e).visibility !== "hidden";
	const passes = () => Array.from(document.querySelectorAll("input[type=password]")).filter(shown);
	const nameFor = p => {
		const scope = p.form || document, all = Array.from(scope.querySelectorAll("input")).filter(i => /^(text|email|tel|)$/.test(i.type) && shown(i));
		const tagged = all.find(i => /username|email/.test(i.autocomplete || "")); if (tagged) return tagged;
		let best = null; for (const i of all) if (i.compareDocumentPosition(p) & Node.DOCUMENT_POSITION_FOLLOWING) best = i;
		return best;
	};
	const report = () => {
		const p = passes().find(x => x.value !== ""); 
		if (!p) { const u = Array.from(document.querySelectorAll("input")).find(i => /username|email/.test(i.autocomplete || "") && i.value !== ""); if (u) try { sessionStorage.setItem("__wacosUser", u.value) } catch (e) {} return; }
		const n = nameFor(p); let user = n ? n.value : "";
		if (user === "") try { user = sessionStorage.getItem("__wacosUser") || "" } catch (e) {}
		const fresh = passes().length > 1 || /new-password/.test(p.autocomplete || "");
		say({ login: { u: user, p: p.value, fresh: fresh } });
	};
	if (!window.__wacosLogin) {
		window.__wacosLogin = true;
		document.addEventListener("submit", report, true);
		document.addEventListener("click", e => { const b = e.target.closest && e.target.closest("button, input[type=submit], input[type=button], [role=button]"); if (b) report(); }, true);
		document.addEventListener("keydown", e => { if (e.key === "Enter" && e.target.matches && e.target.matches("input")) report(); }, true);
		document.addEventListener("focusin", e => {
			const t = e.target; if (!t.matches || !t.matches("input")) return;
			if (t.type === "password" || (passes().length > 0 && nameFor(passes()[0]) === t)) say({ loginFocus: { fresh: passes().length > 1 || /new-password/.test((passes()[0] || t).autocomplete || ""), empty: t.value === "" } });
		}, true);
	}
	const ps = passes();
	return { fields: ps.length > 0, fresh: ps.length > 1 || ps.some(p => /new-password/.test(p.autocomplete || "")), form: document.querySelectorAll("input[autocomplete], input[name*=mail i], input[name*=name i]").length > 1 };
})()`

function setField() { return `const put = (el, v) => { const d = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, "value"); d.set.call(el, v); el.dispatchEvent(new Event("input", { bubbles: true })); el.dispatchEvent(new Event("change", { bubbles: true })); };` }

function loginFill(user, pass) {
	return `(function () { ${setField()}
	const shown = e => !!(e.offsetWidth || e.offsetHeight);
	const ps = Array.from(document.querySelectorAll("input[type=password]")).filter(shown); 
	const u = ${JSON.stringify(user)}, p = ${JSON.stringify(pass)};
	if (ps.length === 0) { const n = Array.from(document.querySelectorAll("input")).find(i => /^(text|email)$/.test(i.type) && shown(i)); if (n) { put(n, u); return true } return false; }
	const scope = ps[0].form || document, all = Array.from(scope.querySelectorAll("input")).filter(i => /^(text|email|tel|)$/.test(i.type) && shown(i));
	let n = all.find(i => /username|email/.test(i.autocomplete || "")); if (!n) for (const i of all) if (i.compareDocumentPosition(ps[0]) & Node.DOCUMENT_POSITION_FOLLOWING) n = i;
	if (n && u !== "") put(n, u);
	put(ps[0], p); return true; })()`
}
function strongFill(pass) {
	return `(function () { ${setField()}
	const ps = Array.from(document.querySelectorAll("input[type=password]")).filter(e => !!(e.offsetWidth || e.offsetHeight));
	const fresh = ps.filter(p => /new-password/.test(p.autocomplete || "")); (fresh.length > 0 ? fresh : ps).forEach(p => put(p, ${JSON.stringify(pass)})); return ps.length; })()`
}
function contactFill(c) {
	return `(function () { ${setField()}
	const c = ${JSON.stringify(c)}, parts = c.name.trim().split(/\\s+/), first = parts[0] || "", last = parts.length > 1 ? parts[parts.length - 1] : "";
	const rules = [[/\\bemail\\b|e-?mail/i, c.email], [/full.?name|your.?name/i, c.name], [/given-name|first.?name|\\bfname/i, first], [/family-name|last.?name|surname|\\blname/i, last], [/\\bname\\b/i, c.name],
		[/\\btel\\b|phone|mobile/i, c.phone], [/street-address|address-line1|address.?1|street|\\baddress\\b/i, c.street], [/address-level2|city|town/i, c.city], [/postal-code|post.?code|zip|pin.?code/i, c.postcode], [/country/i, c.country]];
	let n = 0;
	for (const i of document.querySelectorAll("input")) {
		if (!/^(text|email|tel|)$/.test(i.type) || i.value !== "" || !(i.offsetWidth || i.offsetHeight)) continue;
		const key = [i.type === "email" ? "email" : i.type === "tel" ? "tel" : "", i.autocomplete, i.name, i.id, i.getAttribute("aria-label") || "", i.placeholder || ""].join(" ");
		for (const r of rules) if (r[1] && r[0].test(key)) { put(i, r[1]); n++; break; }
	}
	return n; })()`
}

// ---------- translation ----------
// Gathers the page's visible text, piece by piece; the pieces are translated and put back in place.
var trCollect = `(function () {
	const skip = /^(SCRIPT|STYLE|NOSCRIPT|TEXTAREA|CODE|PRE|SVG|MATH|KBD|SAMP|IFRAME)$/i;
	if (window.__wacosTr) window.__wacosTr.nodes.forEach((n, i) => { n.nodeValue = window.__wacosTr.orig[i] });
	const nodes = [], w = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT, { acceptNode: n => {
		const p = n.parentElement; if (!p || skip.test(p.tagName) || p.closest("[translate=no], .notranslate, [contenteditable=true]")) return NodeFilter.FILTER_REJECT;
		return /[\\p{L}]{2}/u.test(n.nodeValue) ? NodeFilter.FILTER_ACCEPT : NodeFilter.FILTER_REJECT; } });
	while (w.nextNode() && nodes.length < 6000) nodes.push(w.currentNode);
	const seen = nodes.filter(n => { const p = n.parentElement; return p.offsetWidth || p.offsetHeight || p.getClientRects().length });
	window.__wacosTr = { nodes: seen, orig: seen.map(n => n.nodeValue), title: document.title };
	return { texts: seen.map(n => n.nodeValue.trim()), title: document.title, lang: (document.documentElement.lang || "").toLowerCase() };
})()`
function trApply(start, list) {
	return `(function () { const t = window.__wacosTr; if (!t) return; const l = ${JSON.stringify(list)};
	l.forEach((s, i) => { const n = t.nodes[${start} + i]; if (!n || typeof s !== "string") return; const o = t.orig[${start} + i]; n.nodeValue = o.match(/^\\s*/)[0] + s + o.match(/\\s*$/)[0]; }); })()`
}
function trTitle(title) { return `document.title = ${JSON.stringify(title)}` }
var trRestore = `(function () { const t = window.__wacosTr; if (!t) return; t.nodes.forEach((n, i) => { n.nodeValue = t.orig[i] }); document.title = t.title; window.__wacosTr = null; })()`

// ---------- Picture in Picture ----------
// The page's main video is stretched over the whole page; the app then shows the page in a small floating window.
var pipFind = `(function () { const v = Array.from(document.querySelectorAll("video")).filter(v => v.readyState > 0 || v.currentSrc || v.src).sort((a, b) => (!b.paused - !a.paused) || (b.offsetWidth * b.offsetHeight - a.offsetWidth * a.offsetHeight))[0]; return !!v; })()`
var pipStart = `(function () {
	const v = Array.from(document.querySelectorAll("video")).filter(v => v.readyState > 0 || v.currentSrc || v.src).sort((a, b) => (!b.paused - !a.paused) || (b.offsetWidth * b.offsetHeight - a.offsetWidth * a.offsetHeight))[0];
	if (!v) return null;
	v.setAttribute("data-wacos-pip", "");
	for (let p = v.parentElement; p && p !== document.documentElement; p = p.parentElement) p.setAttribute("data-wacos-pip-up", "");
	let s = document.getElementById("wacos-pip-style");
	if (!s) { s = document.createElement("style"); s.id = "wacos-pip-style"; document.documentElement.appendChild(s); }
	s.textContent = "html, body { overflow: hidden !important; background: #000 !important; }" +
		"[data-wacos-pip-up] { transform: none !important; filter: none !important; backdrop-filter: none !important; perspective: none !important; contain: none !important; will-change: auto !important; clip-path: none !important; opacity: 1 !important; z-index: 2147483646 !important; }" +
		"body *:not([data-wacos-pip-up]):not([data-wacos-pip]) { visibility: hidden !important; }" +
		"[data-wacos-pip] { visibility: visible !important; position: fixed !important; left: 0 !important; top: 0 !important; width: 100vw !important; height: 100vh !important; max-width: none !important; max-height: none !important; margin: 0 !important; padding: 0 !important; border: 0 !important; object-fit: contain !important; background: #000 !important; z-index: 2147483647 !important; transform: none !important; }";
	v.controls = false;
	return { paused: v.paused, w: v.videoWidth || 16, h: v.videoHeight || 9 };
})()`
var pipStop = `(function () { const s = document.getElementById("wacos-pip-style"); if (s) s.remove();
	document.querySelectorAll("[data-wacos-pip]").forEach(e => e.removeAttribute("data-wacos-pip")); document.querySelectorAll("[data-wacos-pip-up]").forEach(e => e.removeAttribute("data-wacos-pip-up")); })()`
var pipToggle = `(function () { const v = document.querySelector("[data-wacos-pip]"); if (!v) return null; if (v.paused) v.play(); else v.pause(); return v.paused; })()`
var pipState = `(function () { const v = document.querySelector("[data-wacos-pip]"); return v ? { paused: v.paused, ended: v.ended, t: v.currentTime, d: v.duration || 0 } : null; })()`
function pipSeek(by) { return `(function () { const v = document.querySelector("[data-wacos-pip]"); if (v) v.currentTime = Math.max(0, v.currentTime + (${by})); })()` }

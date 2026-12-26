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
	var fonts = { sans: "Inter,'Noto Sans',system-ui,sans-serif", serif: "'Noto Serif',Georgia,'Times New Roman',serif", mono: "'JetBrains Mono',monospace" };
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

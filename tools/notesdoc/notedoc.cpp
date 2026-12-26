#include "notedoc.h"
#include <QClipboard>
#include <QFile>
#include <QGuiApplication>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QPageSize>
#include <QPdfWriter>
#include <QRegularExpression>
#include <QTextBlock>
#include <QTextDocument>

namespace {
// What a paragraph is, kept on its block format.
enum { PStyle = QTextFormat::UserProperty + 1, PList, PChecked, PQuote, PIndent, PMark = QTextFormat::UserProperty + 10 };
enum { Body, Title, Heading, Subheading, Mono };
enum { NoList, Bullet, Dash, Number, Check };
enum { Bold = 1, Italic = 2, Underline = 4, Strike = 8 };
const int sizes[] = { 15, 26, 20, 17, 14 };
// Highlighter colours: none, then purple, pink, orange, mint, blue (see-through, so they suit dark and light).
const QColor marks[] = { QColor(), QColor(175, 130, 255, 120), QColor(255, 105, 160, 120), QColor(255, 165, 50, 130), QColor(80, 215, 170, 120), QColor(90, 170, 255, 120) };
const int markCount = 6;
const QStringList styleNames = { "body", "title", "heading", "subheading", "mono" };
const QStringList listNames = { "", "bullet", "dash", "number", "check" };

int prop(const QTextBlock &b, int id) { return b.blockFormat().intProperty(id); }

void restyle(QTextCharFormat &f, int style, bool weight)
{
	f.setProperty(QTextFormat::FontPixelSize, sizes[style]);
	if (weight) f.setFontWeight(style == Title || style == Heading ? QFont::Bold : style == Subheading ? QFont::DemiBold : QFont::Normal);
	if (style == Mono) f.setFontFamilies({ "JetBrains Mono", "monospace" });
	else { f.clearProperty(QTextFormat::FontFamilies); f.clearProperty(QTextFormat::OldFontFamily); }
}

int flagsOf(const QTextCharFormat &f, int style)
{
	return (f.fontWeight() >= QFont::DemiBold && (style == Body || style == Mono) ? Bold : 0) | (f.fontItalic() ? Italic : 0)
		| (f.fontUnderline() ? Underline : 0) | (f.fontStrikeOut() ? Strike : 0);
}

QString esc(QString s) { return s.toHtmlEscaped().replace(QChar(0x2028), "<br>"); }
}

NoteDoc::NoteDoc(QObject *parent) : QObject(parent) {}

void NoteDoc::setDocument(QQuickTextDocument *d)
{
	if (d == m_quick) return;
	if (doc()) disconnect(doc(), nullptr, this, nullptr);
	m_quick = d;
	if (doc()) connect(doc(), &QTextDocument::contentsChange, this, &NoteDoc::changed);
	emit documentChanged();
	refresh();
}

void NoteDoc::setCursor(int p)
{
	if (p != m_pendingAt) m_pendingAt = -1;
	if (p == m_cursor) return;
	m_cursor = p;
	emit stateChanged();
}

QTextCursor NoteDoc::selection() const
{
	QTextCursor c(doc());
	const int last = doc()->characterCount() - 1;
	c.setPosition(qBound(0, hasSelection() ? m_selStart : m_cursor, last));
	if (hasSelection()) c.setPosition(qBound(0, m_selEnd, last), QTextCursor::KeepAnchor);
	return c;
}

// Sets everything a paragraph is. restyle also brings its letters to the style's size and weight.
void NoteDoc::applyBlock(QTextCursor &c, int style, int list, bool checked, bool quote, int indent, int align, bool rs)
{
	const QTextBlock b = c.block();
	const bool weight = rs && prop(b, PStyle) != style;
	QTextBlockFormat bf = b.blockFormat();
	bf.setProperty(PStyle, style); bf.setProperty(PList, list); bf.setProperty(PChecked, checked);
	bf.setProperty(PQuote, quote); bf.setProperty(PIndent, indent);
	bf.setLeftMargin((quote ? 16 : 0) + (list != NoList ? 28 : 0) + indent * 28);
	bf.setTopMargin(style == Heading ? 8 : style == Subheading ? 6 : 0);
	bf.setBottomMargin(style == Title ? 6 : style == Heading || style == Subheading ? 3 : list != NoList ? 2 : 0);
	bf.setLineHeight(118, QTextBlockFormat::ProportionalHeight);
	bf.setAlignment(align == 1 ? Qt::AlignHCenter : align == 2 ? Qt::AlignRight : Qt::AlignLeft);
	QTextCursor w(b);
	w.setBlockFormat(bf);
	if (!rs) return;
	struct Piece { int at, length; QTextCharFormat f; };
	QList<Piece> pieces;
	for (auto it = b.begin(); !it.atEnd(); ++it) pieces.append({ it.fragment().position(), it.fragment().length(), it.fragment().charFormat() });
	for (Piece &p : pieces) {
		restyle(p.f, style, weight);
		w.setPosition(p.at); w.setPosition(p.at + p.length, QTextCursor::KeepAnchor);
		w.setCharFormat(p.f);
	}
	w.setPosition(b.position());
	QTextCharFormat cf = w.blockCharFormat();
	restyle(cf, style, true);
	if (b.length() <= 1) { cf.setFontItalic(false); cf.setFontUnderline(false); cf.setFontStrikeOut(false); cf.clearBackground(); cf.clearProperty(PMark); }
	w.setBlockCharFormat(cf);
}

void NoteDoc::forBlocks(const std::function<void(QTextCursor &)> &fn)
{
	if (!doc()) return;
	QTextCursor sel = selection();
	const int from = doc()->findBlock(sel.selectionStart()).blockNumber(), to = doc()->findBlock(sel.selectionEnd()).blockNumber();
	m_applying = true;
	sel.beginEditBlock();
	for (int i = from; i <= to; i++) { QTextCursor c(doc()->findBlockByNumber(i)); fn(c); }
	sel.endEditBlock();
	m_applying = false;
	refresh();
}

void NoteDoc::apply(const QString &format, bool fresh)
{
	if (!doc()) return;
	m_loading = true; emit loadingChanged();
	m_pendingAt = -1;
	const QList<Block> list = parse(doc()->toPlainText(), format);
	QTextCursor c(doc());
	// The text arrives in whatever format the TextEdit's cursor last had: start from none.
	c.select(QTextCursor::Document);
	c.setCharFormat(QTextCharFormat());
	c.setBlockCharFormat(QTextCharFormat());
	c.setBlockFormat(QTextBlockFormat());
	int at = 0, n = 0;
	for (const Block &b : list) {
		QTextBlock tb = doc()->findBlockByNumber(n++);
		if (!tb.isValid()) break;
		c.setPosition(tb.position());
		applyBlock(c, fresh && n == 1 ? Title : b.style, b.list, b.checked, b.quote, b.indent, b.align, true);
		for (const Run &r : b.runs) {
			QTextCharFormat f;
			if (r.flags & Bold) f.setFontWeight(QFont::Bold);
			if (r.flags & Italic) f.setFontItalic(true);
			if (r.flags & Underline) f.setFontUnderline(true);
			if (r.flags & Strike) f.setFontStrikeOut(true);
			if (r.mark > 0 && r.mark < markCount) { f.setBackground(marks[r.mark]); f.setProperty(PMark, r.mark); }
			c.setPosition(tb.position() + qMin(r.start, tb.length() - 1));
			c.setPosition(tb.position() + qMin(r.start + r.length, tb.length() - 1), QTextCursor::KeepAnchor);
			c.mergeCharFormat(f);
		}
		at += tb.length();
	}
	doc()->clearUndoRedoStacks();
	doc()->setModified(false);
	m_loading = false; emit loadingChanged();
	refresh();
}

QString NoteDoc::text() const
{
	QStringList l;
	if (doc()) for (QTextBlock b = doc()->begin(); b.isValid(); b = b.next()) l << b.text();
	return l.join('\n');
}

// {"b":[[style,list,checked,quote,indent,align], ...one per paragraph...],"r":[[start,length,flags,mark], ...]}
QString NoteDoc::format() const
{
	if (!doc()) return {};
	QJsonArray bs, rs;
	int plainTail = 0;
	for (QTextBlock b = doc()->begin(); b.isValid(); b = b.next()) {
		const QTextBlockFormat f = b.blockFormat();
		const int style = prop(b, PStyle), align = f.alignment() & Qt::AlignHCenter ? 1 : f.alignment() & Qt::AlignRight ? 2 : 0;
		QJsonArray a { style, prop(b, PList), f.boolProperty(PChecked) ? 1 : 0, f.boolProperty(PQuote) ? 1 : 0, prop(b, PIndent), align };
		plainTail = a == QJsonArray { 0, 0, 0, 0, 0, 0 } ? plainTail + 1 : 0;
		bs.append(a);
		int start = -1, length = 0, flags = 0, mark = 0;
		auto flush = [&] { if (start >= 0 && (flags || mark)) rs.append(QJsonArray { start, length, flags, mark }); start = -1; };
		for (auto it = b.begin(); !it.atEnd(); ++it) {
			const QTextFragment fr = it.fragment();
			const int fl = flagsOf(fr.charFormat(), style), mk = fr.charFormat().intProperty(PMark);
			if (start >= 0 && fl == flags && mk == mark) { length += fr.length(); continue; }
			flush();
			start = fr.position(); length = fr.length(); flags = fl; mark = mk;
		}
		flush();
	}
	while (plainTail-- > 0) bs.removeLast();
	if (bs.isEmpty() && rs.isEmpty()) return {};
	return QString::fromUtf8(QJsonDocument(QJsonObject { { "b", bs }, { "r", rs } }).toJson(QJsonDocument::Compact));
}

QList<NoteDoc::Block> NoteDoc::parse(const QString &text, const QString &format)
{
	const QJsonObject o = QJsonDocument::fromJson(format.toUtf8()).object();
	const QJsonArray bs = o["b"].toArray(), rs = o["r"].toArray();
	QList<Block> out;
	QList<int> starts;
	int at = 0, n = 0;
	for (const QString &line : text.split('\n')) {
		Block b; b.text = line;
		const QJsonArray a = bs.at(n++).toArray();
		if (a.size() >= 6) {
			b.style = qBound(0, a[0].toInt(), 4); b.list = qBound(0, a[1].toInt(), 4); b.checked = a[2].toInt(); b.quote = a[3].toInt();
			b.indent = qBound(0, a[4].toInt(), 6); b.align = qBound(0, a[5].toInt(), 2);
		}
		starts << at; at += line.length() + 1;
		out << b;
	}
	for (const QJsonValue &v : rs) {
		const QJsonArray a = v.toArray();
		const int s = a[0].toInt(), l = a[1].toInt();
		int i = starts.size() - 1;
		while (i > 0 && starts[i] > s) i--;
		if (s - starts[i] < out[i].text.length() && l > 0) out[i].runs.append({ s - starts[i], qMin(l, out[i].text.length() - (s - starts[i])), a[2].toInt(), a[3].toInt() });
	}
	return out;
}

QList<NoteDoc::Block> NoteDoc::blocks(bool selectionOnly) const
{
	QList<Block> all = parse(text(), format());
	if (!selectionOnly || !hasSelection()) return all;
	QList<Block> out;
	int at = 0;
	for (Block b : all) {
		const int from = qMax(m_selStart - at, 0), to = qMin(m_selEnd - at, b.text.length());
		const int len = b.text.length();
		at += len + 1;
		if (to < from || (to == from && !(m_selStart <= at - len - 1 && m_selEnd >= at - 1))) continue;
		QList<Run> runs;
		for (Run r : b.runs) { const int s = qMax(r.start, from), e = qMin(r.start + r.length, to); if (e > s) runs.append({ s - from, e - s, r.flags, r.mark }); }
		b.text = b.text.mid(from, to - from); b.runs = runs;
		out << b;
	}
	return out;
}

bool NoteDoc::isOn(const QString &name) const
{
	if (!doc()) return false;
	const QTextCursor sel = selection();
	const QTextBlock b = doc()->findBlock(sel.selectionStart());
	const QTextBlockFormat bf = b.blockFormat();
	const int s = styleNames.indexOf(name), l = listNames.indexOf(name);
	if (s >= 0) return prop(b, PStyle) == s;
	if (l > 0) return prop(b, PList) == l;
	if (name == "quote") return bf.boolProperty(PQuote);
	if (name == "left") return !(bf.alignment() & (Qt::AlignHCenter | Qt::AlignRight));
	if (name == "center") return bf.alignment() & Qt::AlignHCenter;
	if (name == "right") return bf.alignment() & Qt::AlignRight;
	// The letters: the first selected one, or the one the cursor types after.
	QTextCursor c(doc());
	c.setPosition(hasSelection() ? qMin(m_selStart + 1, doc()->characterCount() - 1) : sel.position());
	QTextCharFormat f = c.charFormat();
	if (!hasSelection() && m_pendingAt == m_cursor) f.merge(m_pending);
	if (name == "bold") return f.fontWeight() >= QFont::DemiBold;
	if (name == "italic") return f.fontItalic();
	if (name == "underline") return f.fontUnderline();
	if (name == "strike") return f.fontStrikeOut();
	if (name.startsWith("mark")) return f.intProperty(PMark) == name.mid(4).toInt();
	return false;
}

void NoteDoc::command(const QString &name)
{
	if (!doc()) return;
	const int s = styleNames.indexOf(name), l = listNames.indexOf(name);
	auto attrs = [](QTextCursor &c, int &style, int &list, bool &checked, bool &quote, int &indent, int &align) {
		const QTextBlockFormat f = c.blockFormat();
		style = f.intProperty(PStyle); list = f.intProperty(PList); checked = f.boolProperty(PChecked); quote = f.boolProperty(PQuote);
		indent = f.intProperty(PIndent); align = f.alignment() & Qt::AlignHCenter ? 1 : f.alignment() & Qt::AlignRight ? 2 : 0;
	};
	const bool on = isOn(name);
	if (s >= 0 || l > 0 || name == "quote" || name == "indent" || name == "outdent" || name == "left" || name == "center" || name == "right") {
		forBlocks([&](QTextCursor &c) {
			int style, list, indent, align; bool checked, quote;
			attrs(c, style, list, checked, quote, indent, align);
			if (s >= 0) { style = s; if (s == Title || s == Heading || s == Subheading) list = NoList; }
			else if (l > 0) { list = on ? NoList : l; checked = false; if (list != NoList && style != Body && style != Mono) style = Body; if (list == NoList) indent = 0; }
			else if (name == "quote") quote = !on;
			else if (name == "indent") indent = qMin(indent + 1, 6);
			else if (name == "outdent") indent = qMax(indent - 1, 0);
			else align = name == "center" ? 1 : name == "right" ? 2 : 0;
			applyBlock(c, style, list, checked, quote, indent, align, true);
		});
		emit stateChanged();
		return;
	}
	QTextCharFormat f;
	if (name == "bold") f.setFontWeight(on ? QFont::Normal : QFont::Bold);
	else if (name == "italic") f.setFontItalic(!on);
	else if (name == "underline") f.setFontUnderline(!on);
	else if (name == "strike") f.setFontStrikeOut(!on);
	else if (name.startsWith("mark")) {
		const int m = qBound(0, name.mid(4).toInt(), markCount - 1);
		f.setProperty(PMark, m);
		f.setBackground(m == 0 ? QBrush(Qt::NoBrush) : QBrush(marks[m]));
	} else return;
	if (hasSelection()) {
		QTextCursor c = selection();
		m_applying = true; c.mergeCharFormat(f); m_applying = false;
		refresh();
	} else {
		if (m_pendingAt != m_cursor) m_pending = QTextCharFormat();
		m_pending.merge(f);
		m_pendingAt = m_cursor;
	}
	emit stateChanged();
}

QStringList NoteDoc::markColors() const
{
	QStringList l;
	for (int i = 0; i < markCount; i++) l << (i == 0 ? QString() : QColor(marks[i].red(), marks[i].green(), marks[i].blue()).name());
	return l;
}

int NoteDoc::enter()
{
	if (!doc() || hasSelection()) return -1;
	QTextCursor c = selection();
	const QTextBlock b = c.block();
	const QTextBlockFormat f = b.blockFormat();
	const int style = prop(b, PStyle), list = prop(b, PList), indent = prop(b, PIndent);
	const int align = f.alignment() & Qt::AlignHCenter ? 1 : f.alignment() & Qt::AlignRight ? 2 : 0;
	int at = -1;
	m_applying = true;
	c.beginEditBlock();
	if ((list != NoList || f.boolProperty(PQuote)) && b.text().isEmpty()) {
		// Return on an empty list line steps out one level, then ends the list (and a quote).
		if (list != NoList && indent > 0) applyBlock(c, style, list, false, f.boolProperty(PQuote), indent - 1, align, false);
		else applyBlock(c, style, NoList, false, false, 0, align, false);
		at = c.position();
	} else if ((style == Title || style == Heading || style == Subheading) && c.atBlockEnd()) {
		c.insertBlock();
		applyBlock(c, Body, NoList, false, false, 0, align, true);
		at = c.position();
	} else if (list == Check && f.boolProperty(PChecked)) {
		// The line after a ticked item starts unticked.
		c.insertBlock();
		applyBlock(c, style, list, false, f.boolProperty(PQuote), indent, align, false);
		at = c.position();
	}
	c.endEditBlock();
	m_applying = false;
	if (at >= 0) refresh();
	return at;
}

int NoteDoc::backspace()
{
	if (!doc() || hasSelection()) return -1;
	QTextCursor c = selection();
	if (!c.atBlockStart()) return -1;
	const QTextBlockFormat f = c.blockFormat();
	const int style = f.intProperty(PStyle), list = f.intProperty(PList), indent = f.intProperty(PIndent);
	const int align = f.alignment() & Qt::AlignHCenter ? 1 : f.alignment() & Qt::AlignRight ? 2 : 0;
	const bool quote = f.boolProperty(PQuote);
	if (list == NoList && !quote && indent == 0) return -1;
	m_applying = true;
	if (indent > 0) applyBlock(c, style, list, f.boolProperty(PChecked), quote, indent - 1, align, false);
	else if (list != NoList) applyBlock(c, style, NoList, false, quote, 0, align, false);
	else applyBlock(c, style, NoList, false, false, 0, align, false);
	m_applying = false;
	refresh();
	return c.position();
}

int NoteDoc::tab(bool back)
{
	if (!doc()) return -1;
	const QTextCursor c = selection();
	if (prop(doc()->findBlock(c.selectionStart()), PList) == NoList) return -1;
	command(back ? "outdent" : "indent");
	return m_cursor;
}

void NoteDoc::toggleCheck(int position)
{
	if (!doc()) return;
	QTextCursor c(doc()->findBlock(position));
	QTextBlockFormat f = c.blockFormat();
	if (f.intProperty(PList) != Check) return;
	f.setProperty(PChecked, !f.boolProperty(PChecked));
	m_applying = true; c.setBlockFormat(f); m_applying = false;
	refresh();
}

void NoteDoc::changed(int pos, int removed, int added)
{
	if (m_loading || m_applying) return;
	if (added > 0) {
		// What was just typed or pasted takes its paragraph's style (the TextEdit's cursor can carry an older
		// one along), and any format that was switched on before it with nothing selected.
		const bool had = m_pendingAt == pos && removed == 0;
		const QTextCharFormat extra = had ? m_pending : QTextCharFormat();
		if (had) m_pendingAt = pos + added;
		QMetaObject::invokeMethod(this, [this, pos, added, had, extra] {
			if (!doc() || pos + added > doc()->characterCount() - 1) return;
			struct Piece { int from, to; QTextCharFormat f; };
			QList<Piece> pieces;
			for (QTextBlock b = doc()->findBlock(pos); b.isValid() && b.position() < pos + added; b = b.next()) {
				const int style = prop(b, PStyle), from = qMax(pos, b.position()), to = qMin(pos + added, b.position() + b.length() - 1);
				const bool whole = from == b.position() && to == b.position() + b.length() - 1; // the paragraph was empty before
				for (auto it = b.begin(); !it.atEnd(); ++it) {
					const QTextFragment fr = it.fragment();
					const int s = qMax(from, fr.position()), e = qMin(to, fr.position() + fr.length());
					if (e <= s) continue;
					QTextCharFormat f = whole && !had ? b.charFormat() : fr.charFormat();
					restyle(f, style, style == Title || style == Heading || style == Subheading);
					if (had) f.merge(extra);
					if (f != fr.charFormat()) pieces.append({ s, e, f });
				}
			}
			if (pieces.isEmpty()) return;
			QTextCursor c(doc());
			m_applying = true;
			c.joinPreviousEditBlock();
			for (const Piece &p : pieces) { c.setPosition(p.from); c.setPosition(p.to, QTextCursor::KeepAnchor); c.setCharFormat(p.f); }
			c.endEditBlock();
			m_applying = false;
			refresh();
		}, Qt::QueuedConnection);
	}
	if (m_queued) return;
	m_queued = true;
	QMetaObject::invokeMethod(this, [this] { m_queued = false; refresh(); }, Qt::QueuedConnection);
}

void NoteDoc::refresh()
{
	QVariantList list;
	if (doc()) {
		int counters[8] = { 0 };
		for (QTextBlock b = doc()->begin(); b.isValid(); b = b.next()) {
			const QTextBlockFormat f = b.blockFormat();
			const int kind = f.intProperty(PList), indent = qBound(0, f.intProperty(PIndent), 6);
			if (kind == Number) { counters[indent]++; for (int i = indent + 1; i < 8; i++) counters[i] = 0; }
			else for (int i = kind == NoList ? 0 : indent; i < 8; i++) counters[i] = 0;
			if (kind == NoList && !f.boolProperty(PQuote)) continue;
			list.append(QVariantMap { { "pos", b.position() }, { "end", b.position() + b.length() - 1 }, { "kind", listNames.value(kind) },
				{ "label", kind == Number ? QString::number(counters[indent]) + "." : QString() }, { "checked", f.boolProperty(PChecked) },
				{ "quote", f.boolProperty(PQuote) }, { "inset", (kind != NoList ? 28 : 0) + indent * 28 }, { "size", sizes[qBound(0, f.intProperty(PStyle), 4)] } });
		}
	}
	if (list != m_markers) { m_markers = list; emit markersChanged(); }
	m_revision++;
	emit edited();
	emit stateChanged();
}

// ---------- out of the app: plain text, Markdown, PDF ----------
QString NoteDoc::toPlain(const QList<Block> &bs)
{
	QStringList out;
	int counters[8] = { 0 };
	for (const Block &b : bs) {
		if (b.list == Number) { counters[b.indent]++; for (int i = b.indent + 1; i < 8; i++) counters[i] = 0; }
		else for (int i = b.list == NoList ? 0 : b.indent; i < 8; i++) counters[i] = 0;
		const QString mark = b.list == Bullet ? QStringLiteral("\u2022 ") : b.list == Dash ? QStringLiteral("\u2013 ") : b.list == Number ? QString::number(counters[b.indent]) + ". "
			: b.list == Check ? (b.checked ? QStringLiteral("[x] ") : QStringLiteral("[ ] ")) : QString();
		QString t = b.text; t.replace(QChar(0x2028), '\n');
		out << QString(b.indent * 2, ' ') + mark + t;
	}
	return out.join('\n');
}

QString NoteDoc::toMarkdown(const QList<Block> &bs)
{
	QStringList out;
	bool code = false;
	int counters[8] = { 0 };
	for (int n = 0; n < bs.size(); n++) {
		const Block &b = bs[n];
		if (b.list == Number) { counters[b.indent]++; for (int i = b.indent + 1; i < 8; i++) counters[i] = 0; }
		else for (int i = b.list == NoList ? 0 : b.indent; i < 8; i++) counters[i] = 0;
		const bool mono = b.style == Mono && b.list == NoList;
		if (mono != code) { out << "```"; code = mono; }
		if (mono) { out << b.text; continue; }
		// the letters, with their marks
		QString t;
		QList<int> cuts { 0, int(b.text.length()) };
		for (const Run &r : b.runs) cuts << r.start << r.start + r.length;
		std::sort(cuts.begin(), cuts.end()); cuts.erase(std::unique(cuts.begin(), cuts.end()), cuts.end());
		for (int i = 0; i + 1 < cuts.size(); i++) {
			int fl = 0, mk = 0;
			for (const Run &r : b.runs) if (r.start <= cuts[i] && r.start + r.length >= cuts[i + 1]) { fl |= r.flags; mk = r.mark ? r.mark : mk; }
			QString piece = b.text.mid(cuts[i], cuts[i + 1] - cuts[i]);
			piece.replace(QRegularExpression("([\\\\`*_\\[\\]#])"), "\\\\1").replace(QChar(0x2028), "  \n");
			if (piece.trimmed().isEmpty()) { t += piece; continue; }
			const QString lead = piece.left(piece.length() - QString(piece).replace(QRegularExpression("^\\s+"), "").length());
			const QString core = piece.trimmed(), tail = piece.mid(lead.length() + core.length());
			QString w = core;
			if (b.style == Mono) w = "`" + core + "`";
			if (fl & Strike) w = "~~" + w + "~~";
			if (fl & Underline) w = "<u>" + w + "</u>";
			if (fl & Italic) w = "*" + w + "*";
			if ((fl & Bold) && (b.style == Body || b.style == Mono)) w = "**" + w + "**";
			if (mk) w = "==" + w + "==";
			t += lead + w + tail;
		}
		const QString lead = b.style == Title ? "# " : b.style == Heading ? "## " : b.style == Subheading ? "### " : QString();
		const QString item = b.list == Bullet || b.list == Dash ? "- " : b.list == Number ? QString::number(counters[b.indent]) + ". " : b.list == Check ? (b.checked ? "- [x] " : "- [ ] ") : QString();
		const bool listed = b.list != NoList, before = n > 0 && bs[n - 1].list != NoList && !(bs[n - 1].style == Mono && bs[n - 1].list == NoList);
		if (n > 0 && !(listed && before) && !(b.quote && bs[n - 1].quote) && !out.isEmpty() && out.last() != "```") out << "";
		out << (b.quote ? "> " : "") + QString(b.indent * (b.list == Number ? 3 : 2), ' ') + lead + item + t;
	}
	if (code) out << "```";
	return out.join('\n') + "\n";
}

QString NoteDoc::toHtml(const QList<Block> &bs)
{
	QString out;
	int counters[8] = { 0 };
	for (const Block &b : bs) {
		if (b.list == Number) { counters[b.indent]++; for (int i = b.indent + 1; i < 8; i++) counters[i] = 0; }
		else for (int i = b.list == NoList ? 0 : b.indent; i < 8; i++) counters[i] = 0;
		QString t;
		QList<int> cuts { 0, int(b.text.length()) };
		for (const Run &r : b.runs) cuts << r.start << r.start + r.length;
		std::sort(cuts.begin(), cuts.end()); cuts.erase(std::unique(cuts.begin(), cuts.end()), cuts.end());
		for (int i = 0; i + 1 < cuts.size(); i++) {
			int fl = 0, mk = 0;
			for (const Run &r : b.runs) if (r.start <= cuts[i] && r.start + r.length >= cuts[i + 1]) { fl |= r.flags; mk = r.mark ? r.mark : mk; }
			QString css;
			if (fl & Bold) css += "font-weight:700;";
			if (fl & Italic) css += "font-style:italic;";
			if (fl & (Underline | Strike)) css += QString("text-decoration:%1 %2;").arg(fl & Underline ? "underline" : "", fl & Strike ? "line-through" : "");
			if (mk > 0 && mk < markCount) css += QString("background-color:%1;").arg(QColor(marks[mk].red(), marks[mk].green(), marks[mk].blue()).lighter(140).name());
			const QString piece = esc(b.text.mid(cuts[i], cuts[i + 1] - cuts[i]));
			t += css.isEmpty() ? piece : "<span style=\"" + css + "\">" + piece + "</span>";
		}
		const QString mark = b.list == Bullet ? "\u2022&nbsp;&nbsp;" : b.list == Dash ? "\u2013&nbsp;&nbsp;" : b.list == Number ? QString::number(counters[b.indent]) + ".&nbsp;&nbsp;"
			: b.list == Check ? (b.checked ? "\u2611&nbsp;&nbsp;" : "\u2610&nbsp;&nbsp;") : QString();
		const int pt[] = { 11, 20, 15, 13, 10 };
		out += QString("<p align=\"%1\" style=\"margin-top:%2px;margin-right:0px;margin-bottom:%3px;margin-left:%4px;font-size:%5pt;font-weight:%6;%7%8\">%9%10</p>")
			.arg(b.align == 1 ? "center" : b.align == 2 ? "right" : "left").arg(b.style == Heading || b.style == Subheading ? 10 : 2).arg(b.style == Title ? 8 : 3)
			.arg((b.quote ? 14 : 0) + b.indent * 22 + (b.list != NoList ? 8 : 0)).arg(pt[b.style]).arg(b.style == Title || b.style == Heading ? 700 : b.style == Subheading ? 600 : 400)
			.arg(b.style == Mono ? "font-family:'JetBrains Mono',monospace;" : "").arg(b.quote ? "color:#555555;font-style:italic;" : "").arg(mark, t.isEmpty() ? "&nbsp;" : t);
	}
	return "<html><body style=\"font-family:Inter,sans-serif;color:#111111;\">" + out + "</body></html>";
}

QString NoteDoc::plain(bool selectionOnly) const { return toPlain(blocks(selectionOnly)); }
QString NoteDoc::markdown(bool selectionOnly) const { return toMarkdown(blocks(selectionOnly)); }
QString NoteDoc::plainOf(const QString &text, const QString &format) { return toPlain(parse(text, format)); }

QString NoteDoc::title() const
{
	if (doc()) for (QTextBlock b = doc()->begin(); b.isValid(); b = b.next()) if (!b.text().trimmed().isEmpty()) return b.text().trimmed();
	return QStringLiteral("New Note");
}

QStringList NoteDoc::links(bool selectionOnly) const
{
	QStringList out;
	static const QRegularExpression re("https?://[^\\s<>\"]+");
	auto it = re.globalMatch(plain(selectionOnly));
	while (it.hasNext()) {
		QString u = it.next().captured(0);
		while (!u.isEmpty() && QStringLiteral(".,;:)]!?").contains(u.back())) u.chop(1);
		if (!out.contains(u)) out << u;
	}
	return out;
}

bool NoteDoc::savePdf(const QString &path, bool selectionOnly) const
{
	QPdfWriter w(path);
	w.setPageSize(QPageSize(QPageSize::A4));
	w.setPageMargins(QMarginsF(18, 18, 18, 18), QPageLayout::Millimeter);
	w.setTitle(title());
	w.setCreator("WacOS Notes");
	QTextDocument d;
	d.setDefaultFont(QFont("Inter", 11));
	d.setHtml(toHtml(blocks(selectionOnly)));
	d.print(&w);
	return QFile::exists(path) && QFile(path).size() > 0;
}

bool NoteDoc::saveText(const QString &path, const QString &content) const
{
	QFile f(path);
	if (!f.open(QIODevice::WriteOnly | QIODevice::Truncate)) return false;
	const QByteArray data = content.toUtf8();
	return f.write(data) == data.size();
}

void NoteDoc::copy(const QString &text) const { QGuiApplication::clipboard()->setText(text); }

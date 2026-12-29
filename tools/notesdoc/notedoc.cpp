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
#include <QDateTime>
#include <QDir>
#include <QFileInfo>
#include <QImage>
#include <QImageReader>
#include <QMimeData>
#include <QPainter>
#include <QPainterPath>
#include <QTextBlock>
#include <QTextDocument>
#include <QSet>
#include <QTextTable>
#include <QUrl>

namespace {
// What a paragraph is, kept on its block format.
enum { PStyle = QTextFormat::UserProperty + 1, PList, PChecked, PQuote, PIndent, PMark = QTextFormat::UserProperty + 10, PLink, PObject, PKind };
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
		| (f.fontUnderline() && !f.boolProperty(PLink) ? Underline : 0) | (f.fontStrikeOut() ? Strike : 0);
}

QString esc(QString s) { return s.toHtmlEscaped().replace(QChar(0x2028), "<br>"); }
const QChar objectChar(0xfffc);
const QColor linkInk(47, 140, 255);
const QRegularExpression linkRe("(https?://|www\\.)[^\\s<>\"\\x{2028}\\x{fffc}]+");

// A stored file's name as the person knows it: without the number put in front to keep names apart.
QString shownName(const QString &stored) { const int dash = stored.indexOf('-'); return dash > 0 ? stored.mid(dash + 1) : stored; }

QTextTableFormat tableFormat(int cols)
{
	QTextTableFormat f;
	f.setBorder(1); f.setBorderStyle(QTextFrameFormat::BorderStyle_Solid); f.setBorderBrush(QColor(140, 140, 146));
	f.setBorderCollapse(true); f.setCellPadding(6); f.setCellSpacing(0);
	f.setTopMargin(6); f.setBottomMargin(6);
	f.setWidth(QTextLength(QTextLength::PercentageLength, 100));
	QList<QTextLength> widths;
	for (int i = 0; i < cols; i++) widths << QTextLength(QTextLength::PercentageLength, 100.0 / cols);
	f.setColumnWidthConstraints(widths);
	return f;
}

// The document as paragraphs: a block each, but all the blocks of one table cell count as one (joined by line breaks),
// so that a note's text has exactly one line per paragraph or cell.
struct Para { QTextBlock first; QList<QTextBlock> all; QTextTable *table; int row, col; };
QList<Para> paras(QTextDocument *d)
{
	QList<Para> out;
	if (!d) return out;
	for (QTextBlock b = d->begin(); b.isValid(); b = b.next()) {
		QTextCursor c(b);
		QTextTable *t = c.currentTable();
		const QTextTableCell cell = t ? t->cellAt(c) : QTextTableCell();
		const int r = t ? cell.row() : -1, k = t ? cell.column() : -1;
		if (t && !out.isEmpty() && out.last().table == t && out.last().row == r && out.last().col == k) out.last().all << b;
		else out.append({ b, { b }, t, r, k });
	}
	return out;
}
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

void NoteDoc::insertObject(QTextCursor &c, const Object &o)
{
	QTextImageFormat f;
	f.setName(QUrl::fromLocalFile(o.kind == 1 ? makeChip(o.file) : m_store + "/" + o.file).toString());
	f.setWidth(o.width); f.setHeight(o.height);
	f.setProperty(PObject, o.file); f.setProperty(PKind, o.kind);
	c.insertImage(f);
}

// An attached file is shown as a small card with its name and size: a picture made once and kept beside the files.
QString NoteDoc::makeChip(const QString &stored) const
{
	const QString dir = m_store + "/.cards", path = dir + "/" + stored + (m_dark ? "-dark.png" : ".png");
	if (QFile::exists(path)) return path;
	QDir().mkpath(dir);
	const QFileInfo info(m_store + "/" + stored);
	QImage img(520, 104, QImage::Format_ARGB32_Premultiplied);
	img.fill(Qt::transparent);
	QPainter p(&img);
	p.setRenderHint(QPainter::Antialiasing);
	p.scale(2, 2);
	p.setPen(QPen(m_dark ? QColor(255, 255, 255, 36) : QColor(0, 0, 0, 30), 1)); p.setBrush(m_dark ? QColor(58, 58, 64) : QColor(238, 238, 242));
	p.drawRoundedRect(QRectF(0.5, 0.5, 259, 51), 12, 12);
	QPainterPath sheet; // a sheet of paper with a folded corner
	sheet.moveTo(16, 12); sheet.lineTo(28, 12); sheet.lineTo(36, 20); sheet.lineTo(36, 40); sheet.lineTo(16, 40); sheet.closeSubpath();
	sheet.moveTo(28, 12); sheet.lineTo(28, 20); sheet.lineTo(36, 20);
	p.setBrush(Qt::NoBrush); p.setPen(QPen(QColor(10, 132, 255), 1.7, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
	p.drawPath(sheet);
	QFont f("Inter Variable"); f.setPixelSize(13); f.setWeight(QFont::DemiBold); p.setFont(f);
	p.setPen(m_dark ? QColor(240, 240, 244) : QColor(28, 28, 31));
	p.drawText(QRectF(48, 8, 200, 18), Qt::AlignVCenter | Qt::AlignLeft, p.fontMetrics().elidedText(shownName(stored), Qt::ElideMiddle, 200));
	const qint64 n = info.size();
	const QString size = n < 1024 ? QString::number(n) + " bytes" : n < 1048576 ? QString::number(n / 1024) + " KB" : QString::number(n / 1048576.0, 'f', 1) + " MB";
	f.setPixelSize(11); f.setWeight(QFont::Normal); p.setFont(f);
	p.setPen(m_dark ? QColor(170, 170, 178) : QColor(100, 100, 108));
	p.drawText(QRectF(48, 27, 200, 16), Qt::AlignVCenter | Qt::AlignLeft, (info.suffix().isEmpty() ? QString("File") : info.suffix().toUpper()) + ", " + size);
	p.end();
	img.save(path);
	return path;
}

void NoteDoc::load(const QString &text, const QString &format, bool fresh)
{
	if (!doc()) return;
	m_loading = true; emit loadingChanged();
	m_pendingAt = -1;
	const QList<Block> list = parse(text, format);
	QTextCursor c(doc());
	QTextCursor group(doc()); group.beginEditBlock();
	// Start from nothing, in no format (the TextEdit's cursor carries its last one along).
	c.select(QTextCursor::Document);
	c.removeSelectedText();
	c.setCharFormat(QTextCharFormat());
	c.setBlockCharFormat(QTextCharFormat());
	c.setBlockFormat(QTextBlockFormat());
	auto fill = [&](QTextCursor &at, const Block &b, bool title, qreal room) {
		const int start = at.position();
		at.insertText(b.text, QTextCharFormat());
		QTextCursor w(doc()); w.setPosition(start);
		applyBlock(w, title ? Title : b.style, b.list, b.checked, b.quote, b.indent, b.align, true);
		for (const Run &r : b.runs) {
			QTextCharFormat f;
			if (r.flags & Bold) f.setFontWeight(QFont::Bold);
			if (r.flags & Italic) f.setFontItalic(true);
			if (r.flags & Underline) f.setFontUnderline(true);
			if (r.flags & Strike) f.setFontStrikeOut(true);
			if (r.mark > 0 && r.mark < markCount) { f.setBackground(marks[r.mark]); f.setProperty(PMark, r.mark); }
			w.setPosition(start + r.start); w.setPosition(start + r.start + r.length, QTextCursor::KeepAnchor);
			w.mergeCharFormat(f);
		}
		for (const Object &o : b.objects) {
			if (o.at >= b.text.length() || b.text.at(o.at) != objectChar) continue;
			w.setPosition(start + o.at); w.setPosition(start + o.at + 1, QTextCursor::KeepAnchor);
			w.removeSelectedText();
			Object fit = o; // no wider than the page or its table cell
			if (fit.width > room) { fit.height = qMax(8, qRound(fit.height * room / fit.width)); fit.width = qMax(8, int(room)); }
			insertObject(w, fit);
		}
		at.setPosition(start + b.text.length());
	};
	bool reuse = true; // the block the cursor is in is empty and waiting
	for (int i = 0; i < list.size(); i++) {
		const Block &b = list[i];
		if (b.rows > 0 && i + b.rows * b.cols <= list.size()) {
			QTextTable *t = c.insertTable(b.rows, b.cols, tableFormat(b.cols));
			for (int k = 0; k < b.rows * b.cols; k++) {
				QTextCursor cell = t->cellAt(k / b.cols, k % b.cols).firstCursorPosition();
				fill(cell, list[i + k], false, qMax(60.0, (m_pageWidth - 2.0) / b.cols - 16));
			}
			i += b.rows * b.cols - 1;
			c.setPosition(t->lastPosition() + 1); // the block that follows every table
			reuse = true;
			continue;
		}
		if (!reuse) c.insertBlock(QTextBlockFormat(), QTextCharFormat());
		reuse = false;
		fill(c, b, fresh && i == 0, qMax(60, m_pageWidth));
	}
	for (QTextBlock b = doc()->begin(); b.isValid(); b = b.next()) relink(b);
	group.endEditBlock();
	doc()->clearUndoRedoStacks();
	doc()->setModified(false);
	m_loading = false; emit loadingChanged();
	refresh();
}

QString NoteDoc::text() const
{
	QStringList l;
	for (const Para &p : paras(doc())) {
		QStringList lines;
		for (const QTextBlock &b : p.all) lines << b.text();
		l << lines.join(QChar(0x2028));
	}
	return l.join('\n');
}

// {"b":[[style,list,checked,quote,indent,align], ...one per paragraph...],"r":[[start,length,flags,mark], ...],
//  "t":[[paragraph,rows,columns], ...tables...],"i":[[place,file,width,height,kind], ...pictures and attached files...]}
QString NoteDoc::format() const
{
	if (!doc()) return {};
	QJsonArray bs, rs, ts, is;
	int plainTail = 0, n = 0;
	for (const Para &p : paras(doc())) {
		const QTextBlock b = p.first;
		const QTextBlockFormat f = b.blockFormat();
		const int style = prop(b, PStyle), align = f.alignment() & Qt::AlignHCenter ? 1 : f.alignment() & Qt::AlignRight ? 2 : 0;
		QJsonArray a { style, prop(b, PList), f.boolProperty(PChecked) ? 1 : 0, f.boolProperty(PQuote) ? 1 : 0, prop(b, PIndent), align };
		plainTail = a == QJsonArray { 0, 0, 0, 0, 0, 0 } ? plainTail + 1 : 0;
		bs.append(a);
		if (p.table && p.row == 0 && p.col == 0) ts.append(QJsonArray { n, p.table->rows(), p.table->columns() });
		n++;
		int start = -1, length = 0, flags = 0, mark = 0;
		auto flush = [&] { if (start >= 0 && (flags || mark)) rs.append(QJsonArray { start, length, flags, mark }); start = -1; };
		for (const QTextBlock &part : p.all) {
			for (auto it = part.begin(); !it.atEnd(); ++it) {
				const QTextFragment fr = it.fragment();
				const QTextCharFormat cf = fr.charFormat();
				if (cf.hasProperty(PObject) && fr.text().contains(objectChar)) {
					flush();
					const QTextImageFormat img = cf.toImageFormat();
					for (int k = 0; k < fr.length(); k++) if (fr.text().at(k) == objectChar)
						is.append(QJsonArray { fr.position() + k, cf.stringProperty(PObject), int(img.width()), int(img.height()), cf.intProperty(PKind) });
					continue;
				}
				const int fl = flagsOf(cf, style), mk = cf.intProperty(PMark);
				if (start >= 0 && fl == flags && mk == mark && start + length == fr.position()) { length += fr.length(); continue; }
				flush();
				start = fr.position(); length = fr.length(); flags = fl; mark = mk;
			}
			flush();
		}
	}
	while (plainTail-- > 0) bs.removeLast();
	QJsonObject o;
	if (!bs.isEmpty()) o["b"] = bs;
	if (!rs.isEmpty()) o["r"] = rs;
	if (!ts.isEmpty()) o["t"] = ts;
	if (!is.isEmpty()) o["i"] = is;
	return o.isEmpty() ? QString() : QString::fromUtf8(QJsonDocument(o).toJson(QJsonDocument::Compact));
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
	auto blockOf = [&](int pos) { int i = starts.size() - 1; while (i > 0 && starts[i] > pos) i--; return i; };
	for (const QJsonValue &v : rs) {
		const QJsonArray a = v.toArray();
		const int s = a[0].toInt(), l = a[1].toInt(), i = blockOf(s);
		if (s - starts[i] < out[i].text.length() && l > 0) out[i].runs.append({ s - starts[i], qMin(l, int(out[i].text.length()) - (s - starts[i])), a[2].toInt(), a[3].toInt() });
	}
	for (const QJsonValue &v : o["i"].toArray()) {
		const QJsonArray a = v.toArray();
		const int s = a[0].toInt(), i = blockOf(s);
		const QString file = QFileInfo(a[1].toString()).fileName(); // a bare name: nothing outside the store
		if (!file.isEmpty() && s - starts[i] < out[i].text.length()) out[i].objects.append({ s - starts[i], file, qBound(8, a[2].toInt(), 2000), qBound(8, a[3].toInt(), 4000), a[4].toInt() == 1 ? 1 : 0 });
	}
	for (const QJsonValue &v : o["t"].toArray()) {
		const QJsonArray a = v.toArray();
		const int i = a[0].toInt(), rows = a[1].toInt(), cols = a[2].toInt();
		if (i <= 0 || rows < 1 || cols < 1 || rows > 200 || cols > 30 || i + rows * cols > out.size()) continue; // a paragraph always comes before a table
		bool taken = false;
		for (int k = 0; k < rows * cols; k++) taken |= out[i + k].cell;
		if (taken) continue;
		out[i].rows = rows; out[i].cols = cols;
		for (int k = 0; k < rows * cols; k++) out[i + k].cell = true;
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
		const int len = b.text.length(), from = qMax(m_selStart - at, 0), to = qMin(m_selEnd - at, len);
		at += len + 1;
		if (to < from || (to == from && len > 0)) continue;
		QList<Run> runs;
		for (Run r : b.runs) { const int s = qMax(r.start, from), e = qMin(r.start + r.length, to); if (e > s) runs.append({ s - from, e - s, r.flags, r.mark }); }
		QList<Object> objects;
		for (Object o : b.objects) if (o.at >= from && o.at < to) { o.at -= from; objects << o; }
		b.text = b.text.mid(from, to - from); b.runs = runs; b.objects = objects;
		b.rows = b.cols = 0; b.cell = false; // part of a table goes out as plain lines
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
	if (QTextTable *t = c.currentTable()) {
		// Return in a table goes to the cell below, and makes a new row under the last one.
		const QTextTableCell cell = t->cellAt(c);
		const int row = cell.row() + cell.rowSpan(), col = cell.column();
		if (row >= t->rows()) {
			t->insertRows(row, 1);
			for (int k = 0; k < t->columns(); k++) { QTextCursor w = t->cellAt(row, k).firstCursorPosition(); applyBlock(w, Body, NoList, false, false, 0, 0, true); }
		}
		at = t->cellAt(row, col).firstCursorPosition().position();
	} else if ((list != NoList || f.boolProperty(PQuote)) && b.text().isEmpty()) {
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
	if (list == NoList && !quote && indent == 0) {
		// The start of a table cell: there is nothing before it to delete.
		QTextTable *t = c.currentTable();
		return t && t->cellAt(c).firstCursorPosition().position() == c.position() ? c.position() : -1;
	}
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
	if (QTextTable *t = c.currentTable()) {
		// Tab walks the cells, row by row, and adds a row after the last cell.
		const QTextTableCell cell = t->cellAt(c);
		int n = cell.row() * t->columns() + cell.column() + (back ? -1 : 1);
		if (n < 0) return c.position();
		if (n >= t->rows() * t->columns()) {
			QTextCursor e(doc());
			m_applying = true;
			e.beginEditBlock();
			t->insertRows(t->rows(), 1);
			for (int k = 0; k < t->columns(); k++) { QTextCursor w = t->cellAt(t->rows() - 1, k).firstCursorPosition(); applyBlock(w, Body, NoList, false, false, 0, 0, true); }
			e.endEditBlock();
			m_applying = false;
			refresh();
		}
		return t->cellAt(n / t->columns(), n % t->columns()).lastCursorPosition().position();
	}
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
	// What was just typed or pasted takes its paragraph's style (the TextEdit's cursor can carry an older
	// one along), and any format that was switched on before it with nothing selected. Web addresses in
	// the paragraphs that changed are marked as links.
	const bool had = added > 0 && m_pendingAt == pos && removed == 0;
	const QTextCharFormat extra = had ? m_pending : QTextCharFormat();
	if (had) m_pendingAt = pos + added;
	QMetaObject::invokeMethod(this, [this, pos, added, had, extra] {
		if (!doc()) return;
		const int last = doc()->characterCount() - 1;
		if (pos > last) return;
		struct Piece { int from, to; QTextCharFormat f; };
		QList<Piece> pieces;
		if (added > 0 && pos + added <= last) for (QTextBlock b = doc()->findBlock(pos); b.isValid() && b.position() < pos + added; b = b.next()) {
			const int style = prop(b, PStyle), from = qMax(pos, b.position()), to = qMin(pos + added, b.position() + b.length() - 1);
			const bool whole = from == b.position() && to == b.position() + b.length() - 1; // the paragraph was empty before
			for (auto it = b.begin(); !it.atEnd(); ++it) {
				const QTextFragment fr = it.fragment();
				const int s = qMax(from, fr.position()), e = qMin(to, fr.position() + fr.length());
				if (e <= s || fr.charFormat().hasProperty(PObject) || fr.charFormat().isImageFormat()) continue;
				QTextCharFormat f = whole && !had ? b.charFormat() : fr.charFormat();
				restyle(f, style, style == Title || style == Heading || style == Subheading);
				if (had) f.merge(extra);
				if (f != fr.charFormat()) pieces.append({ s, e, f });
			}
		}
		QTextCursor c(doc());
		m_applying = true;
		c.joinPreviousEditBlock();
		for (const Piece &p : pieces) { c.setPosition(p.from); c.setPosition(p.to, QTextCursor::KeepAnchor); c.setCharFormat(p.f); }
		const int end = qMin(pos + added, last);
		for (QTextBlock b = doc()->findBlock(pos); b.isValid() && b.position() <= end; b = b.next()) relink(b);
		c.endEditBlock();
		m_applying = false;
		refresh();
	}, Qt::QueuedConnection);
}

// Web addresses in a paragraph are shown as links (blue and underlined), found again each time the paragraph changes.
void NoteDoc::relink(const QTextBlock &b)
{
	if (!doc() || !b.isValid()) return;
	const QString text = b.text();
	QList<QPair<int, int>> want, have;
	auto it = linkRe.globalMatch(text);
	while (it.hasNext()) {
		const QRegularExpressionMatch m = it.next();
		int s = m.capturedStart(), e = m.capturedEnd();
		while (e > s && QStringLiteral(".,;:)]!?'").contains(text.at(e - 1))) e--;
		if (e - s > 4) want << qMakePair(s, e);
	}
	struct Piece { int from, to; QTextCharFormat f; };
	QList<Piece> old;
	for (auto f = b.begin(); !f.atEnd(); ++f) {
		const QTextFragment fr = f.fragment();
		if (!fr.charFormat().boolProperty(PLink)) continue;
		const int s = fr.position() - b.position(), e = s + fr.length();
		if (!have.isEmpty() && have.last().second == s) have.last().second = e; else have << qMakePair(s, e);
		QTextCharFormat plain = fr.charFormat();
		plain.clearProperty(PLink); plain.clearForeground(); plain.setFontUnderline(false);
		old.append({ fr.position(), fr.position() + fr.length(), plain });
	}
	if (want == have) return;
	const bool was = m_applying;
	m_applying = true;
	QTextCursor c(doc());
	for (const Piece &p : old) { c.setPosition(p.from); c.setPosition(p.to, QTextCursor::KeepAnchor); c.setCharFormat(p.f); }
	QTextCharFormat link;
	link.setProperty(PLink, true); link.setForeground(linkInk); link.setFontUnderline(true);
	for (const auto &w : want) { c.setPosition(b.position() + w.first); c.setPosition(b.position() + w.second, QTextCursor::KeepAnchor); c.mergeCharFormat(link); }
	m_applying = was;
}

QString NoteDoc::linkAt(int position) const
{
	if (!doc() || position < 0) return {};
	const QTextBlock b = doc()->findBlock(position);
	if (!b.isValid()) return {};
	const int in = position - b.position();
	const QString text = b.text();
	auto it = linkRe.globalMatch(text);
	while (it.hasNext()) {
		const QRegularExpressionMatch m = it.next();
		int s = m.capturedStart(), e = m.capturedEnd();
		while (e > s && QStringLiteral(".,;:)]!?'").contains(text.at(e - 1))) e--;
		if (in >= s && in < e && e - s > 4) { const QString u = text.mid(s, e - s); return u.startsWith("www.") ? "https://" + u : u; }
	}
	return {};
}

// ---------- tables ----------
bool NoteDoc::inTable() const { return doc() && selection().currentTable(); }

int NoteDoc::tableCommand(const QString &name)
{
	if (!doc()) return -1;
	QTextCursor c(doc());
	c.setPosition(selection().selectionStart());
	QTextTable *t = c.currentTable();
	int at = -1;
	auto dress = [&](QTextTable *table, int row, int col) { QTextCursor w = table->cellAt(row, col).firstCursorPosition(); applyBlock(w, Body, NoList, false, false, 0, 0, true); };
	auto first = [](QTextTable *table, int row, int col) { return table->cellAt(row, col).firstCursorPosition().position(); };
	m_applying = true;
	c.beginEditBlock();
	if (name == "insert") {
		if (!t) {
			// After the cursor's paragraph, so that a table always has a line of text before and after it.
			c.movePosition(QTextCursor::EndOfBlock);
			t = c.insertTable(2, 2, tableFormat(2));
			for (int r = 0; r < 2; r++) for (int k = 0; k < 2; k++) dress(t, r, k);
			QTextCursor after(doc());
			after.setPosition(t->lastPosition() + 1);
			applyBlock(after, Body, NoList, false, false, 0, 0, true);
			at = first(t, 0, 0);
		}
	} else if (t) {
		const QTextTableCell cell = t->cellAt(c);
		const int row = cell.row(), col = cell.column(), rows = t->rows(), cols = t->columns();
		if (name == "addRow") {
			t->insertRows(row + 1, 1);
			for (int k = 0; k < cols; k++) dress(t, row + 1, k);
			at = first(t, row + 1, col);
		} else if (name == "addColumn" && cols < 30) {
			t->insertColumns(col + 1, 1);
			t->setFormat(tableFormat(cols + 1));
			for (int r = 0; r < rows; r++) dress(t, r, col + 1);
			// Pictures get narrower with their cells.
			const qreal room = qMax(60.0, (m_pageWidth - 2.0) / (cols + 1) - 16);
			struct Fit { int at; QTextImageFormat f; };
			QList<Fit> fits;
			for (QTextBlock b = doc()->findBlock(t->firstPosition()); b.isValid() && b.position() <= t->lastPosition(); b = b.next())
				for (auto it = b.begin(); !it.atEnd(); ++it) {
					QTextImageFormat f = it.fragment().charFormat().toImageFormat();
					if (!f.isValid() || !f.hasProperty(PObject) || f.width() <= room) continue;
					f.setHeight(qMax(8, qRound(f.height() * room / f.width()))); f.setWidth(qMax(8, int(room)));
					for (int k = 0; k < it.fragment().length(); k++) fits.append({ it.fragment().position() + k, f });
				}
			for (const Fit &f : fits) { QTextCursor w(doc()); w.setPosition(f.at); w.setPosition(f.at + 1, QTextCursor::KeepAnchor); w.setCharFormat(f.f); }
			at = first(t, row, col + 1);
		} else if (name == "deleteRow" && rows > 1) {
			t->removeRows(row, 1);
			at = first(t, qMin(row, rows - 2), col);
		} else if (name == "deleteColumn" && cols > 1) {
			t->removeColumns(col, 1);
			t->setFormat(tableFormat(cols - 1));
			at = first(t, row, qMin(col, cols - 2));
		} else if (name == "deleteTable" || name == "deleteRow" || name == "deleteColumn") {
			const int before = t->firstPosition() - 1;
			t->removeRows(0, rows); // taking every row takes the table
			at = qBound(0, before, doc()->characterCount() - 1);
		}
	}
	c.endEditBlock();
	m_applying = false;
	if (at >= 0) refresh();
	return at;
}

// ---------- pictures and attached files ----------
bool NoteDoc::place(const QString &stored)
{
	Object o { 0, stored, 260, 52, 1 };
	const QSize size = QImageReader(m_store + "/" + stored).size();
	QTextTable *t = selection().currentTable();
	// As wide as it is, up to what the page (or the table cell it goes in) has room for.
	const qreal room = t ? qMax(60.0, (m_pageWidth - 2.0) / t->columns() - 16) : qMin(420.0, qreal(m_pageWidth));
	if (t) o.width = qMin(260, int(room)), o.height = o.width * 52 / 260;
	if (size.isValid() && size.width() > 0) {
		const qreal k = qMin(1.0, room / size.width());
		o.width = qMax(8, qRound(size.width() * k)); o.height = qMax(8, qRound(size.height() * k)); o.kind = 0;
	}
	QTextCursor c = selection();
	m_applying = true;
	c.beginEditBlock();
	insertObject(c, o);
	// What is typed after it is plain text again, in the paragraph's style.
	QTextCharFormat f = c.block().charFormat();
	restyle(f, prop(c.block(), PStyle), true);
	c.setCharFormat(f);
	c.endEditBlock();
	m_applying = false;
	refresh();
	return true;
}

bool NoteDoc::attach(const QString &path)
{
	if (!doc() || m_store.isEmpty()) return false;
	const QFileInfo info(path.startsWith("file://") ? QUrl(path).toLocalFile() : path);
	if (!info.isFile() || !info.isReadable() || info.size() > 200ll * 1024 * 1024) return false;
	QDir().mkpath(m_store);
	QString name = info.fileName();
	name.replace(QRegularExpression("[\\x00-\\x1f/\\\\\"]"), "_");
	static int serial = 0;
	const QString stored = QString::number(QDateTime::currentMSecsSinceEpoch()) + QString::number(serial++ % 10) + "-" + name;
	if (!QFile::copy(info.absoluteFilePath(), m_store + "/" + stored)) return false;
	return place(stored);
}

bool NoteDoc::paste()
{
	if (!doc() || m_store.isEmpty()) return false;
	const QMimeData *data = QGuiApplication::clipboard()->mimeData();
	if (!data) return false;
	bool any = false;
	if (data->hasUrls()) {
		for (const QUrl &u : data->urls()) if (u.isLocalFile() && QFileInfo(u.toLocalFile()).isFile()) any = attach(u.toLocalFile()) || any;
		if (any) return true;
	}
	if (data->hasImage() && !data->hasText()) {
		const QImage img = qvariant_cast<QImage>(data->imageData());
		if (img.isNull()) return false;
		QDir().mkpath(m_store);
		const QString stored = QString::number(QDateTime::currentMSecsSinceEpoch()) + "0-Pasted Picture.png";
		return img.save(m_store + "/" + stored) && place(stored);
	}
	return false;
}

QString NoteDoc::objectAt(int position) const
{
	if (!doc() || position < 0 || position >= doc()->characterCount() - 1 || doc()->characterAt(position) != objectChar) return {};
	QTextCursor c(doc());
	c.setPosition(position + 1);
	const QString file = c.charFormat().stringProperty(PObject);
	return file.isEmpty() ? QString() : m_store + "/" + file;
}

void NoteDoc::discard(const QString &format, const QStringList &others) const
{
	if (m_store.isEmpty()) return;
	QSet<QString> kept;
	for (const QString &f : others) for (const QJsonValue &v : QJsonDocument::fromJson(f.toUtf8()).object()["i"].toArray()) kept << v.toArray().at(1).toString();
	for (const QJsonValue &v : QJsonDocument::fromJson(format.toUtf8()).object()["i"].toArray()) {
		const QString file = QFileInfo(v.toArray().at(1).toString()).fileName();
		if (file.isEmpty() || kept.contains(file)) continue;
		QFile::remove(m_store + "/" + file);
		QFile::remove(m_store + "/.cards/" + file + ".png");
		QFile::remove(m_store + "/.cards/" + file + "-dark.png");
	}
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
				{ "quote", f.boolProperty(PQuote) }, { "cell", QTextCursor(b).currentTable() != nullptr }, { "inset", (kind != NoList ? 28 : 0) + indent * 28 }, { "size", sizes[qBound(0, f.intProperty(PStyle), 4)] } });
		}
	}
	if (list != m_markers) { m_markers = list; emit markersChanged(); }
	m_revision++;
	emit edited();
	emit stateChanged();
}

// ---------- out of the app: plain text, Markdown, PDF ----------
namespace {
struct Counter {
	int n[8] = { 0 };
	template <class B> int step(const B &b) {
		if (b.list == 3) { n[b.indent]++; for (int i = b.indent + 1; i < 8; i++) n[i] = 0; }
		else for (int i = b.list == 0 ? 0 : b.indent; i < 8; i++) n[i] = 0;
		return n[b.indent];
	}
};
}

QString NoteDoc::toPlain(const QList<Block> &bs)
{
	QStringList out;
	Counter count;
	auto words = [](const Block &b) {
		QString t;
		for (int i = 0; i < b.text.length(); i++) {
			if (b.text.at(i) != objectChar) { t += b.text.at(i); continue; }
			for (const Object &o : b.objects) if (o.at == i) t += "[" + shownName(o.file) + "]";
		}
		return t;
	};
	for (int n = 0; n < bs.size(); n++) {
		const Block &b = bs[n];
		if (b.rows > 0 && n + b.rows * b.cols <= bs.size()) {
			for (int r = 0; r < b.rows; r++) {
				QStringList row;
				for (int k = 0; k < b.cols; k++) row << words(bs[n + r * b.cols + k]).replace(QChar(0x2028), ' ');
				out << row.join('\t');
			}
			n += b.rows * b.cols - 1;
			continue;
		}
		const int number = count.step(b);
		const QString mark = b.list == Bullet ? QStringLiteral("\u2022 ") : b.list == Dash ? QStringLiteral("\u2013 ") : b.list == Number ? QString::number(number) + ". "
			: b.list == Check ? (b.checked ? QStringLiteral("[x] ") : QStringLiteral("[ ] ")) : QString();
		out << QString(b.indent * 2, ' ') + mark + words(b).replace(QChar(0x2028), '\n');
	}
	return out.join('\n');
}

QString NoteDoc::toMarkdown(const QList<Block> &bs, const QString &store)
{
	QStringList out;
	bool code = false;
	Counter count;
	// the letters of a paragraph, with their marks
	auto letters = [&](const Block &b) {
		QString t;
		QList<int> cuts { 0, int(b.text.length()) };
		for (const Run &r : b.runs) cuts << r.start << r.start + r.length;
		for (const Object &o : b.objects) cuts << o.at << o.at + 1;
		std::sort(cuts.begin(), cuts.end()); cuts.erase(std::unique(cuts.begin(), cuts.end()), cuts.end());
		for (int i = 0; i + 1 < cuts.size(); i++) {
			int fl = 0, mk = 0;
			for (const Run &r : b.runs) if (r.start <= cuts[i] && r.start + r.length >= cuts[i + 1]) { fl |= r.flags; mk = r.mark ? r.mark : mk; }
			QString piece = b.text.mid(cuts[i], cuts[i + 1] - cuts[i]);
			if (piece == objectChar) {
				for (const Object &o : b.objects) if (o.at == cuts[i]) {
					const QString url = QString::fromLatin1(QUrl::fromLocalFile(store + "/" + o.file).toEncoded());
					t += QString(o.kind == 0 ? "![%1](%2)" : "[%1](%2)").arg(shownName(o.file), url);
				}
				continue;
			}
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
		return t;
	};
	for (int n = 0; n < bs.size(); n++) {
		const Block &b = bs[n];
		if (b.rows > 0 && n + b.rows * b.cols <= bs.size()) {
			if (code) { out << "```"; code = false; }
			if (!out.isEmpty() && !out.last().isEmpty()) out << "";
			for (int r = 0; r < b.rows; r++) {
				QStringList row;
				for (int k = 0; k < b.cols; k++) row << letters(bs[n + r * b.cols + k]).replace("  \n", "<br>").replace("|", "\\|");
				out << "| " + row.join(" | ") + " |";
				if (r == 0) out << "|" + QString(" --- |").repeated(b.cols);
			}
			out << "";
			n += b.rows * b.cols - 1;
			continue;
		}
		const int number = count.step(b);
		const bool mono = b.style == Mono && b.list == NoList;
		if (mono != code) { out << "```"; code = mono; }
		if (mono) { out << b.text; continue; }
		const QString t = letters(b);
		const QString lead = b.style == Title ? "# " : b.style == Heading ? "## " : b.style == Subheading ? "### " : QString();
		const QString item = b.list == Bullet || b.list == Dash ? "- " : b.list == Number ? QString::number(number) + ". " : b.list == Check ? (b.checked ? "- [x] " : "- [ ] ") : QString();
		const bool listed = b.list != NoList, before = n > 0 && bs[n - 1].list != NoList && !(bs[n - 1].style == Mono && bs[n - 1].list == NoList);
		if (n > 0 && !(listed && before) && !(b.quote && bs[n - 1].quote) && !out.isEmpty() && out.last() != "```" && !out.last().isEmpty()) out << "";
		out << (b.quote ? "> " : "") + QString(b.indent * (b.list == Number ? 3 : 2), ' ') + lead + item + t;
	}
	if (code) out << "```";
	return out.join('\n') + "\n";
}

QString NoteDoc::toHtml(const QList<Block> &bs, const QString &store)
{
	QString out;
	Counter count;
	auto para = [&](const Block &b) {
		const int number = count.step(b);
		QString t;
		QList<int> cuts { 0, int(b.text.length()) };
		for (const Run &r : b.runs) cuts << r.start << r.start + r.length;
		for (const Object &o : b.objects) cuts << o.at << o.at + 1;
		std::sort(cuts.begin(), cuts.end()); cuts.erase(std::unique(cuts.begin(), cuts.end()), cuts.end());
		for (int i = 0; i + 1 < cuts.size(); i++) {
			int fl = 0, mk = 0;
			for (const Run &r : b.runs) if (r.start <= cuts[i] && r.start + r.length >= cuts[i + 1]) { fl |= r.flags; mk = r.mark ? r.mark : mk; }
			const QString raw = b.text.mid(cuts[i], cuts[i + 1] - cuts[i]);
			if (raw == objectChar) {
				for (const Object &o : b.objects) if (o.at == cuts[i]) {
					if (o.kind == 0) t += QString("<img src=\"%1\" width=\"%2\" height=\"%3\">").arg(QString::fromLatin1(QUrl::fromLocalFile(store + "/" + o.file).toEncoded())).arg(o.width).arg(o.height);
					else t += "[" + esc(shownName(o.file)) + "]";
				}
				continue;
			}
			QString css;
			if (fl & Bold) css += "font-weight:700;";
			if (fl & Italic) css += "font-style:italic;";
			if (fl & (Underline | Strike)) css += QString("text-decoration:%1 %2;").arg(fl & Underline ? "underline" : "", fl & Strike ? "line-through" : "");
			if (mk > 0 && mk < markCount) css += QString("background-color:%1;").arg(QColor(marks[mk].red(), marks[mk].green(), marks[mk].blue()).lighter(140).name());
			const QString piece = esc(raw);
			t += css.isEmpty() ? piece : "<span style=\"" + css + "\">" + piece + "</span>";
		}
		const QString mark = b.list == Bullet ? "\u2022&nbsp;&nbsp;" : b.list == Dash ? "\u2013&nbsp;&nbsp;" : b.list == Number ? QString::number(number) + ".&nbsp;&nbsp;"
			: b.list == Check ? (b.checked ? "\u2611&nbsp;&nbsp;" : "\u2610&nbsp;&nbsp;") : QString();
		const int pt[] = { 11, 20, 15, 13, 10 };
		return QString("<p align=\"%1\" style=\"margin-top:%2px;margin-right:0px;margin-bottom:%3px;margin-left:%4px;font-size:%5pt;font-weight:%6;%7%8\">%9%10</p>")
			.arg(b.align == 1 ? "center" : b.align == 2 ? "right" : "left").arg(b.style == Heading || b.style == Subheading ? 10 : 2).arg(b.style == Title ? 8 : 3)
			.arg((b.quote ? 14 : 0) + b.indent * 22 + (b.list != NoList ? 8 : 0)).arg(pt[b.style]).arg(b.style == Title || b.style == Heading ? 700 : b.style == Subheading ? 600 : 400)
			.arg(b.style == Mono ? "font-family:'JetBrains Mono',monospace;" : "").arg(b.quote ? "color:#555555;font-style:italic;" : "").arg(mark, t.isEmpty() ? "&nbsp;" : t);
	};
	for (int n = 0; n < bs.size(); n++) {
		const Block &b = bs[n];
		if (b.rows > 0 && n + b.rows * b.cols <= bs.size()) {
			out += "<table border=\"1\" cellspacing=\"0\" cellpadding=\"5\" width=\"100%\" style=\"border-color:#999999;\">";
			for (int r = 0; r < b.rows; r++) {
				out += "<tr>";
				for (int k = 0; k < b.cols; k++) out += QString("<td width=\"%1%\">").arg(100 / b.cols) + para(bs[n + r * b.cols + k]) + "</td>";
				out += "</tr>";
			}
			out += "</table>";
			n += b.rows * b.cols - 1;
			continue;
		}
		out += para(b);
	}
	return "<html><body style=\"font-family:'Inter Variable',Inter,sans-serif;color:#111111;\">" + out + "</body></html>";
}

QString NoteDoc::plain(bool selectionOnly) const { return toPlain(blocks(selectionOnly)); }
QString NoteDoc::markdown(bool selectionOnly) const { return toMarkdown(blocks(selectionOnly), m_store); }
QString NoteDoc::plainOf(const QString &text, const QString &format) { return toPlain(parse(text, format)); }

QString NoteDoc::title() const
{
	if (doc()) for (QTextBlock b = doc()->begin(); b.isValid(); b = b.next()) {
		const QString t = b.text().remove(objectChar).trimmed();
		if (!t.isEmpty()) return t;
	}
	return QStringLiteral("New Note");
}

QStringList NoteDoc::links(bool selectionOnly) const
{
	QStringList out;
	static const QRegularExpression re("(https?://|www\\.)[^\\s<>\"\\x{fffc}]+");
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
	d.setDefaultFont(QFont("Inter Variable", 11));
	d.setHtml(toHtml(blocks(selectionOnly), m_store));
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

// Quick notes wait as text files in a folder until Notes takes them in (see /usr/bin/wacos-note).
QStringList NoteDoc::takeInbox(const QString &dir) const
{
	QDir d(dir);
	d.mkpath(".");
	QStringList out;
	for (const QString &name : d.entryList({ "*.txt" }, QDir::Files, QDir::Name)) {
		QFile f(d.filePath(name));
		if (!f.open(QIODevice::ReadOnly)) continue;
		QString t = QString::fromUtf8(f.read(1 << 20));
		f.close();
		f.remove();
		t.replace("\r\n", "\n");
		t = t.trimmed();
		if (!t.isEmpty()) out << t;
	}
	return out;
}

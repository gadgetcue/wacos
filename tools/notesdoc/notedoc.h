// The rich text behind the Notes app (shell/app-notes.qml). QML's TextEdit can show a formatted
// document but cannot make lists, checklists, headings or highlights by itself, so this helper
// edits the TextEdit's own QTextDocument, and reads and writes a note as plain text plus a short
// format string (the same split MacDock's notes use: the text stays readable by anything).
#pragma once
#include <QObject>
#include <QQuickTextDocument>
#include <QTextCharFormat>
#include <QTextCursor>
#include <functional>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

class NoteDoc : public QObject {
	Q_OBJECT
	QML_ELEMENT
	Q_PROPERTY(QQuickTextDocument *document READ document WRITE setDocument NOTIFY documentChanged)
	Q_PROPERTY(int cursor READ cursor WRITE setCursor NOTIFY stateChanged)
	Q_PROPERTY(int selectionStart MEMBER m_selStart NOTIFY stateChanged)
	Q_PROPERTY(int selectionEnd MEMBER m_selEnd NOTIFY stateChanged)
	Q_PROPERTY(int revision READ revision NOTIFY edited)        // goes up with every change to the text or its format
	Q_PROPERTY(QVariantList markers READ markers NOTIFY markersChanged) // bullets, numbers, checkboxes and quote bars to draw
	Q_PROPERTY(bool loading READ loading NOTIFY loadingChanged)

public:
	explicit NoteDoc(QObject *parent = nullptr);
	QQuickTextDocument *document() const { return m_quick; }
	void setDocument(QQuickTextDocument *d);
	int cursor() const { return m_cursor; }
	void setCursor(int p);
	int revision() const { return m_revision; }
	QVariantList markers() const { return m_markers; }
	bool loading() const { return m_loading; }

	// The TextEdit holds the note's plain text already; this lays its format over it. A fresh note starts with a title line.
	Q_INVOKABLE void apply(const QString &format, bool fresh = false);
	Q_INVOKABLE QString text() const;
	Q_INVOKABLE QString format() const;
	Q_INVOKABLE bool isOn(const QString &name) const;
	Q_INVOKABLE void command(const QString &name);
	// Keys the lists and headings take over. Each returns where the cursor belongs afterwards, or -1 when the key is not theirs.
	Q_INVOKABLE int enter();
	Q_INVOKABLE int backspace();
	Q_INVOKABLE int tab(bool back);
	Q_INVOKABLE void toggleCheck(int position);
	Q_INVOKABLE QStringList markColors() const;

	// For sharing: the selection when there is one, else the whole note.
	Q_INVOKABLE bool hasSelection() const { return m_selEnd > m_selStart; }
	Q_INVOKABLE QString plain(bool selectionOnly = false) const;
	Q_INVOKABLE QString markdown(bool selectionOnly = false) const;
	Q_INVOKABLE QString title() const;
	Q_INVOKABLE QStringList links(bool selectionOnly = false) const;
	Q_INVOKABLE bool savePdf(const QString &path, bool selectionOnly = false) const;
	Q_INVOKABLE bool saveText(const QString &path, const QString &content) const;
	Q_INVOKABLE void copy(const QString &text) const;
	// The same, for a note that is not open (the list's menu).
	Q_INVOKABLE static QString plainOf(const QString &text, const QString &format);

signals:
	void documentChanged();
	void stateChanged();
	void edited();
	void markersChanged();
	void loadingChanged();

private:
	struct Run { int start, length, flags, mark; };
	struct Block { int style = 0, list = 0, indent = 0, align = 0; bool checked = false, quote = false; QString text; QList<Run> runs; };
	QTextDocument *doc() const { return m_quick ? m_quick->textDocument() : nullptr; }
	QTextCursor selection() const;
	void applyBlock(QTextCursor &c, int style, int list, bool checked, bool quote, int indent, int align, bool restyle);
	void forBlocks(const std::function<void(QTextCursor &)> &fn);
	void changed(int pos, int removed, int added);
	void refresh();
	QList<Block> blocks(bool selectionOnly) const;
	static QList<Block> parse(const QString &text, const QString &format);
	static QString toPlain(const QList<Block> &b);
	static QString toMarkdown(const QList<Block> &b);
	static QString toHtml(const QList<Block> &b);

	QQuickTextDocument *m_quick = nullptr;
	int m_cursor = 0, m_selStart = 0, m_selEnd = 0, m_revision = 0;
	bool m_loading = false, m_applying = false, m_queued = false;
	QVariantList m_markers;
	// A format switched on with nothing selected: it applies to what is typed next at this place.
	QTextCharFormat m_pending;
	int m_pendingAt = -1;
};

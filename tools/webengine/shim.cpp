// Loaded into the shell runtime (LD_PRELOAD, see /usr/bin/wacos-app) for the Web app only.
// The runtime has no switch for the web engine, and the engine must be set up before the
// application object exists, so this does it when the library is loaded. It also gives the
// Web app's QML one type, Shield, which blocks known trackers and counts what it blocked.
#include <QtWebEngineQuick/qtwebenginequickglobal.h>
#include <QtWebEngineQuick/QQuickWebEngineProfile>
#include <QtWebEngineCore/QWebEngineUrlRequestInterceptor>
#include <QtWebEngineCore/QWebEngineUrlRequestInfo>
#include <QtWebEngineCore/QWebEngineCookieStore>
#include <QtWebEngineCore/QWebEngineExtensionManager>
#include <QtWebEngineCore/QWebEngineExtensionInfo>
#include <QtQml/qqml.h>
#include <QFile>
#include <QSet>
#include <QUrl>
#include <cstdlib>
#include <dlfcn.h>

// The part of a host that names the site: the last two labels, or three under a two-part ending such as co.uk.
static QString siteOf(const QString &host)
{
	const QStringList p = host.split(QLatin1Char('.'), Qt::SkipEmptyParts);
	if (p.size() <= 2) return host;
	static const QSet<QString> second{ "co", "com", "org", "net", "gov", "ac", "edu" };
	const int keep = (p.last().size() == 2 && second.contains(p.at(p.size() - 2))) ? 3 : 2;
	return p.mid(p.size() - keep).join(QLatin1Char('.'));
}

class Shield : public QWebEngineUrlRequestInterceptor
{
	Q_OBJECT
	Q_PROPERTY(QQuickWebEngineProfile *profile READ profile WRITE setProfile NOTIFY profileChanged)
	Q_PROPERTY(bool blockTrackers MEMBER m_block NOTIFY changed)
	Q_PROPERTY(bool askNotToTrack MEMBER m_gpc NOTIFY changed)
	Q_PROPERTY(bool httpsFirst MEMBER m_https NOTIFY changed)
	Q_PROPERTY(QString list READ list WRITE setList NOTIFY listChanged)
	Q_PROPERTY(int count READ count NOTIFY listChanged)
public:
	explicit Shield(QObject *parent = nullptr) : QWebEngineUrlRequestInterceptor(parent) {}
	QQuickWebEngineProfile *profile() const { return m_profile; }
	void setProfile(QQuickWebEngineProfile *p)
	{
		if (p == m_profile) return;
		m_profile = p;
		if (p) p->setUrlRequestInterceptor(this);
		emit profileChanged();
	}
	QString list() const { return m_path; }
	int count() const { return m_hosts.size(); }
	// A text file with one tracker domain per line; lines starting with # are notes.
	void setList(const QString &path)
	{
		m_path = path;
		m_hosts.clear();
		QFile f(path);
		if (f.open(QIODevice::ReadOnly)) {
			while (!f.atEnd()) {
				const QByteArray line = f.readLine().trimmed();
				if (!line.isEmpty() && !line.startsWith('#')) m_hosts.insert(QString::fromLatin1(line).toLower());
			}
		}
		emit listChanged();
	}
	void interceptRequest(QWebEngineUrlRequestInfo &info) override
	{
		const QUrl url = info.requestUrl();
		const QString scheme = url.scheme();
		if (scheme != QLatin1String("http") && scheme != QLatin1String("https")) return;
		if (m_gpc) {
			info.setHttpHeader("Sec-GPC", "1");
			info.setHttpHeader("DNT", "1");
		}
		const bool page = info.resourceType() == QWebEngineUrlRequestInfo::ResourceTypeMainFrame;
		if (m_https && page && scheme == QLatin1String("http") && !isLocal(url.host())) {
			QUrl up = url;
			up.setScheme(QStringLiteral("https"));
			if (up.port() == 80) up.setPort(-1);
			if (!m_noHttps.contains(url.host())) { info.redirect(up); return; }
		}
		if (!m_block || page) return;
		const QString first = info.firstPartyUrl().host().toLower();
		const QString host = url.host().toLower();
		if (first.isEmpty() || siteOf(first) == siteOf(host)) return;
		// Walk up the host: a.b.tracker.com matches an entry for tracker.com.
		QStringView rest(host);
		while (true) {
			if (m_hosts.contains(rest.toString())) {
				info.block(true);
				emit blocked(siteOf(rest.toString()), first);
				return;
			}
			const qsizetype dot = rest.indexOf(QLatin1Char('.'));
			if (dot < 0 || rest.mid(dot + 1).indexOf(QLatin1Char('.')) < 0) break;
			rest = rest.mid(dot + 1);
		}
	}
	// A site that has no secure version: stop sending it there (the page asks for this after a failed load).
	// Remove All Website Data: every cookie of the profile.
	Q_INVOKABLE void clearCookies() { if (m_profile) m_profile->cookieStore()->deleteAllCookies(); }
	Q_INVOKABLE void allowInsecure(const QString &host) { m_noHttps.insert(host); }
	// Switch an extension (by its folder) on or off. Done here because the engine crashes when
	// QML hands an extension record back to its manager.
	Q_INVOKABLE bool setExtensionOn(const QString &path, bool on) {
		if (!m_profile) return false;
		auto *m = m_profile->extensionManager();
		const auto all = m->extensions();
		for (const auto &e : all) if (e.path() == path) { if (e.isEnabled() != on) m->setExtensionEnabled(e, on); return true; }
		return false;
	}
	Q_INVOKABLE bool unloadExtension(const QString &path) {
		if (!m_profile) return false;
		auto *m = m_profile->extensionManager();
		const auto all = m->extensions();
		for (const auto &e : all) if (e.path() == path) { m->unloadExtension(e); return true; }
		return false;
	}
signals:
	void profileChanged();
	void changed();
	void listChanged();
	void blocked(const QString &tracker, const QString &page);
private:
	static bool isLocal(const QString &h)
	{
		return h == QLatin1String("localhost") || h.endsWith(QLatin1String(".local")) || h.startsWith(QLatin1String("127."))
			|| h.startsWith(QLatin1String("192.168.")) || h.startsWith(QLatin1String("10.")) || !h.contains(QLatin1Char('.'));
	}
	QQuickWebEngineProfile *m_profile = nullptr;
	bool m_block = true, m_gpc = true, m_https = false;
	QString m_path;
	QSet<QString> m_hosts, m_noHttps;
};

namespace {
struct Start {
	Start()
	{
		// The page processes the engine starts must not load this library again.
		unsetenv("LD_PRELOAD");
		QtWebEngineQuick::initialize();
		qmlRegisterType<Shield>("WacosWeb", 1, 0, "Shield");
	}
} start;
}

// The shell runtime creates its application object with an empty argument list, and the web
// engine refuses to start without a program name. These two stand in front of Qt's own
// constructors (this library is loaded first) and hand them a one-word argument list.
static int g_argc = 1;
static char g_name[] = "wacos-web";
static char *g_argv[] = { g_name, nullptr };
using AppCtor = void (*)(void *, int &, char **, int);
extern "C" {
Q_DECL_EXPORT void _ZN12QApplicationC1ERiPPci(void *self, int &argc, char **argv, int flags)
{
	static AppCtor real = reinterpret_cast<AppCtor>(dlsym(RTLD_NEXT, "_ZN12QApplicationC1ERiPPci"));
	if (argc < 1 || !argv || !argv[0]) real(self, g_argc, g_argv, flags); else real(self, argc, argv, flags);
}
Q_DECL_EXPORT void _ZN15QGuiApplicationC1ERiPPci(void *self, int &argc, char **argv, int flags)
{
	static AppCtor real = reinterpret_cast<AppCtor>(dlsym(RTLD_NEXT, "_ZN15QGuiApplicationC1ERiPPci"));
	if (argc < 1 || !argv || !argv[0]) real(self, g_argc, g_argv, flags); else real(self, argc, argv, flags);
}
}

#include "shim.moc"

// WacOS window frame.
//
// A native KWin decoration: three round buttons on the left, a centred title, a soft
// shadow, and the same corner radius on all four corners of the window. The QML frame
// it replaces could only round the title bar, because the corner radius of the window
// content is part of the native decoration interface.
#include <KDecoration3/DecoratedWindow>
#include <KDecoration3/Decoration>
#include <KDecoration3/DecorationButton>
#include <KDecoration3/DecorationSettings>
#include <KDecoration3/DecorationShadow>
#include <KPluginFactory>

#include <QFile>
#include <QFileInfo>
#include <QDateTime>
#include <QDir>
#include <QFont>
#include <QJsonDocument>
#include <QJsonObject>
#include <QFontMetricsF>
#include <QImage>
#include <QPainter>
#include <QPainterPath>

#include <algorithm>
#include <cmath>
#include <memory>

using namespace KDecoration3;

namespace
{
constexpr qreal TitleHeight = 30;
// The window buttons, as in shell/TrafficLights.qml: 15 px discs, 26 px from centre to centre, 18 px in from the corner.
constexpr qreal ButtonSize = 15;
constexpr qreal ButtonGap = 11;
constexpr qreal ButtonLeft = 18;
constexpr int ShadowSize = 44;
constexpr int ShadowOffset = 12;

bool isDark(const QColor &c)
{
    return c.redF() * 0.299 + c.greenF() * 0.587 + c.blueF() * 0.114 < 0.5;
}

// The glass choices of the desktop shell (~/.config/wacos/settings.json), read again when the file changes.
struct GlassPrefs {
    bool dark = true;
    qreal solid = 0.764;
    qreal corner = 16; // System Settings > Appearance > Window corners
};
GlassPrefs glassPrefs()
{
    static GlassPrefs prefs;
    static QDateTime stamp;
    const QString path = QDir::homePath() + QStringLiteral("/.config/wacos/settings.json");
    const QDateTime changed = QFileInfo(path).lastModified();
    if (changed != stamp) {
        stamp = changed;
        QFile file(path);
        if (file.open(QIODevice::ReadOnly)) {
            const QJsonObject o = QJsonDocument::fromJson(file.readAll()).object();
            prefs.dark = o.value(QStringLiteral("dark")).toBool(true);
            const QString mode = o.value(QStringLiteral("appGlass")).toString(QStringLiteral("liquid"));
            const int level = o.value(QStringLiteral("glassLevel")).toInt(20);
            prefs.corner = std::clamp(o.value(QStringLiteral("opts")).toObject().value(QStringLiteral("win-radius")).toDouble(16), 0.0, 30.0);
            prefs.solid = mode == QLatin1String("off") ? 1.0 : mode == QLatin1String("frosted") ? 0.90 : 0.72 + 0.22 * level / 100.0;
        }
    }
    return prefs;
}

// One shadow picture for all windows of a kind (active or not).
std::shared_ptr<DecorationShadow> makeShadow(bool active, qreal corner)
{
    const int size = ShadowSize;
    const int side = size * 2 + 64;
    QImage image(side, side + ShadowOffset, QImage::Format_ARGB32_Premultiplied);
    image.fill(Qt::transparent);
    QPainter p(&image);
    p.setRenderHint(QPainter::Antialiasing);
    p.setPen(Qt::NoPen);
    // Rings of falling strength stand in for a blur.
    const qreal strength = active ? 0.34 : 0.18;
    const int steps = size;
    for (int i = 0; i < steps; ++i) {
        const qreal t = qreal(i) / steps; // 0 at the outer edge
        const qreal alpha = strength * std::pow(t, 2.4) / steps * 6.0;
        const qreal inset = i;
        p.setBrush(QColor(0, 0, 0, std::clamp(int(alpha * 255), 0, 255)));
        p.drawRoundedRect(QRectF(inset, inset + ShadowOffset, side - 2 * inset, side - 2 * inset), corner + size - inset, corner + size - inset);
    }
    // The window covers the middle, so cut it out to keep translucent windows clean.
    p.setCompositionMode(QPainter::CompositionMode_Clear);
    p.setBrush(Qt::black);
    p.drawRoundedRect(QRectF(size, size, side - 2 * size, side - 2 * size), corner, corner);
    p.end();

    auto shadow = std::make_shared<DecorationShadow>();
    shadow->setPadding(QMarginsF(size, size, size, size + ShadowOffset));
    // The corners of the picture are never stretched, so the stretched part starts past the widest corner (30).
    shadow->setInnerShadowRect(QRectF(size + 31, size + 31, side - 2 * size - 62, side - 2 * size - 62));
    shadow->setShadow(image);
    return shadow;
}
}

class WacosDecoration;

class WacosButton : public DecorationButton
{
    Q_OBJECT
public:
    WacosButton(DecorationButtonType type, WacosDecoration *decoration);
    void paint(QPainter *painter, const QRectF &repaintArea) override;

private:
    WacosDecoration *m_deco;
};

class WacosDecoration : public Decoration
{
    Q_OBJECT
public:
    explicit WacosDecoration(QObject *parent = nullptr, const QVariantList &args = QVariantList())
        : Decoration(parent, args)
    {
    }

    bool init() override
    {
        auto w = window();
        const DecorationButtonType types[3] = {DecorationButtonType::Close, DecorationButtonType::Minimize, DecorationButtonType::Maximize};
        for (int i = 0; i < 3; ++i) {
            auto b = new WacosButton(types[i], this);
            b->setGeometry(QRectF(ButtonLeft + i * (ButtonSize + ButtonGap), (TitleHeight - ButtonSize) / 2, ButtonSize, ButtonSize));
            connect(b, &DecorationButton::hoveredChanged, this, [this](bool) {
                refreshButtons();
            });
            m_buttons[i] = b;
        }
        m_buttons[0]->setEnabled(w->isCloseable());
        m_buttons[1]->setEnabled(w->isMinimizeable());
        m_buttons[2]->setEnabled(w->isMaximizeable());
        connect(w, &DecoratedWindow::closeableChanged, m_buttons[0], &DecorationButton::setEnabled);
        connect(w, &DecoratedWindow::minimizeableChanged, m_buttons[1], &DecorationButton::setEnabled);
        connect(w, &DecoratedWindow::maximizeableChanged, m_buttons[2], &DecorationButton::setEnabled);

        connect(w, &DecoratedWindow::activeChanged, this, &WacosDecoration::refresh);
        connect(w, &DecoratedWindow::captionChanged, this, [this]() {
            update();
        });
        connect(w, &DecoratedWindow::paletteChanged, this, [this]() {
            update();
        });
        connect(w, &DecoratedWindow::maximizedChanged, this, &WacosDecoration::refresh);
        connect(w, &DecoratedWindow::widthChanged, this, &WacosDecoration::refresh);
        connect(w, &DecoratedWindow::heightChanged, this, &WacosDecoration::layout);
        connect(settings().get(), &DecorationSettings::reconfigured, this, &WacosDecoration::refresh);
        refresh();
        return true;
    }

    bool anyButtonHovered() const
    {
        for (auto b : m_buttons) {
            if (b && b->isHovered()) {
                return true;
            }
        }
        return false;
    }

    // The built-in apps are glass from edge to edge: their bar is the same glass as their content.
    bool isGlassApp() const
    {
        const QString cls = window()->windowClass();
        // The desktop shell's own windows (Settings, the Mac installer) still use this frame's bar.
        return cls.contains(QLatin1String("org.wacos."), Qt::CaseInsensitive);
    }

    QColor barColor() const
    {
        auto w = window();
        if (isGlassApp()) {
            const GlassPrefs prefs = glassPrefs();
            return prefs.dark ? QColor::fromRgbF(0.11, 0.115, 0.135, prefs.solid) : QColor::fromRgbF(0.95, 0.955, 0.965, prefs.solid);
        }
        return w->color(w->isActive() ? ColorGroup::Active : ColorGroup::Inactive, ColorRole::TitleBar);
    }

    void paint(QPainter *painter, const QRectF &repaintArea) override
    {
        if (isGlassApp()) {
            return; // these draw their own buttons and bar, so sidebars run to the top edge
        }
        auto w = window();
        const bool flat = w->isMaximized();
        const QColor bar = barColor();
        const qreal corner = glassPrefs().corner;
        const QRectF top(0, 0, size().width(), TitleHeight);

        painter->save();
        painter->setRenderHint(QPainter::Antialiasing);
        painter->setPen(Qt::NoPen);
        painter->setCompositionMode(QPainter::CompositionMode_Source);
        painter->setBrush(bar);

        if (flat) {
            painter->drawRect(top);
        } else {
            // Rounded at the top, square where the bar meets the window content.
            QPainterPath path;
            path.addRoundedRect(QRectF(0, 0, size().width(), TitleHeight + 2 * corner), corner, corner);
            painter->setClipRect(top);
            painter->drawPath(path);
            painter->setClipping(false);
        }
        painter->setCompositionMode(QPainter::CompositionMode_SourceOver);

        // Title, centred on the window, kept clear of the buttons.
        QFont font(QStringLiteral("Inter Variable"));
        font.setPixelSize(13);
        font.setWeight(QFont::DemiBold);
        painter->setFont(font);
        QColor text = isDark(bar) ? QColor(255, 255, 255) : QColor(0, 0, 0);
        text.setAlphaF(w->isActive() ? 0.86 : 0.42);
        painter->setPen(text);
        const qreal reserved = ButtonLeft + 3 * ButtonSize + 2 * ButtonGap + 12;
        const QRectF titleRect(reserved, 0, size().width() - 2 * reserved, TitleHeight);
        const QString caption = QFontMetricsF(font).elidedText(w->caption(), Qt::ElideRight, titleRect.width());
        painter->drawText(titleRect, Qt::AlignCenter, caption);
        painter->restore();

        for (auto b : m_buttons) {
            if (b) {
                b->paint(painter, repaintArea);
            }
        }
    }

private:
    void refreshButtons()
    {
        for (auto b : m_buttons) {
            if (b) {
                b->update();
            }
        }
    }

    void layout()
    {
        setTitleBar(QRectF(0, 0, size().width(), isGlassApp() ? 0 : TitleHeight));
    }

    void refresh()
    {
        auto w = window();
        const bool flat = w->isMaximized();
        const bool own = isGlassApp();
        setBorders(QMarginsF(0, own ? 0 : TitleHeight, 0, 0));
        for (auto b : m_buttons) {
            if (b) {
                b->setVisible(!own);
            }
        }
        setResizeOnlyBorders(flat ? QMarginsF() : QMarginsF(6, 6, 6, 6));
        setOpaque(false);
        layout();
        if (flat) {
            setBorderRadius(BorderRadius());
            setBorderOutline(BorderOutline());
            setShadow(nullptr);
        } else {
            // The bar draws its own top corners; KWin rounds the bottom of the content.
            const qreal corner = glassPrefs().corner;
            setBorderRadius(own ? BorderRadius(corner) : BorderRadius(0, 0, corner, corner));
            const bool dark = isDark(barColor());
            Q_UNUSED(dark)
            setBorderOutline(BorderOutline()); // no line around windows, as in MacDock; the shadow sets them apart
            static std::shared_ptr<DecorationShadow> activeShadow;
            static std::shared_ptr<DecorationShadow> idleShadow;
            static qreal drawnFor = 0;
            if (drawnFor != corner) {
                drawnFor = corner;
                activeShadow.reset();
                idleShadow.reset();
            }
            auto &shadow = w->isActive() ? activeShadow : idleShadow;
            if (!shadow) {
                shadow = makeShadow(w->isActive(), corner);
            }
            setShadow(shadow);
        }
        update();
    }

    WacosButton *m_buttons[3] = {nullptr, nullptr, nullptr};
};

WacosButton::WacosButton(DecorationButtonType type, WacosDecoration *decoration)
    : DecorationButton(type, decoration, decoration)
    , m_deco(decoration)
{
}

void WacosButton::paint(QPainter *painter, const QRectF &repaintArea)
{
    Q_UNUSED(repaintArea)
    if (!isVisible()) {
        return;
    }
    const QRectF g = geometry();
    const bool active = m_deco->window()->isActive();
    const bool group = m_deco->anyButtonHovered();
    const bool dark = isDark(m_deco->barColor());
    const bool lit = isEnabled() && (active || group);
    int i = 2;
    if (type() == DecorationButtonType::Close) {
        i = 0;
    } else if (type() == DecorationButtonType::Minimize) {
        i = 1;
    }
    static const QColor fills[3] = {QColor(255, 95, 87), QColor(254, 188, 46), QColor(40, 200, 64)};
    static const QColor rims[3] = {QColor(224, 68, 62), QColor(222, 161, 35), QColor(26, 171, 41)};
    static const QColor inks[3] = {QColor(77, 0, 0), QColor(140, 76, 0), QColor(0, 101, 0)};
    QColor fill = lit ? fills[i] : (dark ? QColor(77, 77, 80) : QColor(209, 209, 214));
    QColor rim = lit ? rims[i] : (dark ? QColor(94, 94, 98) : QColor(190, 190, 195));
    if (lit && isPressed()) { // a pressed disc dims to 76 %
        fill = QColor(fill.red() * 76 / 100, fill.green() * 76 / 100, fill.blue() * 76 / 100);
        rim = QColor(rim.red() * 76 / 100, rim.green() * 76 / 100, rim.blue() * 76 / 100);
    }
    painter->save();
    painter->setRenderHint(QPainter::Antialiasing);
    const qreal d = g.width();
    const qreal line = 0.75;
    painter->setPen(Qt::NoPen);
    painter->setBrush(fill);
    painter->drawEllipse(g);
    painter->setPen(QPen(rim, line));
    painter->setBrush(Qt::NoBrush);
    painter->drawEllipse(g.adjusted(line / 2, line / 2, -line / 2, -line / 2));

    // Symbols appear on all three while the pointer is over any of them.
    if (group && lit) {
        QColor ink = inks[i];
        ink.setAlpha(235);
        const QPointF c = g.center();
        if (i == 2) {
            // two triangles split by a diagonal gap; they point inward when the window is zoomed
            const bool inward = m_deco->window()->isMaximized();
            const qreal h = d * 0.23, leg = h * 1.5;
            painter->setPen(Qt::NoPen);
            painter->setBrush(ink);
            for (int side = -1; side <= 1; side += 2) {
                const qreal at = inward ? side * d * 0.04 : side * h;
                const qreal to = inward ? side * leg : -side * leg;
                const QPointF pts[3] = {c + QPointF(at, at), c + QPointF(at + to, at), c + QPointF(at, at + to)};
                painter->drawPolygon(pts, 3);
            }
        } else {
            painter->setPen(QPen(ink, d * (i == 1 ? 0.12 : 0.095), Qt::SolidLine, Qt::RoundCap));
            const qreal a = d * (i == 0 ? 0.2 : 0.29);
            if (i == 1) {
                painter->drawLine(c + QPointF(-a, 0), c + QPointF(a, 0));
            } else {
                painter->drawLine(c + QPointF(-a, -a), c + QPointF(a, a));
                painter->drawLine(c + QPointF(-a, a), c + QPointF(a, -a));
            }
        }
    }
    painter->restore();
}

K_PLUGIN_FACTORY_WITH_JSON(WacosDecorationFactory, "metadata.json", registerPlugin<WacosDecoration>();)

#include "decoration.moc"

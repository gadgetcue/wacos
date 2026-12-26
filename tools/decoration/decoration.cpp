// WacOS window frame.
//
// A native KWin decoration: three round buttons on the left, a centred title, a soft
// shadow, and the same corner radius on all four corners of the window. The QML frame
// it replaces could only round the title bar, because the corner radius of the window
// content is part of the native decoration interface.
#include <KDecoration3/DecoratedWindow>
#include <KDecoration3/Decoration>
#include <KDecoration3/DecorationButton>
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

#include <cmath>
#include <memory>

using namespace KDecoration3;

namespace
{
constexpr qreal TitleHeight = 30;
constexpr qreal Corner = 16;
constexpr qreal ButtonSize = 12;
constexpr qreal ButtonGap = 8;
constexpr qreal ButtonLeft = 12;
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
            prefs.solid = mode == QLatin1String("off") ? 1.0 : mode == QLatin1String("frosted") ? 0.90 : 0.72 + 0.22 * level / 100.0;
        }
    }
    return prefs;
}

// One shadow picture for all windows of a kind (active or not).
std::shared_ptr<DecorationShadow> makeShadow(bool active)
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
        p.drawRoundedRect(QRectF(inset, inset + ShadowOffset, side - 2 * inset, side - 2 * inset), Corner + size - inset, Corner + size - inset);
    }
    // The window covers the middle, so cut it out to keep translucent windows clean.
    p.setCompositionMode(QPainter::CompositionMode_Clear);
    p.setBrush(Qt::black);
    p.drawRoundedRect(QRectF(size, size, side - 2 * size, side - 2 * size), Corner, Corner);
    p.end();

    auto shadow = std::make_shared<DecorationShadow>();
    shadow->setPadding(QMarginsF(size, size, size, size + ShadowOffset));
    shadow->setInnerShadowRect(QRectF(size + 16, size + 16, side - 2 * size - 32, side - 2 * size - 32));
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
        return cls.contains(QLatin1String("org.wacos."), Qt::CaseInsensitive) && !cls.contains(QLatin1String("org.wacos.Settings"), Qt::CaseInsensitive);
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
            path.setFillRule(Qt::WindingFill);
            path.addRoundedRect(top, Corner, Corner);
            path.addRect(QRectF(0, TitleHeight - Corner, size().width(), Corner));
            painter->drawPath(path.simplified());
        }
        painter->setCompositionMode(QPainter::CompositionMode_SourceOver);

        // Title, centred on the window, kept clear of the buttons.
        QFont font(QStringLiteral("Inter"));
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
            setBorderRadius(own ? BorderRadius(Corner) : BorderRadius(0, 0, Corner, Corner));
            const bool dark = isDark(barColor());
            Q_UNUSED(dark)
            setBorderOutline(BorderOutline()); // no line around windows, as in MacDock; the shadow sets them apart
            static std::shared_ptr<DecorationShadow> activeShadow;
            static std::shared_ptr<DecorationShadow> idleShadow;
            auto &shadow = w->isActive() ? activeShadow : idleShadow;
            if (!shadow) {
                shadow = makeShadow(w->isActive());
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
    QColor fill;
    if (!isEnabled() || (!active && !group)) {
        fill = isDark(m_deco->barColor()) ? QColor(255, 255, 255, 56) : QColor(0, 0, 0, 46);
    } else {
        switch (type()) {
        case DecorationButtonType::Close:
            fill = QColor(0xff, 0x5f, 0x57);
            break;
        case DecorationButtonType::Minimize:
            fill = QColor(0xfe, 0xbc, 0x2e);
            break;
        default:
            fill = QColor(0x28, 0xc8, 0x40);
            break;
        }
        if (isPressed()) {
            fill = fill.darker(125);
        }
    }
    painter->save();
    painter->setRenderHint(QPainter::Antialiasing);
    painter->setPen(Qt::NoPen);
    painter->setBrush(fill);
    painter->drawEllipse(g);

    // Signs appear on all three while the pointer is over any of them.
    if (group && isEnabled()) {
        QPen pen(QColor(0, 0, 0, 150), 1.3, Qt::SolidLine, Qt::RoundCap);
        painter->setPen(pen);
        const QPointF c = g.center();
        const qreal r = 2.6;
        switch (type()) {
        case DecorationButtonType::Close:
            painter->drawLine(c + QPointF(-r, -r), c + QPointF(r, r));
            painter->drawLine(c + QPointF(-r, r), c + QPointF(r, -r));
            break;
        case DecorationButtonType::Minimize:
            painter->drawLine(c + QPointF(-r - 0.4, 0), c + QPointF(r + 0.4, 0));
            break;
        default:
            painter->drawLine(c + QPointF(-r - 0.4, 0), c + QPointF(r + 0.4, 0));
            painter->drawLine(c + QPointF(0, -r - 0.4), c + QPointF(0, r + 0.4));
            break;
        }
    }
    painter->restore();
}

K_PLUGIN_FACTORY_WITH_JSON(WacosDecorationFactory, "metadata.json", registerPlugin<WacosDecoration>();)

#include "decoration.moc"

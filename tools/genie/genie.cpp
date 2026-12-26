/*
    WacOS genie effect. See genie.h.

    Built on the structure of KWin's Magic Lamp effect
    SPDX-FileCopyrightText: 2008 Martin Gräßlin <mgraesslin@kde.org>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

#include "genie.h"
#include "effect/effecthandler.h"

#include <KConfigGroup>
#include <QEasingCurve>
#include <QUuid>

#include <algorithm>
#include <cmath>

using namespace std::chrono_literals;

namespace KWin
{

static const double BendEnd = 0.5;     // the side edges have bent into the funnel at this point of the way
static const double SlideStart = 0.15; // the picture starts sliding down into the Dock place here

static QString plainId(QString id)
{
    return id.remove(QLatin1Char('{')).remove(QLatin1Char('}')).toLower();
}

static QRectF parseRect(const QString &text)
{
    const QStringList n = text.split(QLatin1Char(','));
    if (n.size() != 4) {
        return QRectF();
    }
    const QRectF r(n[0].toDouble(), n[1].toDouble(), n[2].toDouble(), n[3].toDouble());
    return r.width() > 0 && r.height() > 0 ? r : QRectF();
}

static double smooth(double x)
{
    x = std::clamp(x, 0.0, 1.0);
    return x * x * (3 - 2 * x);
}

GenieEffect::GenieEffect()
{
    reconfigure(ReconfigureAll);
    connect(effects, &EffectsHandler::windowAdded, this, &GenieEffect::windowAdded);
    connect(effects, &EffectsHandler::windowDeleted, this, [this](EffectWindow *w) {
        m_animations.remove(w);
        m_lastTarget.remove(w);
    });

    const auto windows = effects->stackingOrder();
    for (EffectWindow *window : windows) {
        windowAdded(window);
    }

    setVertexSnappingMode(RenderGeometry::VertexSnappingMode::None);
}

bool GenieEffect::supported()
{
    return OffscreenEffect::supported() && effects->animationsSupported();
}

void GenieEffect::reconfigure(ReconfigureFlags)
{
    effects->config()->reparseConfiguration();
    const KConfigGroup group = effects->config()->group(QStringLiteral("Effect-wacosgenie"));
    m_minimise = animationTime(std::chrono::milliseconds(std::clamp(group.readEntry("Minimise", 380), 0, 2000)));
    m_restore = animationTime(std::chrono::milliseconds(std::clamp(group.readEntry("Restore", 330), 0, 2000)));

    m_targets.clear();
    m_next = QRectF();
    // Read as one text: a list entry would be split at its commas.
    const QStringList entries = group.readEntry("Targets", QString()).split(QLatin1Char(';'), Qt::SkipEmptyParts);
    for (const QString &entry : entries) {
        const int eq = entry.indexOf(QLatin1Char('='));
        if (eq < 1) {
            continue;
        }
        const QString key = entry.left(eq).trimmed();
        const QRectF rect = parseRect(entry.mid(eq + 1));
        if (!rect.isValid()) {
            continue;
        }
        if (key == QLatin1String("next")) {
            m_next = rect;
        } else {
            m_targets.insert(plainId(key), rect);
        }
    }
}

// Where a window goes: its own Dock place when it has one, else the place a new minimised window gets, else the
// place a panel published for it, else the middle of the screen's bottom edge.
QRectF GenieEffect::targetFor(EffectWindow *w) const
{
    const auto own = m_targets.constFind(plainId(w->internalId().toString()));
    if (own != m_targets.constEnd()) {
        return *own;
    }
    if (w->isMinimized() && m_next.isValid()) {
        return m_next;
    }
    const auto last = m_lastTarget.constFind(w);
    if (last != m_lastTarget.constEnd()) {
        return *last;
    }
    if (m_next.isValid()) {
        return m_next;
    }
    const QRectF published = w->iconGeometry();
    if (published.isValid()) {
        return published;
    }
    const QRectF screen = effects->clientArea(ScreenArea, w);
    return QRectF(screen.center().x() - 24, screen.bottom() - 56, 48, 48);
}

void GenieEffect::prePaintScreen(ScreenPrePaintData &data)
{
    // The windows are drawn out of their own place, so the whole screen has to be repainted.
    data.mask |= PAINT_SCREEN_WITH_TRANSFORMED_WINDOWS;
    effects->prePaintScreen(data);
}

void GenieEffect::prePaintWindow(RenderView *view, EffectWindow *w, WindowPrePaintData &data)
{
    auto it = m_animations.find(w);
    if (it != m_animations.end()) {
        (*it).timeLine.advance(view);
        data.setTransformed();
    }
    effects->prePaintWindow(view, w, data);
}

void GenieEffect::apply(EffectWindow *w, int mask, WindowPaintData &data, WindowQuadList &quads)
{
    const auto it = m_animations.constFind(w);
    if (it == m_animations.constEnd()) {
        return;
    }
    const double p = std::clamp((*it).timeLine.value(), 0.0, 1.0); // 0 = in place, 1 = inside the Dock
    const QRectF rest = w->frameGeometry();
    const QRectF icon = (*it).target;
    if (rest.height() < 1 || rest.width() < 1) {
        return;
    }

    const double bend = smooth(p / BendEnd);
    double slide = std::clamp((p - SlideStart) / (1 - SlideStart), 0.0, 1.0);
    slide *= slide; // accelerating, like something being pulled in
    const double mouth = icon.bottom();
    const double shift = slide * std::max(0.0, mouth - rest.top());
    // What has passed the Dock place is gone; a window that reaches below it is shown whole at first.
    const double end = mouth + std::max(0.0, rest.bottom() - mouth) * (1 - slide);
    const double funnel = std::max(40.0, icon.top() - rest.top());

    quads = quads.makeGrid(24);
    for (WindowQuad &quad : quads) {
        for (int i = 0; i < 4; ++i) {
            const double fx = quad[i].x() / rest.width();
            const double y = std::min(rest.top() + quad[i].y() + shift, end);
            const double along = std::clamp((y - rest.top()) / funnel, 0.0, 1.0);
            const double curve = (1 - std::cos(M_PI * along)) / 2 * bend;
            const double l = rest.left() + (icon.left() - rest.left()) * curve;
            const double r = rest.right() + (icon.right() - rest.right()) * curve;
            quad[i].setX(l + fx * (r - l) - rest.left());
            quad[i].setY(y - rest.top());
        }
    }
}

void GenieEffect::postPaintScreen()
{
    auto it = m_animations.begin();
    while (it != m_animations.end()) {
        if ((*it).timeLine.done()) {
            unredirect(it.key());
            it = m_animations.erase(it);
        } else {
            ++it;
        }
    }

    effects->addRepaintFull();
    effects->postPaintScreen();
}

void GenieEffect::windowAdded(EffectWindow *w)
{
    connect(w, &EffectWindow::minimizedChanged, this, [this, w]() {
        start(w, w->isMinimized());
    });
}

void GenieEffect::start(EffectWindow *w, bool minimising)
{
    if (effects->activeFullScreenEffect()) {
        return;
    }
    const std::chrono::milliseconds duration = minimising ? m_minimise : m_restore;
    if (duration <= 0ms) {
        return; // animations are off: the window just goes
    }

    GenieAnimation &animation = m_animations[w];
    if (animation.timeLine.running()) {
        // Turned round half way: carry on from where the picture is, to the same Dock place.
        animation.timeLine.toggleDirection();
    } else {
        animation.target = targetFor(w);
        m_lastTarget[w] = animation.target;
        animation.visibleRef = EffectWindowVisibleRef(w, EffectWindow::PAINT_DISABLED_BY_MINIMIZE);
        animation.timeLine.setDirection(minimising ? TimeLine::Forward : TimeLine::Backward);
        animation.timeLine.setDuration(duration);
        // The shape has its own pull; time itself runs evenly.
        animation.timeLine.setEasingCurve(QEasingCurve::Linear);
    }

    redirect(w);
    effects->addRepaintFull();
}

bool GenieEffect::isActive() const
{
    return !m_animations.isEmpty();
}

} // namespace

#include "moc_genie.cpp"

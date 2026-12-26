/*
    WacOS genie effect.

    Built on the structure of KWin's Magic Lamp effect
    SPDX-FileCopyrightText: 2008 Martin Gräßlin <mgraesslin@kde.org>

    SPDX-License-Identifier: GPL-2.0-or-later

    A minimised window is pulled into its own place in the Dock, and comes back out of the same place. The shape is
    two overlapping motions: the window's side edges bend into a funnel that ends at the Dock place, and the picture
    slides down between them. The width of a row depends only on where it is on the screen, so the picture narrows as
    it travels.

    The desktop shell says where the Dock places are, in kwinrc:
        [Effect-wacosgenie]
        Targets=<window id>=x,y,w,h;...;next=x,y,w,h     ("next" is where a newly minimised window will sit)
        Minimise=380   Restore=330                        (milliseconds, before the system's animation speed)
*/
#pragma once

#include "effect/effectwindow.h"
#include "effect/offscreeneffect.h"
#include "effect/timeline.h"

#include <QHash>
#include <QRectF>

namespace KWin
{

struct GenieAnimation
{
    EffectWindowVisibleRef visibleRef;
    TimeLine timeLine;
    QRectF target;
};

class GenieEffect : public OffscreenEffect
{
    Q_OBJECT

public:
    GenieEffect();

    void reconfigure(ReconfigureFlags) override;
    void prePaintScreen(ScreenPrePaintData &data) override;
    void prePaintWindow(RenderView *view, EffectWindow *w, WindowPrePaintData &data) override;
    void postPaintScreen() override;
    bool isActive() const override;

    int requestedEffectChainPosition() const override
    {
        return 50;
    }

    static bool supported();

protected:
    void apply(EffectWindow *window, int mask, WindowPaintData &data, WindowQuadList &quads) override;

private:
    void windowAdded(EffectWindow *w);
    void start(EffectWindow *w, bool minimising);
    QRectF targetFor(EffectWindow *w) const;

    std::chrono::milliseconds m_minimise;
    std::chrono::milliseconds m_restore;
    QHash<EffectWindow *, GenieAnimation> m_animations;
    QHash<EffectWindow *, QRectF> m_lastTarget; // where a window went, so that it comes back out of the same place
    QHash<QString, QRectF> m_targets;
    QRectF m_next;
};

} // namespace

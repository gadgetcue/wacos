import QtQuick
import ".."
import "../lib/Widgets.js" as W

// The sky behind the weather widget, by the conditions and the time of day, as in MacDock.
Rectangle {
	id: fill
	readonly property var now: WidgetData.weather ? WidgetData.weather.current : null
	readonly property var daily: WidgetData.weather ? WidgetData.weather.daily : null
	// sunrise, sunset and the current time are all the place's own clock, so they compare directly
	function near(list) { if (!list || !now || !now.time) return false; for (let i = 0; i < Math.min(2, list.length); i++) if (Math.abs(new Date(now.time) - new Date(list[i])) < 40 * 60000) return true; return false }
	readonly property var colors: W.skyColors(now ? now.weather_code : 0, now ? now.is_day !== 0 : true, !!daily && (near(daily.sunrise) || near(daily.sunset)))
	visible: !!now
	gradient: Gradient {
		GradientStop { position: 0; color: fill.colors[0] }
		GradientStop { position: 1; color: fill.colors[1] }
	}
}

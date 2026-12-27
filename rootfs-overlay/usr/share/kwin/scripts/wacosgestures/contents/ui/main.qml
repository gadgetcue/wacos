import QtQuick
import org.kde.kwin

// Mac trackpad gestures. The compositor only notices them; what each one does, and whether it is switched
// on, is decided by the desktop shell (`wacos-shellctl gesture <name>`), reached through its shortcut entry.
Item {
	id: root
	DBusCall { id: call_mission; service: "org.kde.kglobalaccel"; path: "/component/org_wacos_gesture_mission_desktop"; dbusInterface: "org.kde.kglobalaccel.Component"; method: "invokeShortcut"; arguments: ["_launch"] }
	DBusCall { id: call_expose; service: "org.kde.kglobalaccel"; path: "/component/org_wacos_gesture_expose_desktop"; dbusInterface: "org.kde.kglobalaccel.Component"; method: "invokeShortcut"; arguments: ["_launch"] }
	DBusCall { id: call_launchpad; service: "org.kde.kglobalaccel"; path: "/component/org_wacos_gesture_launchpad_desktop"; dbusInterface: "org.kde.kglobalaccel.Component"; method: "invokeShortcut"; arguments: ["_launch"] }
	DBusCall { id: call_desktop; service: "org.kde.kglobalaccel"; path: "/component/org_wacos_gesture_desktop_desktop"; dbusInterface: "org.kde.kglobalaccel.Component"; method: "invokeShortcut"; arguments: ["_launch"] }
	DBusCall { id: call_stage; service: "org.kde.kglobalaccel"; path: "/component/org_wacos_gesture_stage_desktop"; dbusInterface: "org.kde.kglobalaccel.Component"; method: "invokeShortcut"; arguments: ["_launch"] }
	DBusCall { id: call_next_app; service: "org.kde.kglobalaccel"; path: "/component/org_wacos_gesture_next_app_desktop"; dbusInterface: "org.kde.kglobalaccel.Component"; method: "invokeShortcut"; arguments: ["_launch"] }
	DBusCall { id: call_previous_app; service: "org.kde.kglobalaccel"; path: "/component/org_wacos_gesture_previous_app_desktop"; dbusInterface: "org.kde.kglobalaccel.Component"; method: "invokeShortcut"; arguments: ["_launch"] }

	SwipeGestureHandler { deviceType: SwipeGestureHandler.Device.Touchpad; direction: SwipeGestureHandler.Direction.Up; fingerCount: 3; onActivated: call_mission.call() }
	SwipeGestureHandler { deviceType: SwipeGestureHandler.Device.Touchpad; direction: SwipeGestureHandler.Direction.Down; fingerCount: 3; onActivated: call_expose.call() }
	SwipeGestureHandler { deviceType: SwipeGestureHandler.Device.Touchpad; direction: SwipeGestureHandler.Direction.Up; fingerCount: 5; onActivated: call_stage.call() }
	SwipeGestureHandler { deviceType: SwipeGestureHandler.Device.Touchpad; direction: SwipeGestureHandler.Direction.Left; fingerCount: 3; onActivated: call_next_app.call() }
	SwipeGestureHandler { deviceType: SwipeGestureHandler.Device.Touchpad; direction: SwipeGestureHandler.Direction.Right; fingerCount: 3; onActivated: call_previous_app.call() }
	PinchGestureHandler { direction: PinchGestureHandler.Direction.Contracting; fingerCount: 4; onActivated: call_launchpad.call() }
	PinchGestureHandler { direction: PinchGestureHandler.Direction.Expanding; fingerCount: 4; onActivated: call_desktop.call() }
}

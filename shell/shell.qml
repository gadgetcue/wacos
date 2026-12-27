//@ pragma UseQApplication
//@ pragma AppId org.wacos.Settings
import Quickshell
import QtQuick

// WacOS desktop shell.
ShellRoot {
	Wallpaper {}
	MenuBar {}
	Dock {}
	StageStrip {}
	Widgets {}
	Island {}
	Notifications {}
	Overlay {}
	Lock {}
	HotCorners {}
	Screensaver {}
	SettingsAgent {}
	Settings {}
	MacInstall {}
}

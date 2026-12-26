//@ pragma UseQApplication
//@ pragma AppId org.wacos.Settings
import Quickshell
import QtQuick

// WacOS desktop shell.
ShellRoot {
	Wallpaper {}
	MenuBar {}
	Dock {}
	Widgets {}
	Island {}
	Notifications {}
	Overlay {}
	Lock {}
	HotCorners {}
	SettingsAgent {}
	Settings {}
	MacInstall {}
}

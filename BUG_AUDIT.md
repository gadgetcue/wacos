# Bug audit

Every source file and function, checked one by one. `tools/audit/inventory.py` lists them and keeps the marks;
`tools/audit/mark.py` records a file as read. Marks: unchecked, ok, fixed (a bug, now fixed), bug (confirmed,
not fixed), unsure (suspected, not confirmed, left alone). Skipped: generated files (Icons.js, WorldMap.js,
Emoji.js), docs/design/mockups (frozen copies of web/), artwork and config files without code.

## Before any change (base: the 0.7 release source)

- web/test/t2.py: 54 of 54 pass. web/test/t3.py: passes, no page errors. No other tests exist.
- qmllint: 6100 warnings, nearly all "unqualified" and "missing-property", which it cannot resolve for this
  project's singletons. One error: a reused id in shell/app-files.qml (two separate delegates).
- pyflakes: 4 unused imports. shellcheck (warning level): 8 style warnings. node --check: every .js parses.
- The apps load headlessly; Notes needs its built helper (build/notesdoc.sh).

## Functions

### build/bootstrap.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### build/build.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### build/configure.sh (2)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| rename_app | 46 | ok |  |

### build/darling-build.sh (2)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| run | 16 | unchecked |  |

### build/darling.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### build/decoration.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### build/genie.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### build/glass.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### build/lib.sh (4)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| mount_chroot | 7 | unchecked |  |
| umount_chroot | 19 | unchecked |  |
| in_chroot | 25 | unchecked |  |

### build/mkimage.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### build/mkiso.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### build/notesdoc.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### build/nvidia.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### build/web.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### build/wine.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### greeter/shell.qml (9)

| function | line | mark | note |
|---|---|---|---|
| onStreamFinished | 21 | ok |  |
| onAuthMessage | 33 | ok |  |
| onAuthFailure | 36 | ok |  |
| onError | 37 | ok |  |
| onReadyToLaunch | 38 | ok |  |
| submit | 43 | ok |  |
| onClicked | 89 | ok |  |
| onClicked | 91 | ok |  |
| onAccepted | 106 | ok |  |

### rootfs-overlay/etc/calamares/branding/wacos/show.qml (2)

| function | line | mark | note |
|---|---|---|---|
| onActivate | 5 | ok |  |
| onLeave | 6 | ok |  |

### rootfs-overlay/usr/bin/prime-run (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/bin/wacos-android (4)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| say | 6 | ok |  |
| ready | 8 | ok |  |
| start | 9 | ok |  |

### rootfs-overlay/usr/bin/wacos-app (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/bin/wacos-appearance (8)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| rgb | 19 | ok |  |
| scheme | 24 | ok |  |
| colours | 32 | ok |  |
| read | 58 | ok |  |
| write | 74 | ok |  |
| quiet | 82 | ok |  |
| main | 89 | ok |  |

### rootfs-overlay/usr/bin/wacos-capture (33)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| opts | 36 | ok |  |
| notify | 43 | ok |  |
| fail | 48 | ok |  |
| ui | 54 | ok |  |
| kwin | 63 | ok |  |
| read | 72 | ok |  |
| screen | 91 | ok |  |
| grab | 108 | ok |  |
| thumbs | 117 | ok |  |
| shot_folder | 133 | ok |  |
| unused | 139 | ok |  |
| clipboard | 147 | ok |  |
| old_to_trash | 153 | ok |  |
| save | 165 | ok |  |
| finish | 183 | ok |  |
| open_ui | 193 | ok |  |
| window | 202 | ok |  |
| running | 216 | ok |  |
| stop | 227 | ok |  |
| rec_folder | 233 | ok |  |
| even | 239 | ok |  |
| audio_sources | 243 | ok |  |
| pipeline | 255 | ok |  |
| portal | 282 | ok |  |
| ask | 296 | ok |  |
| heard | 301 | ok |  |
| start | 334 | ok |  |
| halt | 360 | ok |  |
| trim | 387 | ok |  |
| frame | 412 | ok |  |
| trash | 419 | ok |  |
| main | 428 | ok |  |

### rootfs-overlay/usr/bin/wacos-clockd (12)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| sound_file | 34 | ok |  |
| player | 58 | ok |  |
| read | 65 | ok |  |
| ring | 73 | ok |  |
| ring_later | 100 | ok |  |
| turn | 102 | ok |  |
| falls_on | 112 | fixed | a deleted first occurrence still alerted |
| due_now | 127 | ok |  |
| announce | 153 | ok |  |
| loop | 162 | fixed | alarms and reminders due while something rang were missed |
| main | 200 | ok |  |

### rootfs-overlay/usr/bin/wacos-fileop (12)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| free | 32 | ok |  |
| copy | 44 | ok |  |
| real | 55 | ok |  |
| walk | 62 | ok |  |
| setting | 75 | ok |  |
| view | 84 | ok |  |
| journal | 119 | ok |  |
| to_trash | 133 | ok |  |
| from_trash | 137 | unsure | items trashed from other drives are not found |
| undo | 161 | unsure | a step that fails is still dropped from the list |
| main | 186 | fixed | deleting from the Trash left its record behind |

### rootfs-overlay/usr/bin/wacos-forcequit (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/bin/wacos-genie (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/bin/wacos-glass (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/bin/wacos-greeter (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/bin/wacos-image (4)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| free | 10 | ok |  |
| one | 18 | ok |  |
| main | 32 | ok |  |

### rootfs-overlay/usr/bin/wacos-key (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/bin/wacos-keyring (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/bin/wacos-localsend (24)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| say | 44 | ok |  |
| downloads | 49 | ok |  |
| certificate | 59 | ok |  |
| add_peer | 71 | ok |  |
| safe_name | 85 | ok |  |
| free_path | 92 | ok |  |
| log_message | 106 | ok |  |
| reply | 109 | ok |  |
| chunks | 121 | ok |  |
| body | 151 | ok |  |
| do_GET | 154 | ok |  |
| do_POST | 159 | ok |  |
| prepare | 181 | ok |  |
| upload | 210 | ok |  |
| cancel | 260 | ok |  |
| connect | 271 | ok |  |
| post | 289 | ok |  |
| send | 300 | ok |  |
| multicast_send | 362 | ok |  |
| listen | 372 | ok |  |
| register | 400 | ok |  |
| add_by_address | 410 | ok |  |
| main | 423 | ok |  |

### rootfs-overlay/usr/bin/wacos-mac (27)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| architectures | 43 | ok |  |
| read_app | 68 | fixed | a name with a line break could rewrite the launcher |
| safe | 99 | ok |  |
| make_icon | 103 | ok |  |
| write_launcher | 131 | ok |  |
| refresh_launchers | 163 | ok |  |
| installed | 169 | ok |  |
| sync | 184 | ok |  |
| unpack | 200 | fixed | could change permissions of a file outside the app through a link |
| install | 234 | fixed | a failed reinstall lost the old app |
| darling_env | 263 | ok |  |
| mach_o | 305 | ok |  |
| in_layer | 347 | ok |  |
| offers | 363 | ok |  |
| missing_parts | 378 | ok |  |
| keep_ready | 408 | ok |  |
| lower_priority | 417 | ok |  |
| warm | 426 | ok |  |
| mac_layer_memory | 454 | ok |  |
| timing | 485 | ok |  |
| shell_seconds | 491 | ok |  |
| app_seconds | 496 | ok |  |
| notify | 535 | ok |  |
| run | 539 | ok |  |
| remove | 581 | fixed | erased the app for good when the Trash failed |
| main | 590 | ok |  |

### rootfs-overlay/usr/bin/wacos-memo (11)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| source | 17 | ok |  |
| header | 29 | ok |  |
| load | 34 | fixed | an unreadable recording was emptied by trim |
| store | 44 | ok |  |
| record | 53 | ok |  |
| peaks | 96 | ok |  |
| trim | 121 | ok |  |
| enhance | 127 | ok |  |
| transcribe | 135 | ok |  |
| main | 145 | ok |  |

### rootfs-overlay/usr/bin/wacos-nightlight (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/bin/wacos-note (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/bin/wacos-ocr (3)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| note | 9 | ok |  |
| main | 13 | ok |  |

### rootfs-overlay/usr/bin/wacos-open (2)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| say | 4 | ok |  |

### rootfs-overlay/usr/bin/wacos-origin (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/bin/wacos-pcm (21)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| run | 22 | ok |  |
| size_of | 30 | ok |  |
| browser_caches | 49 | ok |  |
| old_files | 58 | ok |  |
| groups | 70 | unsure | temporary files may include sockets of running programs |
| junk | 92 | ok |  |
| empty | 101 | ok |  |
| clean | 120 | ok |  |
| meminfo | 134 | ok |  |
| disks | 145 | ok |  |
| battery | 164 | ok |  |
| status | 185 | ok |  |
| large | 207 | ok |  |
| folder_map | 225 | ok |  |
| apps | 241 | ok |  |
| security | 271 | ok |  |
| row | 274 | ok |  |
| boost | 295 | ok |  |
| game | 303 | fixed | turning game mode on twice lost the mode to go back to |
| main | 319 | ok |  |

### rootfs-overlay/usr/bin/wacos-pdf (8)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| flat | 14 | ok |  |
| frames | 25 | ok |  |
| join | 34 | ok |  |
| reduce | 39 | ok |  |
| reducepdf | 58 | ok |  |
| convert | 76 | fixed | transparency lost when converting to WebP |
| main | 88 | ok |  |

### rootfs-overlay/usr/bin/wacos-phone (6)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| out | 14 | ok |  |
| battery | 21 | ok |  |
| parse | 27 | ok |  |
| status | 39 | ok |  |
| switch | 50 | ok |  |

### rootfs-overlay/usr/bin/wacos-photos (13)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| kind_of | 17 | ok |  |
| taken | 33 | ok |  |
| video_thumb | 46 | ok |  |
| video_info | 59 | ok |  |
| index | 69 | unsure | HEIC pictures are left out: no decoder is installed |
| curve | 126 | ok |  |
| apply | 130 | ok |  |
| tone | 157 | ok |  |
| render | 214 | unsure | an exported edit does not keep the photo date (EXIF) |
| auto | 233 | ok |  |
| bring | 252 | ok |  |
| main | 268 | ok |  |

### rootfs-overlay/usr/bin/wacos-procs (9)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| text | 14 | ok |  |
| user | 22 | ok |  |
| processes | 31 | ok |  |
| cpu | 64 | ok |  |
| disks | 69 | ok |  |
| network | 79 | ok |  |
| memory | 93 | ok |  |
| main | 103 | ok |  |

### rootfs-overlay/usr/bin/wacos-pty (2)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| main | 12 | ok |  |

### rootfs-overlay/usr/bin/wacos-resolve-install (5)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| say | 14 | ok |  |
| check | 16 | ok |  |
| convert | 42 | ok |  |
| install | 53 | ok |  |

### rootfs-overlay/usr/bin/wacos-screenshot (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/bin/wacos-session (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/bin/wacos-setting (50)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| run | 27 | ok |  |
| have | 34 | ok |  |
| truth | 38 | ok |  |
| kread | 44 | ok |  |
| kwrite | 55 | ok |  |
| kwin | 74 | ok |  |
| reconfigure | 78 | ok |  |
| effect | 82 | ok |  |
| effect_on | 87 | ok |  |
| shortcut | 91 | ok |  |
| devices | 97 | ok |  |
| dev_get | 110 | ok |  |
| dev_set | 116 | ok |  |
| outputs | 126 | ok |  |
| main_output | 135 | ok |  |
| mode_of | 140 | ok |  |
| set_min_effect | 157 | ok |  |
| set_open_effect | 163 | ok |  |
| set_filter | 169 | ok |  |
| set_night | 181 | ok |  |
| browsers | 191 | ok |  |
| res_options | 205 | ok |  |
| rate_options | 218 | ok |  |
| set_mode | 227 | ok |  |
| zones | 240 | ok |  |
| autostart_dir | 244 | ok |  |
| gset | 250 | ok |  |
| admin | 257 | ok |  |
| proxy | 261 | fixed | a proxy typed as http://name:port was mangled |
| airplane | 292 | ok |  |
| logind | 299 | ok |  |
| locale_of | 308 | ok |  |
| iso | 321 | ok |  |
| locales | 335 | ok |  |
| handlers | 365 | ok |  |
| set_handler | 380 | ok |  |
| text_size | 384 | ok |  |
| screen_reader | 392 | ok |  |
| contrast | 401 | ok |  |
| accel | 426 | ok |  |
| shortcut_get | 430 | ok |  |
| shortcut_set | 439 | ok |  |
| set_layouts | 514 | ok |  |
| set_desktops | 521 | ok |  |
| set_pointer_size | 532 | ok |  |
| fonts | 623 | ok |  |
| microphones | 629 | ok |  |
| saved | 657 | ok |  |
| main | 664 | ok |  |

### rootfs-overlay/usr/bin/wacos-settings (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/bin/wacos-share (11)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| say | 21 | ok |  |
| size_text | 44 | ok |  |
| log_message | 55 | ok |  |
| reply | 58 | ok |  |
| path_parts | 68 | ok |  |
| do_GET | 75 | unsure | a download the phone breaks off reports no end |
| do_POST | 109 | ok |  |
| address | 149 | ok |  |
| qr | 161 | ok |  |
| main | 172 | ok |  |

### rootfs-overlay/usr/bin/wacos-sheet (17)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| col_index | 20 | ok |  |
| col_name | 29 | ok |  |
| delimiter | 38 | ok |  |
| read_csv | 45 | ok |  |
| text_of | 69 | ok |  |
| sheet_parts | 73 | ok |  |
| shifted | 93 | ok |  |
| move | 95 | ok |  |
| shared_formulas | 104 | ok |  |
| give_own_formulas | 125 | ok |  |
| read_xlsx | 141 | fixed | cells sharing a formula had none of their own |
| apply_cell | 189 | ok |  |
| save_xlsx | 240 | fixed | changing the first cell of a shared formula broke the others |
| save_csv | 276 | fixed | .tsv saved as .csv kept tabs |
| save | 305 | fixed | Save As over an existing xlsx merged into it |
| main | 329 | ok |  |

### rootfs-overlay/usr/bin/wacos-shellctl (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/bin/wacos-siri (22)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| emit | 61 | ok |  |
| keys | 66 | ok |  |
| set_key | 73 | ok |  |
| __init__ | 87 | ok |  |
| headers | 92 | ok |  |
| request | 104 | ok |  |
| list_models | 134 | ok |  |
| choose_model | 143 | ok |  |
| sse | 159 | ok |  |
| answer | 173 | ok |  |
| model_dir | 240 | ok |  |
| model_file | 249 | ok |  |
| server_binary | 253 | ok |  |
| device_status | 257 | ok |  |
| fetch | 262 | fixed | a download cut short was kept as a whole model |
| get_device | 279 | ok |  |
| server_up | 290 | ok |  |
| stop_device | 298 | ok |  |
| ensure_device | 305 | ok |  |
| cloud_voice | 334 | ok |  |
| main | 370 | ok |  |

### rootfs-overlay/usr/bin/wacos-store (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/bin/wacos-sysinfo (46)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| run | 40 | ok |  |
| admin | 53 | ok |  |
| read | 62 | ok |  |
| terse | 69 | ok |  |
| nm_fields | 74 | ok |  |
| counters | 81 | ok |  |
| network | 90 | ok |  |
| connections | 118 | ok |  |
| vpn | 127 | ok |  |
| battery | 134 | ok |  |
| machine | 159 | ok |  |
| desktop_file | 172 | ok |  |
| login | 182 | ok |  |
| size | 191 | ok |  |
| storage | 200 | ok |  |
| backups | 219 | ok |  |
| layouts | 223 | ok |  |
| controllers | 235 | ok |  |
| sun | 244 | ok |  |
| drives | 270 | ok |  |
| uuid | 287 | ok |  |
| nm_apply | 293 | ok |  |
| ip_manual | 297 | ok |  |
| ip_auto | 308 | ok |  |
| dns | 313 | ok |  |
| metered | 325 | ok |  |
| hotspot | 329 | ok |  |
| hotspot_state | 338 | ok |  |
| vpn_import | 345 | ok |  |
| login_set | 353 | ok |  |
| app_file | 363 | ok |  |
| login_add | 371 | ok |  |
| login_remove | 376 | ok |  |
| uninstall | 380 | ok |  |
| backup | 409 | ok |  |
| restore | 418 | ok |  |
| eject | 429 | ok |  |
| password | 438 | ok |  |
| face | 442 | ok |  |
| screens_raw | 457 | ok |  |
| screens | 466 | ok |  |
| logical_size | 495 | ok |  |
| screen | 504 | ok |  |
| firmware | 563 | ok |  |
| main | 587 | ok |  |

### rootfs-overlay/usr/bin/wacos-type (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/bin/wacos-wallpaper (18)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| allowed | 47 | ok |  |
| redirect_request | 55 | ok |  |
| open_url | 63 | ok |  |
| say | 82 | ok |  |
| first_frame | 86 | ok |  |
| finish_picture | 95 | ok |  |
| get | 120 | ok |  |
| previews | 199 | ok |  |
| used | 224 | ok |  |
| names | 235 | ok |  |
| scan | 242 | ok |  |
| api | 265 | ok |  |
| plain | 270 | ok |  |
| commons | 274 | ok |  |
| commons_name | 308 | ok |  |
| commons_get | 313 | ok |  |
| main | 346 | ok |  |

### rootfs-overlay/usr/bin/wacos-webext (6)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| fail | 13 | ok |  |
| fetch | 17 | ok |  |
| zip_part | 22 | ok |  |
| unpack | 34 | ok |  |
| main | 49 | fixed | an address ending in .. would have cleared the folder above |

### rootfs-overlay/usr/bin/wacos-websync (2)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| auth | 11 | ok |  |

### rootfs-overlay/usr/bin/wacos-windows (2)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| say | 7 | ok |  |

### rootfs-overlay/usr/libexec/wacos-admin (12)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| fail | 27 | ok |  |
| run | 32 | ok |  |
| logind | 39 | ok |  |
| locale | 56 | ok |  |
| person | 69 | ok |  |
| secret | 80 | ok |  |
| caller | 87 | ok |  |
| add_user | 91 | ok |  |
| remove_package | 103 | ok |  |
| firmware | 112 | ok |  |
| main | 120 | ok |  |

### rootfs-overlay/usr/libexec/wacos-btagent (12)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| emit | 21 | ok |  |
| name_of | 25 | ok |  |
| ask | 34 | ok |  |
| RequestConfirmation | 40 | ok |  |
| RequestAuthorization | 44 | ok |  |
| AuthorizeService | 48 | ok |  |
| DisplayPasskey | 52 | ok |  |
| DisplayPinCode | 56 | ok |  |
| Cancel | 60 | ok |  |
| Release | 66 | ok |  |
| answer | 70 | ok |  |

### rootfs-overlay/usr/libexec/wacos-drivewatch (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/libexec/wacos-islandd (22)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| emit | 23 | ok |  |
| run | 29 | ok |  |
| recording | 36 | ok |  |
| read | 43 | ok |  |
| lines_of | 51 | ok |  |
| thread | 61 | ok |  |
| guarded | 62 | ok |  |
| led | 72 | ok |  |
| airplane | 78 | ok |  |
| cpu_times | 83 | ok |  |
| fast | 89 | ok |  |
| net_state | 141 | ok |  |
| network | 152 | ok |  |
| devices | 171 | ok |  |
| bluetooth | 195 | ok |  |
| clipboard | 225 | ok |  |
| layout | 244 | ok |  |
| folders | 261 | ok |  |
| privacy | 309 | ok |  |
| copy_job | 350 | ok |  |
| copies | 374 | ok |  |

### rootfs-overlay/usr/libexec/wacos-nvidia-setup (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/libexec/wacos-session-startup (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/libexec/wacos-sleepwatch (4)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| hold | 18 | ok |  |
| release | 22 | ok |  |
| changed | 29 | ok |  |

### rootfs-overlay/usr/libexec/wacos-speechd (29)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| emit | 67 | ok |  |
| place | 73 | ok |  |
| have | 78 | ok |  |
| status | 82 | ok |  |
| fetch | 89 | fixed | a download cut short could be kept as installed |
| wheel_for | 107 | ok |  |
| download | 125 | ok |  |
| friendly | 165 | ok |  |
| sherpa | 176 | ok |  |
| pick | 183 | ok |  |
| streaming | 194 | ok |  |
| own_model | 206 | ok |  |
| whisper_part | 216 | ok |  |
| whisper | 222 | ok |  |
| vad | 233 | ok |  |
| tidy | 250 | ok |  |
| __init__ | 271 | ok |  |
| read | 282 | ok |  |
| close | 293 | ok |  |
| __init__ | 301 | ok |  |
| final | 311 | ok |  |
| run | 317 | ok |  |
| offline | 400 | ok |  |
| shutup | 412 | ok |  |
| speak | 419 | ok |  |
| __init__ | 462 | ok |  |
| run | 468 | ok |  |
| main | 508 | ok |  |

### rootfs-overlay/usr/share/kwin-wayland/effects/wacoszoom/contents/code/main.js (2)

| function | line | mark | note |
|---|---|---|---|
| readOrigin | 11 | ok |  |
| run | 22 | ok |  |

### rootfs-overlay/usr/share/kwin/scripts/wacosgestures/contents/ui/main.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### rootfs-overlay/usr/share/kwin/scripts/wacosrules/contents/code/main.js (2)

| function | line | mark | note |
|---|---|---|---|
| settle | 7 | ok |  |
| watch | 24 | ok |  |

### shell/AppIcon.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/AppStore.qml (1)

| function | line | mark | note |
|---|---|---|---|
| save | 13 | ok |  |

### shell/AppWindow.qml (2)

| function | line | mark | note |
|---|---|---|---|
| closeNow | 31 | ok |  |
| reopen | 34 | ok |  |

### shell/Avatar.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/Battery.qml (6)

| function | line | mark | note |
|---|---|---|---|
| refresh | 23 | ok |  |
| setMode | 24 | ok |  |
| onStreamFinished | 36 | ok |  |
| setExtreme | 58 | ok |  |
| refreshPhones | 81 | ok |  |
| onStreamFinished | 86 | ok |  |

### shell/BatteryGlyph.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/CaptureGlyph.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/CapturePicker.qml (20)

| function | line | mark | note |
|---|---|---|---|
| fit | 41 | ok |  |
| centred | 45 | ok |  |
| size | 49 | ok |  |
| shape | 50 | ok |  |
| last | 56 | ok |  |
| cancel | 63 | ok |  |
| pixels | 64 | ok |  |
| go | 65 | fixed | the toolbar's timer was skipped for a window screenshot |
| finish | 72 | ok |  |
| Keys.onPressed | 101 | ok |  |
| at | 129 | ok |  |
| onPressed | 141 | ok |  |
| onPositionChanged | 148 | ok |  |
| onReleased | 164 | ok |  |
| onDoubleClicked | 168 | ok |  |
| implicit | 210 | ok |  |
| onPicked | 214 | ok |  |
| onPicked | 215 | ok |  |
| onPicked | 234 | ok |  |
| choose | 252 | ok |  |

### shell/CaptureStop.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onTriggered | 18 | ok |  |

### shell/CaptureThumb.qml (6)

| function | line | mark | note |
|---|---|---|---|
| leave | 28 | ok |  |
| open | 29 | ok |  |
| Component.onCompleted | 37 | ok |  |
| onPressed | 78 | ok |  |
| onPositionChanged | 79 | ok |  |
| onReleased | 85 | ok |  |

### shell/CaptureTrim.qml (9)

| function | line | mark | note |
|---|---|---|---|
| peek | 35 | ok |  |
| next | 36 | ok |  |
| onExited | 43 | ok |  |
| onStreamFinished | 49 | ok |  |
| time | 55 | ok |  |
| store | 60 | ok |  |
| onPositionChanged | 131 | ok |  |
| onPicked | 148 | ok |  |
| onPicked | 150 | ok |  |

### shell/ControlCentre.qml (15)

| function | line | mark | note |
|---|---|---|---|
| layout | 50 | ok |  |
| save | 55 | ok |  |
| places | 56 | ok |  |
| place | 74 | ok |  |
| set | 200 | ok |  |
| onToggled | 279 | ok |  |
| onToggled | 288 | ok |  |
| onToggled | 294 | ok |  |
| onToggled | 320 | ok |  |
| onToggled | 341 | ok |  |
| onMoved | 356 | fixed | the brightness slider always showed full |
| onToggled | 363 | ok |  |
| onToggled | 369 | ok |  |
| onReleased | 394 | ok |  |
| onClicked | 415 | ok |  |

### shell/Dictation.qml (7)

| function | line | mark | note |
|---|---|---|---|
| type | 30 | ok |  |
| start | 35 | ok |  |
| onViewChanged | 42 | ok |  |
| onHeard | 47 | ok |  |
| onFinished | 51 | ok |  |
| onHaveChanged | 55 | ok |  |
| onClicked | 90 | fixed | the x button still typed the words in Accurate mode |

### shell/Dock.qml (38)

| function | line | mark | note |
|---|---|---|---|
| along | 19 | ok |  |
| origin | 21 | ok |  |
| peekAt | 38 | ok |  |
| onWantedChanged | 46 | ok |  |
| onMagnifyingChanged | 73 | ok |  |
| tiles | 74 | ok |  |
| onTriggered | 81 | ok |  |
| endDrag | 100 | ok |  |
| dockMenu | 118 | ok |  |
| onHoveredChanged | 145 | ok |  |
| genieTargets | 199 | ok |  |
| part | 200 | ok |  |
| onTriggered | 212 | ok |  |
| onWidthChanged | 214 | ok |  |
| onXChanged | 214 | ok |  |
| onHeightChanged | 214 | ok |  |
| onYChanged | 214 | ok |  |
| onCountChanged | 215 | ok |  |
| onTargetsChanged | 216 | ok |  |
| onIconChanged | 217 | ok |  |
| onHeightChanged | 217 | ok |  |
| onDone | 228 | ok |  |
| restCentre | 255 | ok |  |
| goal | 266 | ok |  |
| step | 277 | ok |  |
| shift | 295 | ok |  |
| launch | 310 | ok |  |
| onStartingChanged | 316 | ok |  |
| onTriggered | 321 | ok |  |
| onDropped | 407 | ok |  |
| menuItems | 425 | ok |  |
| spot | 474 | ok |  |
| open | 475 | ok |  |
| onContainsMouseChanged | 492 | ok |  |
| onPressed | 506 | ok |  |
| onPositionChanged | 507 | ok |  |
| onReleased | 517 | ok |  |
| onClicked | 520 | ok |  |

### shell/DockPeek.qml (2)

| function | line | mark | note |
|---|---|---|---|
| grab | 25 | ok |  |
| onClicked | 64 | ok |  |

### shell/DockStack.qml (4)

| function | line | mark | note |
|---|---|---|---|
| read | 20 | ok |  |
| onStackPathChanged | 26 | ok |  |
| open | 39 | ok |  |
| openFolder | 40 | ok |  |

### shell/Extra.qml (15)

| function | line | mark | note |
|---|---|---|---|
| pickColour | 12 | ok |  |
| onStreamFinished | 17 | ok |  |
| ocr | 26 | ok |  |
| image | 31 | ok |  |
| pasteScript | 38 | ok |  |
| onStreamFinished | 42 | ok |  |
| fetchSports | 54 | ok |  |
| fetchStocks | 77 | ok |  |
| dnd | 93 | ok |  |
| onDoNotDisturbChanged | 102 | ok |  |
| keyCode | 109 | ok |  |
| register | 123 | ok |  |
| onRead | 135 | ok |  |
| onRead | 149 | ok |  |
| btAnswer | 159 | ok |  |

### shell/Glass.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/GlassRim.qml (3)

| function | line | mark | note |
|---|---|---|---|
| along | 32 | ok |  |
| onPaint | 39 | ok |  |
| dot | 50 | ok |  |

### shell/GlassShadow.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/HotCorners.qml (1)

| function | line | mark | note |
|---|---|---|---|
| keyOk | 37 | ok |  |

### shell/Ico.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/IconFiles.qml (3)

| function | line | mark | note |
|---|---|---|---|
| find | 22 | ok |  |
| rescan | 27 | ok |  |
| onStreamFinished | 33 | ok |  |

### shell/Island.qml (13)

| function | line | mark | note |
|---|---|---|---|
| face | 14 | ok |  |
| onFaceChanged | 27 | ok |  |
| onPressed | 37 | ok |  |
| want | 73 | ok |  |
| hoverOpens | 95 | ok |  |
| onFaceChanged | 97 | ok |  |
| onHoveredChanged | 166 | ok |  |
| onTapped | 177 | ok |  |
| onWheel | 195 | ok |  |
| onActiveScaleChanged | 210 | ok |  |
| onEntered | 219 | ok |  |
| onDropped | 220 | ok |  |
| onClicked | 268 | ok |  |

### shell/IslandAvatar.qml (1)

| function | line | mark | note |
|---|---|---|---|
| looksLikeName | 12 | ok |  |

### shell/IslandBars.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/IslandButton.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/IslandCard.qml (39)

| function | line | mark | note |
|---|---|---|---|
| onActiveChanged | 46 | ok |  |
| onClicked | 175 | ok |  |
| setDone | 224 | ok |  |
| onClicked | 228 | ok |  |
| onClicked | 232 | ok |  |
| onAccepted | 251 | ok |  |
| onStreamFinished | 269 | ok |  |
| onPaint | 274 | ok |  |
| hand | 280 | ok |  |
| run | 309 | ok |  |
| onClicked | 365 | ok |  |
| onClicked | 366 | ok |  |
| list | 406 | ok |  |
| onClicked | 471 | ok |  |
| onStreamFinished | 485 | ok |  |
| onStreamFinished | 508 | ok |  |
| onAccepted | 537 | ok |  |
| pair | 552 | ok |  |
| mins | 607 | ok |  |
| onPaint | 638 | ok |  |
| onClicked | 667 | ok |  |
| rows | 696 | ok |  |
| days | 729 | fixed | an impossible countdown date showed NaN days |
| onClicked | 732 | ok |  |
| onClicked | 767 | ok |  |
| onClicked | 784 | ok |  |
| onClicked | 789 | ok |  |
| onClicked | 843 | ok |  |
| refresh | 857 | ok |  |
| onStreamFinished | 862 | ok |  |
| flip | 865 | ok |  |
| onClicked | 903 | ok |  |
| onEdited | 913 | ok |  |
| go | 925 | fixed | thousands separators and late answers in translate/currency |
| onClicked | 949 | ok |  |
| onStreamFinished | 982 | ok |  |
| onClicked | 995 | ok |  |
| item | 1008 | ok |  |
| onClicked | 1042 | ok |  |

### shell/IslandChargeFx.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/IslandFace.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/IslandField.qml (1)

| function | line | mark | note |
|---|---|---|---|
| focusNow | 12 | ok |  |

### shell/IslandLive.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/IslandMedia.qml (4)

| function | line | mark | note |
|---|---|---|---|
| time | 16 | ok |  |
| onPositionChanged | 51 | ok |  |
| onReleased | 52 | ok |  |
| onWheel | 74 | ok |  |

### shell/IslandMoreCard.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/IslandPill.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/IslandPinned.qml (2)

| function | line | mark | note |
|---|---|---|---|
| onPositionChanged | 32 | ok |  |
| onReleased | 33 | ok |  |

### shell/IslandPop.qml (3)

| function | line | mark | note |
|---|---|---|---|
| onPopChanged | 10 | ok |  |
| set | 68 | ok |  |
| onPositionChanged | 70 | ok |  |

### shell/IslandPrompter.qml (3)

| function | line | mark | note |
|---|---|---|---|
| onTriggered | 23 | ok |  |
| onClicked | 29 | ok |  |
| onClicked | 33 | ok |  |

### shell/IslandRing.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/IslandSheet.qml (19)

| function | line | mark | note |
|---|---|---|---|
| jump | 131 | ok |  |
| go | 137 | ok |  |
| Component.onCompleted | 139 | ok |  |
| onWheel | 188 | ok |  |
| onClicked | 290 | ok |  |
| onClicked | 335 | ok |  |
| onTapped | 340 | ok |  |
| onClicked | 370 | ok |  |
| onClicked | 419 | ok |  |
| onClicked | 452 | ok |  |
| hits | 464 | ok |  |
| onTriggered | 472 | ok |  |
| onAccepted | 482 | ok |  |
| onClicked | 498 | ok |  |
| openFile | 501 | ok |  |
| onPositionChanged | 565 | ok |  |
| onReleased | 566 | ok |  |
| onCanceled | 574 | ok |  |
| onClicked | 611 | ok |  |

### shell/IslandSlider.qml (2)

| function | line | mark | note |
|---|---|---|---|
| at | 19 | ok |  |
| onPositionChanged | 21 | ok |  |

### shell/IslandSymbol.qml (1)

| function | line | mark | note |
|---|---|---|---|
| found | 39 | ok |  |

### shell/IslandText.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | fixed | copied text and notification titles were drawn as markup |

### shell/IslandToast.qml (5)

| function | line | mark | note |
|---|---|---|---|
| onToastChanged | 11 | fixed | a new notification arriving as one was swiped away vanished |
| onPressed | 28 | ok |  |
| onPositionChanged | 29 | ok |  |
| onReleased | 35 | ok |  |
| onTapped | 99 | ok |  |

### shell/Isle.qml (134)

| function | line | mark | note |
|---|---|---|---|
| on | 17 | ok |  |
| num | 18 | ok |  |
| str | 19 | ok |  |
| hoverIn | 42 | ok |  |
| onOpenChanged | 49 | ok |  |
| pull | 64 | ok |  |
| tap | 65 | ok |  |
| toggle | 77 | ok |  |
| close | 78 | ok |  |
| openTab | 79 | ok |  |
| show | 84 | ok |  |
| onPanelChanged | 85 | ok |  |
| onLockedChanged | 86 | ok |  |
| tabs | 95 | ok |  |
| tabCards | 103 | ok |  |
| cardDef | 154 | ok |  |
| cardOrder | 156 | ok |  |
| cardShown | 162 | ok |  |
| rowCards | 166 | ok |  |
| placeFirst | 171 | ok |  |
| setCardShown | 172 | ok |  |
| moveCard | 176 | ok |  |
| resetCards | 180 | ok |  |
| cardTint | 182 | ok |  |
| player | 188 | ok |  |
| onTriggered | 201 | ok |  |
| playPause | 204 | ok |  |
| seekTo | 210 | ok |  |
| onTrackKeyChanged | 212 | ok |  |
| lyricIndex | 231 | ok |  |
| fetchLyrics | 238 | ok |  |
| allows | 269 | ok |  |
| placeCard | 278 | ok |  |
| onStreamFinished | 288 | ok |  |
| holdPop | 293 | ok |  |
| showPop | 294 | ok |  |
| sound | 302 | ok |  |
| setVolume | 312 | ok |  |
| volumePop | 313 | ok |  |
| onMicMutedChanged | 316 | ok |  |
| onSinkChanged | 321 | ok |  |
| setBrightness | 329 | ok |  |
| onDoNotDisturbChanged | 332 | ok |  |
| onChargingChanged | 341 | ok |  |
| onBatteryLevelChanged | 347 | ok |  |
| onRead | 369 | ok |  |
| event | 373 | ok |  |
| human | 422 | ok |  |
| setActivity | 427 | ok |  |
| endActivity | 434 | ok |  |
| activityAct | 435 | ok |  |
| timeUp | 449 | ok |  |
| meetingCheck | 454 | fixed | The meeting's Mute button did not change after muting |
| manualActivity | 461 | ok |  |
| timeOf | 471 | ok |  |
| noteGroups | 475 | ok |  |
| onNotificationsChanged | 483 | ok |  |
| holdToast | 500 | ok |  |
| snooze | 501 | ok |  |
| openNote | 502 | ok |  |
| muteToday | 508 | ok |  |
| initials | 509 | ok |  |
| pins | 516 | ok |  |
| addClip | 517 | ok |  |
| copy | 521 | ok |  |
| pinClip | 522 | ok |  |
| shelve | 524 | ok |  |
| unshelve | 529 | ok |  |
| dropAction | 530 | fixed | The shelf's Share opened a Files window instead of sharing |
| pomoToggle | 547 | ok |  |
| pomoReset | 548 | ok |  |
| mmss | 549 | ok |  |
| day | 552 | fixed | Water, stand and focus counts did not start over after midnight |
| dayAdd | 556 | ok |  |
| onTriggered | 562 | ok |  |
| onTriggered | 577 | ok |  |
| addTimer | 592 | ok |  |
| toggleTimer | 593 | ok |  |
| removeTimer | 594 | ok |  |
| tickTimers | 595 | ok |  |
| stopwatchToggle | 612 | ok |  |
| stopwatchReset | 613 | ok |  |
| lap | 614 | ok |  |
| pinned | 617 | ok |  |
| pin | 618 | ok |  |
| movePinned | 619 | ok |  |
| unpin | 620 | ok |  |
| zoneCalc | 626 | ok |  |
| showToastLine | 646 | ok |  |
| onStreamFinished | 653 | ok |  |
| wantWeather | 654 | ok |  |
| getJson | 655 | ok |  |
| fetchWeather | 660 | ok |  |
| onWeatherCityChanged | 676 | ok |  |
| weatherWord | 677 | ok |  |
| weatherIcon | 678 | ok |  |
| tidy | 684 | ok |  |
| calc | 685 | ok |  |
| askSiri | 709 | ok |  |
| onWoke | 710 | ok |  |
| onDownloadsChanged | 717 | ok |  |
| onDownloadErrorChanged | 723 | ok |  |
| getModel | 725 | ok |  |
| onRead | 734 | ok |  |
| onStreamFinished | 748 | ok |  |
| toggle | 756 | ok |  |
| tap | 757 | ok |  |
| pull | 758 | ok |  |
| open | 759 | ok |  |
| close | 760 | ok |  |
| note | 761 | ok |  |
| calc | 762 | ok |  |
| search | 763 | ok |  |
| siri | 764 | ok |  |
| ask | 765 | ok |  |
| siriKey | 766 | ok |  |
| siriModel | 767 | ok |  |
| siriVoice | 768 | ok |  |
| siriSample | 769 | ok |  |
| siriModelDelete | 770 | ok |  |
| speechDelete | 771 | ok |  |
| dictationModels | 772 | ok |  |
| siriSpace | 773 | ok |  |
| prompter | 774 | ok |  |
| pickColour | 775 | ok |  |
| dnd | 776 | ok |  |
| dictate | 777 | ok |  |
| pop | 778 | ok |  |
| level | 779 | ok |  |
| activity | 781 | ok |  |
| end | 782 | ok |  |
| event | 783 | ok |  |
| shelve | 784 | ok |  |
| state | 785 | ok |  |

### shell/Launchpad.qml (14)

| function | line | mark | note |
|---|---|---|---|
| back | 37 | ok |  |
| folderOf | 44 | ok |  |
| move | 46 | ok |  |
| rename | 53 | ok |  |
| menuFor | 65 | ok |  |
| onExited | 96 | ok |  |
| matches | 121 | ok |  |
| sections | 126 | ok |  |
| tiles | 127 | ok |  |
| onClicked | 205 | ok |  |
| onShownChanged | 219 | ok |  |
| onClicked | 298 | ok |  |
| onClicked | 349 | ok |  |
| onClicked | 375 | ok |  |

### shell/Lock.qml (4)

| function | line | mark | note |
|---|---|---|---|
| onCompleted | 18 | ok |  |
| onError | 24 | ok |  |
| submit | 26 | ok |  |
| onAccepted | 104 | ok |  |

### shell/MacInstall.qml (4)

| function | line | mark | note |
|---|---|---|---|
| onExited | 35 | ok |  |
| onExited | 45 | ok |  |
| install | 51 | ok |  |
| onReleased | 126 | ok |  |

### shell/MenuBar.qml (20)

| function | line | mark | note |
|---|---|---|---|
| items | 31 | ok |  |
| remove | 35 | ok |  |
| on | 43 | ok |  |
| dateText | 44 | ok |  |
| timeText | 50 | ok |  |
| openFrom | 56 | ok |  |
| readouts | 61 | ok |  |
| heat | 64 | ok |  |
| drop | 87 | ok |  |
| onDoubleClicked | 95 | ok |  |
| confirm | 98 | ok |  |
| overview | 99 | ok |  |
| press | 101 | ok |  |
| batteryChoices | 111 | ok |  |
| hiddenItems | 121 | ok |  |
| systemMenu | 122 | ok |  |
| appMenu | 150 | ok |  |
| edit | 155 | ok |  |
| onWheel | 341 | ok |  |
| onClicked | 429 | ok |  |

### shell/Notifications.qml (7)

| function | line | mark | note |
|---|---|---|---|
| onNotification | 16 | ok |  |
| choice | 27 | ok |  |
| remember | 28 | ok |  |
| onLiveChanged | 37 | ok |  |
| refresh | 38 | ok |  |
| expire | 39 | ok |  |
| onClicked | 100 | ok |  |

### shell/Overlay.qml (10)

| function | line | mark | note |
|---|---|---|---|
| onPanelChanged | 27 | ok |  |
| onTriggered | 54 | ok |  |
| matches | 76 | ok |  |
| onClicked | 159 | ok |  |
| wants | 186 | ok |  |
| found | 188 | ok |  |
| look | 200 | ok |  |
| onTextChanged | 219 | ok |  |
| onClicked | 263 | ok |  |
| onClicked | 284 | ok |  |

### shell/Prefs.qml (3)

| function | line | mark | note |
|---|---|---|---|
| opt | 28 | ok |  |
| setOpt | 29 | ok |  |
| onLoaded | 44 | ok |  |

### shell/QuickLook.qml (17)

| function | line | mark | note |
|---|---|---|---|
| kind | 20 | ok |  |
| show | 33 | ok |  |
| hide | 34 | ok |  |
| step | 35 | ok |  |
| size | 40 | ok |  |
| onFileChanged | 50 | fixed | big text files were read whole and HTML files drawn as markup |
| read | 60 | ok |  |
| onStreamFinished | 66 | ok |  |
| onTextPathChanged | 82 | ok |  |
| onActivated | 94 | ok |  |
| onActivated | 97 | ok |  |
| onClicked | 125 | ok |  |
| onPressed | 168 | ok |  |
| onPositionChanged | 169 | ok |  |
| onDoubleClicked | 170 | ok |  |
| onWheel | 171 | ok |  |
| onLoaded | 197 | ok |  |

### shell/QuickLookMedia.qml (6)

| function | line | mark | note |
|---|---|---|---|
| toggle | 10 | ok |  |
| stop | 11 | ok |  |
| clock | 12 | ok |  |
| seek | 42 | ok |  |
| onPositionChanged | 44 | ok |  |
| onPositionChanged | 56 | ok |  |

### shell/QuickLookPdf.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/Saver.qml (6)

| function | line | mark | note |
|---|---|---|---|
| chosen | 28 | ok |  |
| firstScreen | 33 | ok |  |
| toggleScreen | 34 | ok |  |
| sw | 43 | ok |  |
| start | 51 | ok |  |
| stop | 57 | ok |  |

### shell/SaverScene.qml (6)

| function | line | mark | note |
|---|---|---|---|
| onPaint | 29 | ok |  |
| onPaint | 77 | ok |  |
| onFinished | 160 | ok |  |
| onStreamFinished | 174 | ok |  |
| step | 182 | ok |  |
| onStreamFinished | 215 | ok |  |

### shell/Screensaver.qml (11)

| function | line | mark | note |
|---|---|---|---|
| start | 12 | ok |  |
| stop | 13 | ok |  |
| onIsIdleChanged | 19 | ok |  |
| Component.onCompleted | 45 | ok |  |
| end | 48 | ok |  |
| onLoaded | 54 | ok |  |
| onLeave | 56 | ok |  |
| Keys.onPressed | 57 | ok |  |
| onPositionChanged | 72 | ok |  |
| onClicked | 78 | ok |  |
| onWheel | 83 | ok |  |

### shell/Settings.qml (14)

| function | line | mark | note |
|---|---|---|---|
| go | 33 | ok |  |
| step | 39 | ok |  |
| reveal | 44 | ok |  |
| onPageChanged | 50 | ok |  |
| onSettingsPageChanged | 55 | ok |  |
| act | 57 | ok |  |
| onStreamFinished | 71 | ok |  |
| onStreamFinished | 85 | ok |  |
| Keys.onEscapePressed | 121 | ok |  |
| show | 167 | ok |  |
| onClicked | 186 | ok |  |
| fill | 258 | ok |  |
| swap | 259 | ok |  |
| onFinished | 278 | ok |  |

### shell/SettingsAgent.qml (16)

| function | line | mark | note |
|---|---|---|---|
| on | 15 | ok |  |
| daylight | 23 | ok |  |
| onStreamFinished | 33 | ok |  |
| sleepMinutes | 38 | ok |  |
| onRead | 50 | ok |  |
| onRead | 59 | ok |  |
| play | 68 | ok |  |
| onVolumeChanged | 72 | ok |  |
| onNotificationsChanged | 88 | ok |  |
| onLoaded | 133 | ok |  |
| onTriggered | 140 | ok |  |
| onWantSavingChanged | 154 | ok |  |
| onLoaded | 177 | ok |  |
| onTriggered | 184 | ok |  |
| onActiveWindowChanged | 193 | ok |  |
| limit | 195 | ok |  |

### shell/Shell.qml (53)

| function | line | mark | note |
|---|---|---|---|
| toggle | 14 | ok |  |
| close | 19 | ok |  |
| openSettings | 28 | ok |  |
| readName | 35 | ok |  |
| openMenu | 41 | ok |  |
| loginFile | 44 | ok |  |
| setOpenAtLogin | 45 | ok |  |
| pin | 50 | ok |  |
| listHas | 53 | ok |  |
| listSet | 54 | ok |  |
| appName | 60 | ok |  |
| openWith | 61 | ok |  |
| openStack | 71 | ok |  |
| activeWindow | 76 | ok |  |
| activeAppName | 81 | ok |  |
| prettify | 87 | ok |  |
| entryFor | 91 | ok |  |
| wm | 104 | ok |  |
| onRead | 112 | ok |  |
| dockApps | 128 | ok |  |
| add | 132 | ok |  |
| activateApp | 156 | ok |  |
| apps | 171 | ok |  |
| start | 180 | ok |  |
| launched | 187 | ok |  |
| launch | 189 | ok |  |
| kwin | 190 | ok |  |
| missionControl | 191 | ok |  |
| gesture | 193 | ok |  |
| stepApp | 203 | fixed | backwards with nothing in front went to the second-last app |
| onTriggered | 223 | ok |  |
| _readCpu | 225 | ok |  |
| _readMem | 235 | ok |  |
| get | 236 | ok |  |
| onStreamFinished | 256 | ok |  |
| speed | 270 | ok |  |
| showNotes | 273 | ok |  |
| cornerAction | 277 | ok |  |
| toggle | 293 | ok |  |
| close | 294 | ok |  |
| dark | 295 | ok |  |
| settings | 296 | ok |  |
| lock | 297 | ok |  |
| gesture | 298 | ok |  |
| macinstall | 299 | ok |  |
| state | 300 | ok |  |
| widgets | 301 | ok |  |
| windows | 303 | ok |  |
| run | 306 | ok |  |
| timerToggle | 312 | ok |  |
| timerReset | 313 | ok |  |
| onTriggered | 314 | ok |  |
| onNightLightChanged | 321 | ok |  |

### shell/SideHead.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/SidePanel.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/SideRow.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/SideSearch.qml (2)

| function | line | mark | note |
|---|---|---|---|
| Keys.onEscapePressed | 25 | ok |  |
| onClicked | 34 | ok |  |

### shell/Siri.qml (27)

| function | line | mark | note |
|---|---|---|---|
| listen | 30 | fixed | an online voice kept talking over the microphone |
| onPartialChanged | 41 | ok |  |
| onHeard | 42 | ok |  |
| onStateChanged | 43 | ok |  |
| Component.onCompleted | 45 | ok |  |
| onTriggered | 59 | ok |  |
| Component.onDestruction | 60 | ok |  |
| takeAsk | 63 | ok |  |
| onSiriAskChanged | 64 | ok |  |
| ask | 65 | fixed | asking again while an answer streamed mixed the two |
| onStarted | 87 | ok |  |
| onRead | 89 | ok |  |
| onExited | 97 | ok |  |
| finish | 103 | ok |  |
| say | 108 | ok |  |
| onStarted | 118 | ok |  |
| reply | 122 | ok |  |
| run | 123 | ok |  |
| onTriggered | 162 | ok |  |
| onClicked | 197 | ok |  |
| onClicked | 222 | ok |  |
| onClicked | 223 | ok |  |
| onAccepted | 229 | ok |  |
| onStarted | 236 | ok |  |
| onExited | 237 | ok |  |
| onClicked | 253 | ok |  |
| onAccepted | 260 | ok |  |

### shell/Speech.qml (18)

| function | line | mark | note |
|---|---|---|---|
| send | 31 | ok |  |
| listen | 32 | ok |  |
| stop | 36 | ok |  |
| cancel | 37 | ok |  |
| download | 38 | ok |  |
| downloadAll | 39 | ok |  |
| speak | 40 | ok |  |
| remove | 41 | ok |  |
| shutup | 42 | ok |  |
| refresh | 43 | ok |  |
| megabytes | 44 | ok |  |
| progress | 46 | ok |  |
| setWake | 51 | ok |  |
| onOptsChanged | 54 | ok |  |
| onTriggered | 57 | ok |  |
| onRead | 62 | ok |  |
| onExited | 63 | unsure | if the helper crashes the wake phrase stays off until its switch is toggled |
| event | 65 | ok |  |

### shell/Spring.qml (4)

| function | line | mark | note |
|---|---|---|---|
| snap | 16 | ok |  |
| kick | 17 | ok |  |
| onTargetChanged | 18 | ok |  |
| step | 23 | ok |  |

### shell/Stage.qml (7)

| function | line | mark | note |
|---|---|---|---|
| groups | 17 | ok |  |
| rank | 26 | ok |  |
| toggle | 30 | ok |  |
| onOnChanged | 31 | ok |  |
| onActiveWindowChanged | 36 | ok |  |
| arrange | 41 | ok |  |
| bring | 58 | ok |  |

### shell/StageStrip.qml (2)

| function | line | mark | note |
|---|---|---|---|
| publish | 23 | ok |  |
| Component.onCompleted | 53 | ok |  |

### shell/StandBy.qml (16)

| function | line | mark | note |
|---|---|---|---|
| night | 28 | ok |  |
| hm | 37 | fixed | 12-hour clocks showed 14:05 for 2:05 |
| hh | 39 | ok |  |
| go | 41 | ok |  |
| nextFace | 42 | ok |  |
| key | 48 | ok |  |
| tap | 55 | ok |  |
| wheel | 56 | ok |  |
| onNowChanged | 80 | ok |  |
| onLoaded | 151 | ok |  |
| onDigitChanged | 183 | ok |  |
| part | 263 | ok |  |
| onPaint | 270 | ok |  |
| onPaint | 304 | ok |  |
| player | 379 | ok |  |
| onPaint | 441 | ok |  |

### shell/StatusGlyph.qml (1)

| function | line | mark | note |
|---|---|---|---|
| wave | 40 | ok |  |

### shell/StatusPanel.qml (15)

| function | line | mark | note |
|---|---|---|---|
| toggle | 22 | ok |  |
| confirm | 23 | ok |  |
| close | 24 | ok |  |
| openSettings | 25 | ok |  |
| openApp | 26 | ok |  |
| onPanelChanged | 28 | ok |  |
| onPicked | 189 | ok |  |
| title | 270 | ok |  |
| onMoved | 276 | ok |  |
| span | 317 | ok |  |
| Component.onCompleted | 335 | ok |  |
| step | 388 | ok |  |
| Component.onCompleted | 438 | ok |  |
| onClicked | 506 | ok |  |
| onActivated | 513 | ok |  |

### shell/Theme.qml (2)

| function | line | mark | note |
|---|---|---|---|
| highlight | 55 | ok |  |
| folder | 56 | ok |  |

### shell/Thumbs.qml (6)

| function | line | mark | note |
|---|---|---|---|
| file | 14 | ok |  |
| take | 15 | ok |  |
| next | 20 | ok |  |
| release | 28 | ok |  |
| finish | 32 | ok |  |
| onTriggered | 42 | ok |  |

### shell/TrafficLights.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 72 | ok |  |

### shell/UiButton.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/UiField.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/UiFilePanel.qml (11)

| function | line | mark | note |
|---|---|---|---|
| pickFolder | 19 | ok |  |
| open | 20 | ok |  |
| save | 21 | ok |  |
| has | 27 | ok |  |
| finish | 28 | ok |  |
| accept | 29 | fixed | saving over an existing file did not ask |
| onClicked | 60 | ok |  |
| onClicked | 68 | ok |  |
| onClicked | 94 | ok |  |
| onDoubleClicked | 95 | ok |  |
| onClicked | 104 | ok |  |

### shell/UiFolder.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/UiGroup.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/UiMenu.qml (3)

| function | line | mark | note |
|---|---|---|---|
| popup | 12 | ok |  |
| close | 18 | fixed | Escape did not close a right-click menu |
| onClicked | 58 | ok |  |

### shell/UiSeg.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 44 | ok |  |

### shell/UiSheet.qml (1)

| function | line | mark | note |
|---|---|---|---|
| close | 15 | ok |  |

### shell/UiSlider.qml (2)

| function | line | mark | note |
|---|---|---|---|
| at | 26 | fixed | after one drag the slider stopped following its value (video position) |
| onPositionChanged | 28 | ok |  |

### shell/UiSwitch.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 17 | ok |  |

### shell/UiTool.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/WMenu.qml (2)

| function | line | mark | note |
|---|---|---|---|
| show | 11 | ok |  |
| onClicked | 36 | ok |  |

### shell/WPop.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/WSeg.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/WToggle.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/WTool.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 38 | ok |  |

### shell/WallTile.qml (3)

| function | line | mark | note |
|---|---|---|---|
| any | 48 | ok |  |
| onPaint | 104 | ok |  |
| onClicked | 134 | ok |  |

### shell/WallVideo.qml (3)

| function | line | mark | note |
|---|---|---|---|
| onErrorOccurred | 16 | ok |  |
| sync | 19 | ok |  |
| onSourceChanged | 21 | ok |  |

### shell/Wallpaper.qml (7)

| function | line | mark | note |
|---|---|---|---|
| onLoaded | 48 | ok |  |
| key | 58 | ok |  |
| show | 59 | ok |  |
| go | 75 | ok |  |
| onFinished | 82 | ok |  |
| onNowChanged | 91 | ok |  |
| onClicked | 98 | ok |  |

### shell/Walls.qml (58)

| function | line | mark | note |
|---|---|---|---|
| dlRoot | 27 | ok |  |
| pathOf | 28 | ok |  |
| design | 37 | ok |  |
| mode | 46 | ok |  |
| dayPart | 55 | ok |  |
| previewDay | 59 | ok |  |
| onTriggered | 61 | ok |  |
| now | 64 | ok |  |
| clipFile | 83 | ok |  |
| use | 91 | ok |  |
| useStill | 97 | ok |  |
| useDaySet | 98 | ok |  |
| useClip | 99 | ok |  |
| useOnline | 100 | ok |  |
| useFile | 101 | ok |  |
| useColour | 102 | ok |  |
| setMode | 103 | ok |  |
| themeOf | 153 | ok |  |
| load | 157 | ok |  |
| base | 187 | ok |  |
| set | 197 | ok |  |
| onStreamFinished | 202 | ok |  |
| scan | 213 | ok |  |
| hasRef | 216 | ok |  |
| stillReady | 217 | ok |  |
| setReady | 218 | ok |  |
| clipReady | 219 | ok |  |
| previewOf | 220 | ok |  |
| tileOf | 222 | ok |  |
| clipStill | 226 | ok |  |
| jobOf | 235 | ok |  |
| fileState | 237 | ok |  |
| percent | 243 | ok |  |
| groupState | 249 | ok |  |
| groupPercent | 255 | ok |  |
| setJob | 257 | ok |  |
| fetchRows | 258 | ok |  |
| fetchClip | 266 | ok |  |
| clipState | 274 | ok |  |
| clipPercent | 279 | ok |  |
| clipError | 280 | ok |  |
| cancel | 282 | ok |  |
| cancelClip | 289 | ok |  |
| pump | 291 | ok |  |
| onRead | 311 | ok |  |
| onExited | 317 | ok |  |
| removeRows | 325 | ok |  |
| removeClip | 331 | ok |  |
| removeOnline | 337 | ok |  |
| wantPreview | 343 | ok |  |
| flushPreviews | 351 | ok |  |
| onRead | 358 | ok |  |
| onTriggered | 365 | ok |  |
| stamp | 374 | ok |  |
| onStreamFinished | 378 | fixed | Auto change from an empty folder re-listed it without end |
| pool | 382 | ok |  |
| next | 399 | ok |  |
| autoTick | 410 | ok |  |

### shell/WeatherFeed.qml (5)

| function | line | mark | note |
|---|---|---|---|
| onWeatherCityChanged | 18 | ok |  |
| onStreamFinished | 19 | ok |  |
| sky | 22 | ok |  |
| get | 26 | ok |  |
| refresh | 34 | ok |  |

### shell/WebData.qml (75)

| function | line | mark | note |
|---|---|---|---|
| run | 24 | ok |  |
| remember | 30 | ok |  |
| wipe | 36 | ok |  |
| opt | 58 | ok |  |
| setOpt | 59 | ok |  |
| addProfile | 67 | ok |  |
| editProfile | 72 | ok |  |
| removeProfile | 77 | ok |  |
| leftovers | 79 | ok |  |
| removeLeftovers | 83 | ok |  |
| checkKeyring | 97 | ok |  |
| loginsFor | 98 | ok |  |
| password | 99 | ok |  |
| saveLogin | 100 | ok |  |
| removeLogin | 108 | ok |  |
| setNever | 109 | ok |  |
| strongPassword | 110 | ok |  |
| extensions | 123 | ok |  |
| onLoadFinished | 129 | ok |  |
| onUnloadFinished | 140 | ok |  |
| onUninstallFinished | 141 | ok |  |
| onTriggered | 145 | ok |  |
| addExtension | 151 | ok |  |
| loadExtensions | 163 | ok |  |
| removeExtension | 164 | ok |  |
| enableExtension | 170 | ok |  |
| extList | 176 | ok |  |
| storeId | 177 | ok |  |
| hasExtension | 178 | ok |  |
| myLanguage | 184 | ok |  |
| languageName | 185 | ok |  |
| translateTexts | 188 | ok |  |
| resolve | 225 | fixed | 'error: …' and '3.14' were opened as addresses; Search with … opened the site |
| search | 231 | ok |  |
| host | 232 | ok |  |
| suggest | 233 | ok |  |
| isFav | 249 | ok |  |
| isMarked | 250 | ok |  |
| addFav | 251 | ok |  |
| addMark | 252 | ok |  |
| removeMark | 253 | ok |  |
| addFolder | 254 | ok |  |
| removeFolder | 255 | ok |  |
| inReading | 256 | ok |  |
| addReading | 257 | ok |  |
| removeReading | 258 | ok |  |
| markRead | 259 | ok |  |
| iconFor | 263 | ok |  |
| noteIcon | 264 | ok |  |
| site | 274 | ok |  |
| setSite | 275 | ok |  |
| visit | 285 | ok |  |
| clearHistory | 293 | ok |  |
| forget | 297 | ok |  |
| clearWebsiteData | 298 | ok |  |
| frequent | 300 | ok |  |
| onReadyChanged | 306 | ok |  |
| saveGroup | 315 | ok |  |
| removeGroup | 320 | ok |  |
| group | 321 | ok |  |
| saveSession | 323 | ok |  |
| addClosed | 325 | ok |  |
| takeClosed | 326 | ok |  |
| blockedWeek | 331 | ok |  |
| day | 338 | ok |  |
| count | 339 | ok |  |
| onTriggered | 348 | ok |  |
| agent | 361 | ok |  |
| Component.onCompleted | 373 | ok |  |
| onDownloadRequested | 385 | ok |  |
| allowInsecure | 407 | ok |  |
| applySynced | 412 | ok |  |
| download | 417 | ok |  |
| clearDownloads | 422 | ok |  |
| size | 424 | ok |  |

### shell/WebOverview.qml (2)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 69 | ok |  |
| onClicked | 90 | ok |  |

### shell/WebPage.qml (34)

| function | line | mark | note |
|---|---|---|---|
| load | 38 | ok |  |
| run | 39 | ok |  |
| runApart | 41 | ok |  |
| watchLogin | 44 | ok |  |
| gotLogin | 49 | ok |  |
| fillLogin | 55 | ok |  |
| fillStrong | 56 | ok |  |
| fillContact | 57 | ok |  |
| translate | 61 | ok |  |
| next | 77 | ok |  |
| showOriginal | 91 | ok |  |
| toggleReader | 92 | ok |  |
| readerLook | 97 | ok |  |
| restyleReader | 98 | ok |  |
| setDark | 99 | ok |  |
| startHiding | 103 | ok |  |
| stopHiding | 104 | ok |  |
| showHidden | 105 | ok |  |
| setZoom | 106 | ok |  |
| find | 111 | ok |  |
| settle | 113 | ok |  |
| onTrackerBlocked | 132 | ok |  |
| onUrlChanged | 155 | ok |  |
| onIconChanged | 156 | ok |  |
| onLoadingChanged | 158 | ok |  |
| onFindTextFinished | 174 | ok |  |
| onJavaScriptConsoleMessage | 175 | ok |  |
| onFullScreenRequested | 186 | ok |  |
| onContextMenuRequested | 187 | ok |  |
| onCertificateError | 188 | ok |  |
| onPermissionRequested | 189 | ok |  |
| onJavaScriptDialogRequested | 190 | ok |  |
| onAuthenticationDialogRequested | 191 | ok |  |
| onRenderProcessTerminated | 192 | ok |  |

### shell/WebPanels.qml (40)

| function | line | mark | note |
|---|---|---|---|
| beginMark | 17 | fixed | Editing a bookmark lost its folder and name |
| onClicked | 74 | ok |  |
| onPicked | 78 | ok |  |
| onClicked | 81 | ok |  |
| onClicked | 82 | ok |  |
| onClicked | 85 | ok |  |
| onClicked | 86 | ok |  |
| onClicked | 92 | ok |  |
| onClicked | 114 | ok |  |
| onClicked | 116 | ok |  |
| onClicked | 117 | ok |  |
| onClicked | 118 | ok |  |
| onClicked | 121 | ok |  |
| onClicked | 122 | ok |  |
| onClicked | 132 | ok |  |
| onClicked | 133 | ok |  |
| onClicked | 135 | ok |  |
| onClicked | 137 | ok |  |
| onClicked | 138 | ok |  |
| onClicked | 140 | ok |  |
| onClicked | 141 | ok |  |
| onClicked | 154 | ok |  |
| onClicked | 179 | ok |  |
| onClicked | 181 | ok |  |
| onClicked | 217 | ok |  |
| onClicked | 221 | ok |  |
| onClicked | 273 | ok |  |
| onClicked | 287 | ok |  |
| onClicked | 306 | ok |  |
| onClicked | 310 | ok |  |
| onClicked | 311 | ok |  |
| onClicked | 313 | ok |  |
| onClosed | 320 | ok |  |
| onClicked | 331 | ok |  |
| onClicked | 336 | ok |  |
| onWindowCloseRequested | 348 | ok |  |
| onNewWindowRequested | 349 | ok |  |
| onClicked | 370 | ok |  |
| onClicked | 374 | ok |  |
| onClicked | 392 | ok |  |

### shell/WebPip.qml (10)

| function | line | mark | note |
|---|---|---|---|
| begin | 30 | ok |  |
| end | 38 | ok |  |
| spot | 46 | ok |  |
| settle | 47 | ok |  |
| clock | 50 | ok |  |
| onPressed | 77 | ok |  |
| onPositionChanged | 78 | ok |  |
| onReleased | 85 | ok |  |
| onWheel | 91 | ok |  |
| onClicked | 118 | ok |  |

### shell/WebRun.qml (3)

| function | line | mark | note |
|---|---|---|---|
| onStarted | 18 | ok |  |
| onExited | 19 | ok |  |
| run | 22 | ok |  |

### shell/WebSettings.qml (18)

| function | line | mark | note |
|---|---|---|---|
| onVisibleChanged | 13 | ok |  |
| clear | 22 | ok |  |
| onClicked | 107 | ok |  |
| onClicked | 132 | ok |  |
| onDone | 165 | ok |  |
| onClicked | 178 | ok |  |
| onClicked | 179 | ok |  |
| onDone | 185 | ok |  |
| onClicked | 185 | ok |  |
| onClicked | 216 | ok |  |
| onDone | 257 | ok |  |
| onClicked | 257 | ok |  |
| onClicked | 259 | ok |  |
| onDone | 273 | ok |  |
| onClicked | 278 | ok |  |
| onClicked | 307 | ok |  |
| onClicked | 308 | ok |  |
| onClicked | 349 | ok |  |

### shell/WebSidebar.qml (12)

| function | line | mark | note |
|---|---|---|---|
| menuAt | 14 | ok |  |
| open | 15 | ok |  |
| dayName | 16 | ok |  |
| onClicked | 32 | ok |  |
| onPicked | 42 | ok |  |
| onClicked | 72 | ok |  |
| onAccepted | 83 | ok |  |
| onClicked | 99 | ok |  |
| onClicked | 138 | ok |  |
| onAccepted | 154 | ok |  |
| onClicked | 177 | ok |  |
| onClicked | 214 | ok |  |

### shell/WebStart.qml (5)

| function | line | mark | note |
|---|---|---|---|
| tint | 30 | ok |  |
| open | 31 | ok |  |
| known | 45 | ok |  |
| onClicked | 57 | ok |  |
| onClicked | 133 | ok |  |

### shell/WebSync.qml (8)

| function | line | mark | note |
|---|---|---|---|
| davWho | 23 | ok |  |
| soon | 25 | ok |  |
| onReadyChanged | 28 | ok |  |
| place | 31 | ok |  |
| env | 32 | ok |  |
| setDavPassword | 41 | ok |  |
| now | 45 | ok |  |
| merge | 57 | ok |  |

### shell/WebWindow.qml (73)

| function | line | mark | note |
|---|---|---|---|
| openSettings | 21 | ok |  |
| startPip | 23 | ok |  |
| loginFocused | 28 | ok |  |
| pinCount | 90 | ok |  |
| makeTab | 92 | ok |  |
| setState | 93 | ok |  |
| ensurePage | 95 | ok |  |
| activate | 101 | ok |  |
| snap | 112 | ok |  |
| select | 118 | ok |  |
| newTab | 119 | ok |  |
| startAddress | 127 | ok |  |
| go | 128 | ok |  |
| closeTab | 136 | ok |  |
| drop | 149 | ok |  |
| closeOthers | 150 | ok |  |
| reopen | 151 | ok |  |
| moveTab | 152 | fixed | Unpinned tabs could be dragged ahead of pinned ones |
| pinTab | 159 | ok |  |
| duplicate | 164 | ok |  |
| arrange | 165 | ok |  |
| openRequest | 169 | ok |  |
| inspect | 177 | ok |  |
| serial | 185 | ok |  |
| persist | 186 | ok |  |
| pageLoaded | 193 | ok |  |
| fill | 194 | ok |  |
| switchGroup | 201 | ok |  |
| newGroup | 207 | ok |  |
| Component.onCompleted | 214 | ok |  |
| onTriggered | 228 | ok |  |
| copy | 235 | ok |  |
| say | 236 | ok |  |
| onExtensionResult | 238 | ok |  |
| focusAddress | 239 | ok |  |
| openPop | 240 | ok |  |
| addBookmark | 245 | ok |  |
| addReading | 246 | ok |  |
| exportPdf | 252 | fixed | Export overwrote a same-named PDF |
| pdfDone | 259 | ok |  |
| savePage | 264 | ok |  |
| translate | 265 | ok |  |
| addToDock | 266 | fixed | A % in the address was lost from the Dock entry |
| write | 270 | ok |  |
| pageMenu | 277 | ok |  |
| act | 279 | ok |  |
| tabMenu | 303 | ok |  |
| showMenu | 323 | ok |  |
| buildSugg | 326 | ok |  |
| hit | 332 | ok |  |
| pickSugg | 346 | ok |  |
| onActivated | 358 | ok |  |
| onActivated | 384 | ok |  |
| onActivated | 387 | ok |  |
| onActivated | 395 | ok |  |
| onPressed | 455 | ok |  |
| onPositionChanged | 456 | ok |  |
| onReleased | 457 | ok |  |
| onClicked | 458 | ok |  |
| onClicked | 529 | ok |  |
| slotX | 539 | ok |  |
| onClicked | 575 | ok |  |
| onAccepted | 598 | ok |  |
| onClicked | 652 | ok |  |
| onClicked | 671 | ok |  |
| onPositionChanged | 730 | ok |  |
| onClicked | 787 | ok |  |
| onClicked | 792 | ok |  |
| onClicked | 830 | ok |  |
| kindOf | 838 | ok |  |
| answer | 851 | ok |  |
| answer | 869 | ok |  |
| done | 942 | ok |  |

### shell/WidgetData.qml (74)

| function | line | mark | note |
|---|---|---|---|
| inUse | 22 | ok |  |
| want | 28 | ok |  |
| time | 35 | ok |  |
| onStreamFinished | 43 | ok |  |
| cityTime | 51 | ok |  |
| reminderWhen | 85 | ok |  |
| toggleReminder | 86 | ok |  |
| addReminder | 87 | ok |  |
| removeReminder | 88 | ok |  |
| noteTitle | 93 | ok |  |
| notePreview | 94 | ok |  |
| edited | 95 | ok |  |
| addNote | 99 | ok |  |
| setNote | 100 | ok |  |
| removeNote | 101 | ok |  |
| journalHead | 103 | ok |  |
| journalToday | 105 | ok |  |
| coming | 109 | ok |  |
| eventsOn | 113 | ok |  |
| dayWord | 114 | ok |  |
| addEvent | 119 | ok |  |
| removeEvent | 120 | ok |  |
| sticky | 125 | ok |  |
| newSticky | 126 | ok |  |
| setSticky | 127 | ok |  |
| timerLeft | 131 | ok |  |
| marks | 134 | fixed | Favourites widget read keys the Web app never writes |
| watchToggle | 145 | ok |  |
| watchReset | 146 | ok |  |
| watchLap | 147 | ok |  |
| onTimerRunningChanged | 151 | ok |  |
| player | 154 | ok |  |
| onTriggered | 160 | ok |  |
| batteries | 163 | ok |  |
| kind | 165 | ok |  |
| onStreamFinished | 194 | ok |  |
| push | 212 | ok |  |
| uptimeText | 219 | ok |  |
| freeUp | 226 | ok |  |
| onLoaded | 237 | fixed | Widgets and Settings saved Screen Time over each other (same file, two forms) |
| onLoaded | 243 | ok |  |
| onTriggered | 253 | ok |  |
| screenDay | 270 | ok |  |
| sorted | 272 | ok |  |
| onStreamFinished | 284 | ok |  |
| setWifi | 291 | ok |  |
| setBt | 292 | ok |  |
| onStreamFinished | 299 | fixed | Recent files with & or ' in the name kept &amp; |
| onStreamFinished | 313 | ok |  |
| album | 315 | ok |  |
| relist | 320 | ok |  |
| wallStep | 340 | ok |  |
| open | 346 | ok |  |
| openUrl | 347 | ok |  |
| app | 348 | ok |  |
| get | 352 | ok |  |
| getJson | 357 | ok |  |
| onLoaded | 369 | ok |  |
| deg | 371 | ok |  |
| fetchWeather | 374 | ok |  |
| load | 376 | ok |  |
| onWeatherCityChanged | 394 | ok |  |
| weatherHour | 397 | ok |  |
| turnOn | 421 | ok |  |
| turnOff | 422 | ok |  |
| refresh | 423 | ok |  |
| done | 424 | fixed | An empty result counted as offline |
| feed | 428 | ok |  |
| onTriggered | 429 | ok |  |
| quote | 432 | ok |  |
| money | 437 | ok |  |
| make | 454 | ok |  |
| un | 497 | ok |  |
| pick | 500 | ok |  |

### shell/WidgetStore.qml (46)

| function | line | mark | note |
|---|---|---|---|
| setHidden | 35 | ok |  |
| onGalleryOpenChanged | 40 | ok |  |
| openGallery | 41 | ok |  |
| done | 42 | ok |  |
| expand | 45 | ok |  |
| collapse | 46 | ok |  |
| settle | 77 | ok |  |
| seed | 86 | ok |  |
| put | 88 | ok |  |
| newId | 94 | ok |  |
| byId | 95 | ok |  |
| face | 97 | ok |  |
| change | 102 | ok |  |
| setData | 104 | ok |  |
| free | 113 | ok |  |
| snap | 124 | ok |  |
| firstFree | 146 | ok |  |
| add | 159 | ok |  |
| remove | 169 | ok |  |
| resize | 170 | ok |  |
| move | 175 | ok |  |
| arrange | 177 | ok |  |
| cardsOf | 188 | ok |  |
| stack | 189 | ok |  |
| turn | 196 | ok |  |
| unstack | 198 | ok |  |
| plain | 203 | ok |  |
| removeCard | 210 | ok |  |
| band | 219 | ok |  |
| used | 220 | ok |  |
| usesOf | 221 | ok |  |
| smartPick | 223 | ok |  |
| list | 232 | ok |  |
| setList | 233 | ok |  |
| gallery | 237 | ok |  |
| hide | 238 | ok |  |
| add | 239 | ok |  |
| remove | 240 | ok |  |
| resize | 241 | ok |  |
| expand | 242 | ok |  |
| collapse | 243 | ok |  |
| clear | 244 | ok |  |
| stack | 245 | ok |  |
| turn | 246 | ok |  |
| edit | 247 | ok |  |
| list | 248 | ok |  |

### shell/Widgets.qml (11)

| function | line | mark | note |
|---|---|---|---|
| onWidthChanged | 41 | ok |  |
| onHeightChanged | 42 | ok |  |
| sync | 47 | ok |  |
| onIdsChanged | 54 | ok |  |
| Component.onCompleted | 55 | ok |  |
| regions | 59 | ok |  |
| under | 69 | ok |  |
| held | 80 | ok |  |
| dropped | 81 | ok |  |
| onClicked | 177 | ok |  |
| tileMenu | 186 | ok |  |

### shell/WinShot.qml (3)

| function | line | mark | note |
|---|---|---|---|
| load | 11 | ok |  |
| onWinIdChanged | 17 | ok |  |
| onStampChanged | 19 | ok |  |

### shell/app-about.qml (5)

| function | line | mark | note |
|---|---|---|---|
| real | 26 | ok |  |
| model | 31 | ok |  |
| graphics | 39 | ok |  |
| onStreamFinished | 66 | ok |  |
| onClicked | 164 | ok |  |

### shell/app-activity.qml (20)

| function | line | mark | note |
|---|---|---|---|
| energy | 29 | ok |  |
| bytes | 30 | ok |  |
| clock | 37 | ok |  |
| columns | 42 | ok |  |
| shown | 51 | ok |  |
| value | 55 | ok |  |
| sortBy | 59 | ok |  |
| end | 64 | ok |  |
| rowMenu | 70 | ok |  |
| onRead | 82 | ok |  |
| Keys.onPressed | 98 | ok |  |
| onPicked | 117 | ok |  |
| onClicked | 166 | ok |  |
| onDoubleClicked | 167 | ok |  |
| pairs | 178 | ok |  |
| onPaint | 211 | ok |  |
| x | 216 | ok |  |
| ask | 237 | ok |  |
| onClicked | 246 | ok |  |
| onClicked | 247 | ok |  |

### shell/app-calculator.qml (22)

| function | line | mark | note |
|---|---|---|---|
| keep | 26 | ok |  |
| remember | 27 | ok |  |
| copy | 32 | ok |  |
| value | 41 | ok |  |
| press | 42 | ok |  |
| prog | 82 | ok |  |
| unitsOf | 113 | ok |  |
| setKind | 114 | ok |  |
| type | 118 | ok |  |
| converted | 126 | ok |  |
| fetchRates | 130 | ok |  |
| onActivated | 176 | ok |  |
| Keys.onPressed | 178 | ok |  |
| onPicked | 199 | ok |  |
| scienceKeys | 219 | ok |  |
| onClicked | 252 | ok |  |
| onClicked | 288 | ok |  |
| onChose | 293 | ok |  |
| onChose | 296 | ok |  |
| onToggled | 302 | ok |  |
| onClicked | 326 | ok |  |
| onClicked | 341 | ok |  |

### shell/app-calendar.qml (31)

| function | line | mark | note |
|---|---|---|---|
| onTriggered | 26 | ok |  |
| keep | 28 | ok |  |
| setView | 29 | ok |  |
| tintOf | 30 | ok |  |
| visibleEvent | 31 | ok |  |
| eventsOn | 32 | ok |  |
| move | 35 | ok |  |
| weekStart | 38 | ok |  |
| heading | 39 | ok |  |
| put | 44 | ok |  |
| remove | 45 | ok |  |
| create | 46 | ok |  |
| eventMenu | 50 | ok |  |
| say | 59 | ok |  |
| onLoaded | 64 | ok |  |
| Component.onCompleted | 77 | ok |  |
| onClicked | 93 | ok |  |
| Keys.onPressed | 101 | ok |  |
| onAccepted | 159 | ok |  |
| onPicked | 185 | ok |  |
| onClicked | 234 | ok |  |
| minutes | 251 | ok |  |
| placed | 253 | ok |  |
| close | 259 | ok |  |
| onClicked | 329 | ok |  |
| onClicked | 365 | ok |  |
| onClicked | 388 | ok |  |
| edit | 408 | ok |  |
| done | 417 | ok |  |
| onToggled | 437 | ok |  |
| onClicked | 460 | ok |  |

### shell/app-capture.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/app-clock.qml (49)

| function | line | mark | note |
|---|---|---|---|
| set | 22 | ok |  |
| onStreamFinished | 53 | ok |  |
| onTriggered | 58 | ok |  |
| offOf | 60 | ok |  |
| cityDate | 61 | ok |  |
| secsOfDay | 62 | ok |  |
| clockText | 63 | ok |  |
| ampm | 67 | ok |  |
| dayWord | 68 | ok |  |
| repeatText | 82 | ok |  |
| saveAlarm | 90 | ok |  |
| live | 98 | ok |  |
| dropAlarm | 105 | ok |  |
| startTimer | 106 | ok |  |
| patchTimer | 114 | ok |  |
| toggleTimer | 115 | ok |  |
| dropTimer | 119 | ok |  |
| leftOf | 120 | ok |  |
| sweep | 122 | unsure | a timer that ran out while the computer slept is removed without ringing |
| span | 123 | ok |  |
| p | 126 | ok |  |
| spanWords | 129 | ok |  |
| daemon | 133 | ok |  |
| Component.onCompleted | 134 | ok |  |
| readRing | 146 | ok |  |
| stopRing | 147 | ok |  |
| swToggle | 158 | ok |  |
| swLap | 162 | ok |  |
| swText | 166 | ok |  |
| p | 168 | ok |  |
| setTo | 216 | fixed | after stepping a time box it stopped showing the alarm's time |
| onTextEdited | 225 | ok |  |
| Keys.onPressed | 261 | ok |  |
| px | 292 | ok |  |
| py | 293 | ok |  |
| onPaint | 311 | ok |  |
| onReleased | 384 | ok |  |
| onClicked | 427 | ok |  |
| onClicked | 620 | ok |  |
| edit | 631 | ok |  |
| patch | 636 | ok |  |
| onClicked | 667 | ok |  |
| onPicked | 675 | ok |  |
| onClicked | 684 | ok |  |
| onClicked | 688 | ok |  |
| onClicked | 712 | ok |  |
| onPicked | 723 | ok |  |
| onClicked | 729 | ok |  |
| addNew | 754 | ok |  |

### shell/app-emoji.qml (12)

| function | line | mark | note |
|---|---|---|---|
| say | 28 | ok |  |
| keep | 32 | ok |  |
| find | 33 | ok |  |
| shown | 34 | ok |  |
| pick | 51 | ok |  |
| toggleFav | 57 | ok |  |
| searchGifs | 64 | ok |  |
| pickGif | 86 | ok |  |
| onEdited | 101 | ok |  |
| onAccepted | 102 | ok |  |
| onClicked | 137 | ok |  |
| onClicked | 186 | ok |  |

### shell/app-files.qml (77)

| function | line | mark | note |
|---|---|---|---|
| remember | 40 | ok |  |
| tagColor | 48 | ok |  |
| setTag | 49 | ok |  |
| showView | 50 | ok |  |
| saveSearch | 52 | ok |  |
| name | 55 | ok |  |
| dirOf | 56 | ok |  |
| setTab | 57 | ok |  |
| go | 58 | ok |  |
| goBack | 64 | ok |  |
| goFwd | 65 | ok |  |
| newTab | 66 | ok |  |
| closeTab | 67 | ok |  |
| isApp | 68 | ok |  |
| shown | 72 | ok |  |
| emptyTrash | 74 | ok |  |
| isArchive | 75 | ok |  |
| open | 77 | ok |  |
| undo | 82 | ok |  |
| invert | 83 | ok |  |
| openSel | 84 | ok |  |
| isDirPath | 85 | ok |  |
| op | 86 | ok |  |
| newFolder | 87 | fixed | made folders inside Recents and search lists |
| toTrash | 93 | ok |  |
| deleteNow | 94 | unsure | Shift+Delete erases without asking; may be intended |
| copy | 95 | ok |  |
| paste | 96 | fixed | pasted into list views, moving files into a cache folder |
| rename | 97 | unsure | Rename in Recents or search results does nothing; helper supports it |
| pin | 102 | ok |  |
| unpin | 103 | ok |  |
| pick | 104 | ok |  |
| step | 113 | fixed | Up/Down in icon view moved one item sideways |
| size | 120 | ok |  |
| ext | 121 | ok |  |
| kind | 122 | ok |  |
| isImage | 127 | ok |  |
| isText | 128 | ok |  |
| itemMenu | 129 | fixed | hidden entries left stray dividing lines; duplicate shortcuts did nothing (Ctrl+L, Ctrl+Shift+A); Ctrl+Shift+Delete skipped the warning; #?% folders showed the disk root |
| spaceMenu | 153 | fixed | stray dividing lines |
| names | 172 | ok |  |
| paths | 173 | ok |  |
| onStreamFinished | 192 | ok |  |
| onActivated | 236 | ok |  |
| onActivated | 238 | ok |  |
| onActivated | 239 | ok |  |
| onActivated | 240 | ok |  |
| onActivated | 241 | ok |  |
| onActivated | 242 | ok |  |
| onActivated | 248 | ok |  |
| on | 318 | ok |  |
| onClicked | 353 | ok |  |
| onClicked | 408 | ok |  |
| onClicked | 417 | ok |  |
| Keys.onEscapePressed | 430 | ok |  |
| onPathChanged | 431 | ok |  |
| onClicked | 456 | ok |  |
| onClicked | 475 | ok |  |
| onClicked | 485 | ok |  |
| onDoubleClicked | 491 | ok |  |
| Component.onCompleted | 501 | ok |  |
| onAccepted | 502 | ok |  |
| Keys.onEscapePressed | 503 | ok |  |
| onClicked | 564 | ok |  |
| chain | 597 | ok |  |
| onClicked | 631 | ok |  |
| onClicked | 695 | ok |  |
| Component.onCompleted | 710 | ok |  |
| onAccepted | 711 | ok |  |
| onStreamFinished | 721 | ok |  |
| onLookChanged | 733 | ok |  |
| onMoved | 742 | ok |  |
| onClicked | 750 | ok |  |
| onStreamFinished | 769 | ok |  |
| onClicked | 834 | ok |  |
| onClicked | 839 | ok |  |
| onClicked | 869 | ok |  |

### shell/app-fileshare.qml (11)

| function | line | mark | note |
|---|---|---|---|
| note | 24 | ok |  |
| send | 25 | ok |  |
| add | 26 | ok |  |
| drop | 27 | ok |  |
| offer | 29 | ok |  |
| add | 31 | ok |  |
| launch | 33 | ok |  |
| onRead | 40 | ok |  |
| onPaint | 75 | ok |  |
| onQrChanged | 82 | ok |  |
| onDropped | 113 | ok |  |

### shell/app-localsend.qml (11)

| function | line | mark | note |
|---|---|---|---|
| tell | 27 | ok |  |
| add | 28 | ok |  |
| name | 29 | ok |  |
| size | 30 | ok |  |
| heard | 31 | ok |  |
| onExited | 52 | ok |  |
| onDropped | 71 | ok |  |
| onAccepted | 118 | ok |  |
| onPicked | 121 | ok |  |
| onPicked | 139 | ok |  |
| onPicked | 140 | ok |  |

### shell/app-notes.qml (94)

| function | line | mark | note |
|---|---|---|---|
| tags | 56 | ok |  |
| refreshOpen | 77 | ok |  |
| matches | 88 | fixed | tag #work also showed #workout |
| group | 97 | ok |  |
| rows | 105 | ok |  |
| lines | 113 | ok |  |
| titleOf | 114 | ok |  |
| restOf | 115 | ok |  |
| when | 116 | ok |  |
| count | 120 | ok |  |
| setItems | 125 | ok |  |
| setExtra | 126 | ok |  |
| patch | 127 | ok |  |
| flush | 130 | fixed | wrote the page over a note changed or deleted elsewhere |
| open | 147 | fixed | opening a note left the page blank until clicked (notedoc load) |
| openFirst | 166 | ok |  |
| pick | 167 | ok |  |
| add | 171 | ok |  |
| remove | 182 | ok |  |
| recover | 190 | ok |  |
| forget | 199 | ok |  |
| purge | 203 | ok |  |
| togglePin | 204 | ok |  |
| move | 205 | ok |  |
| duplicate | 206 | ok |  |
| okName | 212 | ok |  |
| newFolder | 213 | ok |  |
| renameFolder | 216 | ok |  |
| removeFolder | 224 | ok |  |
| tell | 229 | ok |  |
| moveMenu | 232 | ok |  |
| noteMenu | 236 | ok |  |
| folderMenu | 263 | ok |  |
| trashMenu | 266 | ok |  |
| fileName | 271 | ok |  |
| shareMenu | 276 | ok |  |
| row | 280 | ok |  |
| mail | 294 | ok |  |
| shareFile | 302 | ok |  |
| exportAs | 307 | unsure | export overwrites a file of the same name without asking |
| printNote | 319 | ok |  |
| onExited | 328 | ok |  |
| on | 332 | ok |  |
| table | 334 | ok |  |
| tableItems | 340 | ok |  |
| attach | 344 | ok |  |
| pageMenu | 349 | ok |  |
| launch | 357 | ok |  |
| takeInbox | 359 | ok |  |
| format | 374 | ok |  |
| onStateChanged | 381 | ok |  |
| onEdited | 382 | ok |  |
| merge | 389 | ok |  |
| load | 403 | fixed | notes added by a widget were overwritten |
| onItemsChanged | 414 | ok |  |
| onExtraChanged | 415 | ok |  |
| onTriggered | 420 | ok |  |
| onActivated | 426 | ok |  |
| onActivated | 427 | ok |  |
| onActivated | 446 | ok |  |
| onClicked | 487 | ok |  |
| onPressed | 551 | ok |  |
| onPositionChanged | 552 | ok |  |
| onReleased | 560 | ok |  |
| onClicked | 565 | ok |  |
| onClicked | 632 | ok |  |
| onClicked | 643 | ok |  |
| onClicked | 645 | ok |  |
| onTextChanged | 661 | ok |  |
| onDropped | 679 | ok |  |
| reveal | 694 | ok |  |
| onWheel | 701 | ok |  |
| onClicked | 714 | ok |  |
| onCursorPositionChanged | 726 | ok |  |
| land | 730 | ok |  |
| charAt | 732 | ok |  |
| onPointChanged | 744 | ok |  |
| onTapped | 749 | ok |  |
| onDoubleTapped | 750 | ok |  |
| onTapped | 754 | ok |  |
| Keys.onPressed | 759 | ok |  |
| first | 776 | ok |  |
| last | 777 | ok |  |
| onPressed | 811 | ok |  |
| onClicked | 854 | ok |  |
| onClicked | 931 | ok |  |
| go | 959 | ok |  |
| accept | 960 | ok |  |
| onClicked | 993 | ok |  |
| onClicked | 1017 | ok |  |
| onSheetChanged | 1042 | ok |  |
| accept | 1053 | ok |  |
| dismiss | 1054 | ok |  |
| onClicked | 1113 | ok |  |

### shell/app-pcmanager.qml (23)

| function | line | mark | note |
|---|---|---|---|
| say | 34 | ok |  |
| setBusy | 36 | ok |  |
| size | 37 | ok |  |
| onStreamFinished | 44 | fixed | people with names over 8 letters got no Quit buttons |
| start | 71 | fixed | Space Map showed the old folder when clicked while busy |
| read | 72 | ok |  |
| boost | 80 | ok |  |
| clean | 81 | ok |  |
| ask | 85 | ok |  |
| launch | 87 | ok |  |
| onExited | 91 | ok |  |
| run | 93 | ok |  |
| onStreamFinished | 102 | ok |  |
| onPageChanged | 115 | ok |  |
| onCurrentChanged | 192 | ok |  |
| onClicked | 272 | ok |  |
| onClicked | 290 | ok |  |
| onToggled | 409 | ok |  |
| onClicked | 421 | ok |  |
| onClicked | 422 | ok |  |
| onClicked | 469 | ok |  |
| onClicked | 470 | ok |  |
| onClicked | 499 | ok |  |

### shell/app-phone.qml (5)

| function | line | mark | note |
|---|---|---|---|
| refresh | 22 | ok |  |
| set | 23 | ok |  |
| act | 24 | ok |  |
| onStreamFinished | 31 | ok |  |
| onToggled | 56 | ok |  |

### shell/app-photos.qml (67)

| function | line | mark | note |
|---|---|---|---|
| say | 44 | ok |  |
| keep | 47 | ok |  |
| Component.onCompleted | 51 | ok |  |
| onStreamFinished | 65 | ok |  |
| scan | 72 | ok |  |
| onExited | 74 | ok |  |
| onExited | 82 | ok |  |
| run | 86 | fixed | a second request while one ran was dropped, or reported as done |
| runNext | 87 | ok |  |
| launch | 93 | ok |  |
| count | 97 | ok |  |
| inSection | 98 | ok |  |
| monthOf | 106 | ok |  |
| shown | 107 | ok |  |
| name | 112 | ok |  |
| isFav | 118 | ok |  |
| isVideo | 119 | ok |  |
| size | 120 | ok |  |
| pick | 121 | ok |  |
| toggleFav | 128 | ok |  |
| addToAlbum | 133 | ok |  |
| removeFromAlbum | 137 | ok |  |
| newAlbum | 138 | ok |  |
| remove | 142 | fixed | items that failed to delete vanished from the grid |
| askRemove | 152 | ok |  |
| bring | 153 | ok |  |
| exportTo | 154 | fixed | same-named items skipped silently on export |
| menuFor | 155 | ok |  |
| onActivated | 199 | ok |  |
| onActivated | 200 | ok |  |
| Keys.onPressed | 205 | ok |  |
| onClicked | 243 | ok |  |
| onClicked | 269 | ok |  |
| onPicked | 294 | ok |  |
| onClicked | 297 | ok |  |
| onClicked | 298 | ok |  |
| onClicked | 321 | ok |  |
| rows | 340 | ok |  |
| onClicked | 390 | ok |  |
| onPressed | 421 | ok |  |
| show | 452 | ok |  |
| shut | 459 | ok |  |
| step | 460 | ok |  |
| playPause | 461 | ok |  |
| onWheel | 494 | ok |  |
| set | 520 | ok |  |
| onPositionChanged | 533 | ok |  |
| onPositionChanged | 551 | ok |  |
| onPositionChanged | 564 | ok |  |
| begin | 644 | ok |  |
| change | 645 | ok |  |
| draw | 647 | ok |  |
| finish | 657 | ok |  |
| cancel | 662 | ok |  |
| done | 663 | ok |  |
| onExited | 673 | ok |  |
| onClicked | 682 | ok |  |
| onClicked | 765 | ok |  |
| onClicked | 782 | ok |  |
| pictureFrom | 799 | ok |  |
| start | 800 | ok |  |
| stop | 801 | ok |  |
| next | 802 | ok |  |
| onDropped | 818 | ok |  |
| onClicked | 834 | ok |  |
| onClicked | 844 | ok |  |
| make | 852 | ok |  |

### shell/app-preview.qml (57)

| function | line | mark | note |
|---|---|---|---|
| say | 38 | ok |  |
| isPdf | 41 | ok |  |
| blank | 42 | ok |  |
| onStreamFinished | 50 | ok |  |
| load | 63 | fixed | many PDFs showed only page 1; several dropped files opened only one |
| loadNext | 64 | ok |  |
| addPages | 74 | ok |  |
| onStatusChanged | 81 | ok |  |
| Component.onCompleted | 90 | ok |  |
| remember | 93 | ok |  |
| undo | 94 | ok |  |
| redo | 95 | ok |  |
| patch | 96 | ok |  |
| rotate | 97 | ok |  |
| flip | 98 | ok |  |
| addMark | 99 | ok |  |
| applyCrop | 100 | ok |  |
| move | 103 | ok |  |
| movePage | 107 | ok |  |
| dropPage | 108 | ok |  |
| shownW | 110 | ok |  |
| shownH | 111 | ok |  |
| render | 116 | ok |  |
| renderNext | 117 | ok |  |
| onTriggered | 124 | ok |  |
| onExited | 135 | ok |  |
| run | 141 | ok |  |
| exportTo | 142 | ok |  |
| reduceTo | 147 | ok |  |
| printAll | 152 | fixed | printed before the file was written |
| paintMarks | 158 | ok |  |
| onPaint | 226 | ok |  |
| Keys.onPressed | 247 | ok |  |
| onClicked | 283 | ok |  |
| onClicked | 309 | ok |  |
| onClicked | 349 | ok |  |
| zoomBy | 387 | ok |  |
| at | 412 | ok |  |
| onPressed | 413 | ok |  |
| onPositionChanged | 424 | ok |  |
| onReleased | 429 | ok |  |
| reset | 439 | ok |  |
| commit | 440 | ok |  |
| onPressed | 467 | ok |  |
| onPositionChanged | 468 | ok |  |
| onPositionChanged | 483 | ok |  |
| place | 511 | ok |  |
| commit | 512 | ok |  |
| onMoved | 538 | ok |  |
| onDropped | 557 | ok |  |
| onClicked | 572 | ok |  |
| onClicked | 586 | ok |  |
| onPaint | 603 | ok |  |
| onPressed | 606 | ok |  |
| onPositionChanged | 607 | ok |  |
| onClicked | 611 | ok |  |
| onClicked | 617 | ok |  |

### shell/app-reminders.qml (21)

| function | line | mark | note |
|---|---|---|---|
| matches | 24 | ok |  |
| count | 33 | ok |  |
| stampOf | 34 | ok |  |
| shown | 35 | ok |  |
| groupOf | 41 | ok |  |
| update | 42 | ok |  |
| change | 43 | ok |  |
| remove | 44 | ok |  |
| tick | 45 | ok |  |
| add | 47 | ok |  |
| setLists | 53 | ok |  |
| deleteList | 54 | ok |  |
| itemMenu | 58 | ok |  |
| addList | 69 | ok |  |
| onClicked | 93 | ok |  |
| onClicked | 103 | ok |  |
| onAccepted | 120 | ok |  |
| onClicked | 154 | ok |  |
| onAccepted | 187 | ok |  |
| edit | 198 | ok |  |
| done | 199 | ok |  |

### shell/app-sheets.qml (59)

| function | line | mark | note |
|---|---|---|---|
| say | 38 | ok |  |
| colName | 42 | ok |  |
| cell | 43 | ok |  |
| raw | 44 | ok |  |
| value | 46 | ok |  |
| isNumber | 57 | ok |  |
| put | 61 | ok |  |
| step | 79 | ok |  |
| undo | 86 | ok |  |
| redo | 87 | ok |  |
| select | 90 | ok |  |
| clearSelection | 95 | ok |  |
| selectionText | 96 | ok |  |
| copy | 101 | ok |  |
| paste | 102 | ok |  |
| totals | 109 | ok |  |
| reshape | 118 | fixed | lone = was lost; row and column changes cannot be undone (unsure whether intended) |
| matrix | 126 | ok |  |
| sortBy | 127 | unsure | a text-only column treats its first row as a heading |
| key | 128 | ok |  |
| onStreamFinished | 141 | ok |  |
| load | 151 | ok |  |
| autosize | 152 | ok |  |
| colW | 161 | ok |  |
| onStarted | 168 | ok |  |
| onExited | 171 | fixed | edits made during a write counted as saved |
| save | 178 | ok |  |
| saveAs | 184 | ok |  |
| write | 185 | fixed | a partly read file could be written over itself |
| close | 209 | fixed | closed by the compositor it stayed running unseen |
| open | 210 | ok |  |
| launch | 212 | ok |  |
| onStreamFinished | 213 | ok |  |
| Component.onCompleted | 215 | ok |  |
| begin | 218 | ok |  |
| commit | 224 | ok |  |
| cancel | 231 | ok |  |
| find | 236 | ok |  |
| menuAt | 246 | ok |  |
| Keys.onPressed | 265 | ok |  |
| onClicked | 326 | ok |  |
| onClicked | 327 | ok |  |
| lefts | 357 | ok |  |
| cols | 362 | ok |  |
| reveal | 363 | ok |  |
| colAt | 369 | ok |  |
| rowAt | 370 | ok |  |
| v | 382 | ok |  |
| onPressed | 408 | ok |  |
| onPositionChanged | 415 | ok |  |
| onWheel | 417 | ok |  |
| Keys.onPressed | 433 | ok |  |
| onClicked | 459 | ok |  |
| onPositionChanged | 463 | ok |  |
| onClicked | 482 | ok |  |
| onClicked | 503 | ok |  |
| Keys.onEscapePressed | 520 | ok |  |
| onClicked | 526 | ok |  |
| onClicked | 541 | ok |  |

### shell/app-stickies.qml (22)

| function | line | mark | note |
|---|---|---|---|
| note | 20 | ok |  |
| sync | 21 | ok |  |
| read | 25 | ok |  |
| write | 33 | ok |  |
| change | 37 | ok |  |
| add | 42 | ok |  |
| remove | 46 | ok |  |
| launch | 52 | ok |  |
| Component.onCompleted | 63 | ok |  |
| refresh | 92 | ok |  |
| Component.onCompleted | 103 | ok |  |
| stash | 105 | ok |  |
| toggle | 112 | ok |  |
| resize | 120 | ok |  |
| list | 122 | ok |  |
| send | 136 | ok |  |
| close | 140 | ok |  |
| Component.onCompleted | 149 | ok |  |
| onClicked | 170 | ok |  |
| follow | 188 | ok |  |
| Keys.onPressed | 200 | ok |  |
| onTapped | 216 | ok |  |

### shell/app-teleprompter.qml (18)

| function | line | mark | note |
|---|---|---|---|
| keep | 49 | ok |  |
| clock | 50 | ok |  |
| play | 51 | ok |  |
| faster | 57 | ok |  |
| bigger | 58 | ok |  |
| edit | 59 | ok |  |
| done | 60 | ok |  |
| quit | 61 | ok |  |
| onTriggered | 63 | ok |  |
| onTriggered | 66 | ok |  |
| Component.onCompleted | 69 | ok |  |
| Keys.onPressed | 89 | ok |  |
| onClicked | 127 | ok |  |
| onCursorRectangleChanged | 145 | ok |  |
| onHit | 171 | ok |  |
| onHit | 177 | ok |  |
| onHit | 178 | ok |  |
| onLoaded | 189 | ok |  |

### shell/app-terminal.qml (35)

| function | line | mark | note |
|---|---|---|---|
| keep | 23 | ok |  |
| newTab | 47 | ok |  |
| closeTab | 48 | ok |  |
| launch | 55 | ok |  |
| onStreamFinished | 59 | ok |  |
| Keys.onPressed | 68 | ok |  |
| type | 161 | ok |  |
| refresh | 162 | ok |  |
| scrollBy | 163 | ok |  |
| clear | 164 | ok |  |
| selectAll | 165 | ok |  |
| selected | 166 | ok |  |
| order | 167 | ok |  |
| copy | 168 | ok |  |
| paste | 169 | ok |  |
| cellAt | 174 | ok |  |
| keySeq | 176 | ok |  |
| arrow | 179 | ok |  |
| tilde | 180 | ok |  |
| onTriggered | 212 | ok |  |
| onRead | 217 | ok |  |
| onLookChanged | 230 | ok |  |
| onFontSizeChanged | 230 | ok |  |
| onPaint | 236 | ok |  |
| onPressed | 305 | ok |  |
| more | 309 | ok |  |
| onPositionChanged | 317 | ok |  |
| onDoubleClicked | 318 | ok |  |
| word | 320 | ok |  |
| onWheel | 326 | ok |  |
| show | 342 | ok |  |
| hide | 343 | ok |  |
| go | 344 | ok |  |
| onEdited | 362 | ok |  |
| onClicked | 382 | ok |  |

### shell/app-textedit.qml (32)

| function | line | mark | note |
|---|---|---|---|
| isPlain | 33 | ok |  |
| openPath | 34 | ok |  |
| save | 39 | fixed | after cancelling the save panel on close, a later save quit the app |
| saveAs | 43 | ok |  |
| saveTo | 46 | ok |  |
| makePlain | 51 | ok |  |
| say | 63 | ok |  |
| sel | 67 | ok |  |
| toggle | 68 | ok |  |
| setSize | 76 | ok |  |
| setFamily | 77 | ok |  |
| setInk | 78 | ok |  |
| setAlign | 79 | ok |  |
| bullets | 80 | ok |  |
| find | 93 | ok |  |
| replaceOne | 104 | ok |  |
| replaceAll | 108 | fixed | overlapping matches |
| words | 115 | ok |  |
| onActivated | 146 | ok |  |
| onActivated | 157 | ok |  |
| onClicked | 167 | ok |  |
| onClicked | 187 | ok |  |
| onClicked | 191 | ok |  |
| onClicked | 234 | ok |  |
| onCursorRectangleChanged | 271 | ok |  |
| onClicked | 278 | ok |  |
| onClicked | 282 | ok |  |
| onClicked | 325 | ok |  |
| run | 343 | ok |  |
| next | 348 | ok |  |
| onExited | 355 | ok |  |
| onClicked | 386 | ok |  |

### shell/app-voicememos.qml (37)

| function | line | mark | note |
|---|---|---|---|
| say | 37 | ok |  |
| put | 40 | ok |  |
| fileOf | 41 | ok |  |
| clock | 42 | ok |  |
| stamp | 43 | ok |  |
| onExited | 49 | ok |  |
| run | 51 | ok |  |
| launch | 53 | ok |  |
| onStreamFinished | 62 | ok |  |
| readWave | 71 | fixed | switching recordings quickly showed and saved the wrong length |
| onCurrentChanged | 72 | ok |  |
| onRead | 85 | ok |  |
| onExited | 91 | ok |  |
| record | 103 | fixed | with no microphone an empty entry was left and nothing said |
| pauseRecording | 121 | ok |  |
| finishRecording | 122 | ok |  |
| remove | 124 | ok |  |
| duplicate | 129 | ok |  |
| enhance | 133 | ok |  |
| transcribe | 138 | ok |  |
| applyTrim | 146 | ok |  |
| menuFor | 150 | ok |  |
| onPositionChanged | 172 | ok |  |
| Keys.onPressed | 184 | ok |  |
| onClicked | 203 | ok |  |
| onClicked | 223 | ok |  |
| onClicked | 252 | ok |  |
| onClicked | 271 | ok |  |
| onClicked | 288 | ok |  |
| onEditingFinished | 304 | ok |  |
| Keys.onEscapePressed | 305 | ok |  |
| seek | 334 | ok |  |
| onPositionChanged | 348 | ok |  |
| onClicked | 378 | ok |  |
| onClicked | 388 | ok |  |
| onClicked | 392 | ok |  |
| make | 430 | ok |  |

### shell/app-weather.qml (32)

| function | line | mark | note |
|---|---|---|---|
| set | 19 | ok |  |
| key | 32 | ok |  |
| feed | 33 | ok |  |
| get | 35 | ok |  |
| put | 40 | ok |  |
| load | 41 | ok |  |
| refresh | 54 | ok |  |
| Component.onCompleted | 56 | ok |  |
| zoneCity | 68 | ok |  |
| share | 72 | ok |  |
| addCity | 78 | ok |  |
| removeCity | 83 | ok |  |
| deg | 86 | ok |  |
| speed | 87 | ok |  |
| kind | 88 | ok |  |
| words | 89 | ok |  |
| hourText | 95 | ok |  |
| timeText | 96 | ok |  |
| localTime | 97 | ok |  |
| compass | 98 | ok |  |
| aqiWord | 99 | ok |  |
| uvWord | 100 | ok |  |
| sky | 102 | ok |  |
| Keys.onPressed | 182 | ok |  |
| onCurrentChanged | 253 | ok |  |
| t | 363 | ok |  |
| h | 363 | ok |  |
| onEdited | 439 | ok |  |
| onAccepted | 440 | ok |  |
| onTriggered | 441 | ok |  |
| onClicked | 463 | ok |  |
| onClicked | 477 | ok |  |

### shell/app-web.qml (16)

| function | line | mark | note |
|---|---|---|---|
| syncProfiles | 18 | ok |  |
| onProfilesChanged | 25 | ok |  |
| dataFor | 31 | ok |  |
| onProfileRemoved | 39 | ok |  |
| onTriggered | 50 | ok |  |
| openWindow | 51 | ok |  |
| closeWindow | 61 | ok |  |
| front | 67 | ok |  |
| onReadyChanged | 93 | ok |  |
| begin | 94 | ok |  |
| open | 108 | ok |  |
| window | 113 | ok |  |
| secret | 114 | ok |  |
| webapp | 115 | ok |  |
| extension | 117 | ok |  |
| option | 119 | ok |  |

### shell/app-welcome.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onPicked | 80 | fixed | the welcome tour's Appearance and Dock magnification choices did nothing |

### shell/controls/WButton.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/controls/WCheckbox.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 45 | ok |  |

### shell/controls/WColorWell.qml (6)

| function | line | mark | note |
|---|---|---|---|
| onPaint | 20 | ok |  |
| hex | 35 | ok |  |
| show | 36 | ok |  |
| set | 48 | ok |  |
| at | 76 | ok |  |
| at | 89 | ok |  |

### shell/controls/WField.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/controls/WKeys.qml (2)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 30 | ok |  |
| Keys.onPressed | 31 | ok |  |

### shell/controls/WPopUp.qml (10)

| function | line | mark | note |
|---|---|---|---|
| at | 16 | ok |  |
| onClicked | 53 | ok |  |
| Keys.onSpacePressed | 55 | ok |  |
| Keys.onDownPressed | 56 | ok |  |
| show | 58 | ok |  |
| close | 76 | ok |  |
| choose | 77 | ok |  |
| widest | 83 | ok |  |
| Keys.onUpPressed | 96 | ok |  |
| Keys.onDownPressed | 97 | ok |  |

### shell/controls/WRadio.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 41 | ok |  |

### shell/controls/WSegmented.qml (2)

| function | line | mark | note |
|---|---|---|---|
| at | 13 | ok |  |
| widest | 24 | ok |  |

### shell/controls/WSlider.qml (5)

| function | line | mark | note |
|---|---|---|---|
| set | 89 | ok |  |
| onPressed | 90 | ok |  |
| onPositionChanged | 91 | ok |  |
| Keys.onLeftPressed | 94 | ok |  |
| Keys.onRightPressed | 95 | ok |  |

### shell/controls/WStepper.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/controls/WSwitch.qml (7)

| function | line | mark | note |
|---|---|---|---|
| wake | 38 | ok |  |
| onTriggered | 48 | ok |  |
| mix | 70 | ok |  |
| onPressed | 132 | ok |  |
| onPositionChanged | 133 | ok |  |
| onReleased | 138 | ok |  |
| onCanceled | 143 | ok |  |

### shell/lib/BatteryLog.js (5)

| function | line | mark | note |
|---|---|---|---|
| add | 6 | ok |  |
| merge | 13 | ok |  |
| levels | 19 | ok |  |
| usage | 30 | ok |  |
| lastCharge | 39 | ok |  |

### shell/lib/Calc.js (18)

| function | line | mark | note |
|---|---|---|---|
| factorial | 4 | ok |  |
| evaluate | 13 | fixed | 2e+5 read as 2x(e)+5 |
| peek | 16 | ok |  |
| take | 17 | ok |  |
| rad | 18 | ok |  |
| trig | 19 | ok |  |
| sum | 24 | ok |  |
| product | 36 | ok |  |
| unary | 46 | ok |  |
| power | 51 | ok |  |
| postfix | 55 | ok |  |
| atom | 63 | ok |  |
| format | 79 | ok |  |
| negate | 87 | ok |  |
| show | 97 | ok |  |
| read | 98 | ok |  |
| operate | 99 | ok |  |
| convert | 128 | ok |  |

### shell/lib/Dates.js (25)

| function | line | mark | note |
|---|---|---|---|
| pad | 5 | ok |  |
| key | 6 | ok |  |
| date | 8 | ok |  |
| valid | 10 | ok |  |
| addDays | 11 | ok |  |
| between | 12 | ok |  |
| addMonths | 14 | ok |  |
| next | 21 | ok |  |
| nextDue | 31 | ok |  |
| startOf | 37 | ok |  |
| begins | 46 | ok |  |
| occurs | 56 | fixed | first day of a repeat could not be deleted |
| time | 61 | ok |  |
| parse | 67 | ok |  |
| words | 92 | ok |  |
| unfold | 98 | ok |  |
| unescape | 99 | ok |  |
| escape | 100 | ok |  |
| stamp | 101 | ok |  |
| fromIcs | 108 | fixed | EXDATE ignored |
| upcoming | 134 | ok |  |
| when | 145 | ok |  |
| toIcs | 148 | fixed | deleted days came back after export |
| day | 150 | ok |  |
| tick | 168 | fixed | Ticking a repeating reminder in a widget or the Island ended the series |

### shell/lib/Formula.js (51)

| function | line | mark | note |
|---|---|---|---|
| Fail | 6 | ok |  |
| colIndex | 8 | ok |  |
| tokens | 10 | ok |  |
| isError | 23 | ok |  |
| num | 25 | fixed | errors in cells were lost in totals |
| flat | 34 | ok |  |
| numbers | 37 | fixed | same |
| rounded | 43 | ok |  |
| SUM | 50 | ok |  |
| AVERAGE | 51 | ok |  |
| MIN | 52 | ok |  |
| MAX | 53 | ok |  |
| COUNT | 54 | ok |  |
| COUNTA | 55 | ok |  |
| MEDIAN | 56 | ok |  |
| PRODUCT | 57 | ok |  |
| ROUND | 58 | ok |  |
| ROUNDUP | 59 | ok |  |
| ROUNDDOWN | 60 | ok |  |
| ABS | 61 | ok |  |
| INT | 62 | ok |  |
| SQRT | 63 | ok |  |
| MOD | 64 | ok |  |
| POWER | 65 | ok |  |
| PI | 66 | ok |  |
| IF | 67 | ok |  |
| AND | 68 | ok |  |
| OR | 69 | ok |  |
| NOT | 70 | ok |  |
| CONCAT | 71 | ok |  |
| CONCATENATE | 72 | ok |  |
| LEN | 73 | ok |  |
| UPPER | 74 | ok |  |
| LOWER | 75 | ok |  |
| TRIM | 76 | ok |  |
| LEFT | 77 | ok |  |
| RIGHT | 78 | ok |  |
| SUMIF | 79 | ok |  |
| COUNTIF | 80 | ok |  |
| TODAY | 81 | ok |  |
| matcher | 84 | ok |  |
| compare | 88 | ok |  |
| evaluate | 95 | fixed | huge ranges froze Sheets |
| primary | 100 | ok |  |
| percent | 131 | ok |  |
| power | 132 | ok |  |
| term | 133 | ok |  |
| sum | 134 | ok |  |
| join | 135 | ok |  |
| comparison | 136 | ok |  |
| show | 146 | ok |  |

### shell/lib/IslandLines.js (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/lib/IslandPages.js (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/lib/Keys.js (3)

| function | line | mark | note |
|---|---|---|---|
| text | 11 | ok |  |
| number | 27 | ok |  |
| fits | 32 | ok |  |

### shell/lib/Lyrics.js (1)

| function | line | mark | note |
|---|---|---|---|
| parse | 4 | ok |  |

### shell/lib/Paths.js (4)

| function | line | mark | note |
|---|---|---|---|
| url | 5 | ok |  |
| folder | 8 | ok |  |
| fromXbel | 12 | ok |  |
| webAddress | 18 | ok |  |

### shell/lib/Round.js (6)

| function | line | mark | note |
|---|---|---|---|
| parse | 11 | ok |  |
| f | 49 | ok |  |
| write | 51 | ok |  |
| from | 58 | ok |  |
| corner | 60 | ok |  |
| path | 83 | ok |  |

### shell/lib/ScreenTime.js (6)

| function | line | mark | note |
|---|---|---|---|
| key | 4 | ok |  |
| add | 6 | ok |  |
| seconds | 17 | ok |  |
| total | 18 | ok |  |
| apps | 19 | ok |  |
| text | 23 | ok |  |

### shell/lib/SettingsPages.js (9)

| function | line | mark | note |
|---|---|---|---|
| entry | 641 | ok |  |
| face | 642 | ok |  |
| page | 647 | ok |  |
| title | 648 | ok |  |
| parentOf | 654 | ok |  |
| rootOf | 658 | ok |  |
| path | 660 | ok |  |
| search | 662 | ok |  |
| hit | 665 | ok |  |

### shell/lib/SiriLocal.js (9)

| function | line | mark | note |
|---|---|---|---|
| num | 8 | ok |  |
| digits | 13 | ok |  |
| duration | 19 | fixed | twenty five minutes set five minutes |
| words | 32 | ok |  |
| said | 40 | ok |  |
| level | 42 | fixed | down by 20 percent set 20 percent |
| onOff | 54 | ok |  |
| handle | 57 | fixed | reminders and notes were lower-cased |
| kept | 62 | ok |  |

### shell/lib/Sums.js (8)

| function | line | mark | note |
|---|---|---|---|
| answer | 4 | ok |  |
| skip | 7 | ok |  |
| take | 8 | ok |  |
| atom | 9 | ok |  |
| after | 21 | ok |  |
| power | 22 | ok |  |
| part | 23 | ok |  |
| sum | 24 | ok |  |

### shell/lib/Sun.js (6)

| function | line | mark | note |
|---|---|---|---|
| find | 22 | ok |  |
| place | 32 | ok |  |
| dayOfYear | 36 | ok |  |
| times | 39 | ok |  |
| part | 52 | ok |  |
| clock | 70 | ok |  |

### shell/lib/Tags.js (1)

| function | line | mark | note |
|---|---|---|---|
| of | 3 | ok |  |

### shell/lib/Term.js (23)

| function | line | mark | note |
|---|---|---|---|
| Term | 5 | ok |  |
| line | 31 | ok |  |
| blank | 32 | ok |  |
| styleId | 34 | ok |  |
| resize | 41 | fixed | shrinking the window scrolled the prompt out of view |
| fit | 43 | ok |  |
| scrollUp | 65 | ok |  |
| scrollDown | 72 | ok |  |
| newline | 73 | ok |  |
| eraseIn | 74 | ok |  |
| clearBuffer | 75 | ok |  |
| put | 77 | ok |  |
| write | 84 | ok |  |
| csi | 127 | fixed | private control codes (vim) turned on underline or moved the cursor |
| n | 130 | ok |  |
| clampY | 131 | ok |  |
| sgr | 185 | ok |  |
| colour | 219 | ok |  |
| total | 228 | ok |  |
| at | 229 | ok |  |
| text | 230 | ok |  |
| find | 240 | ok |  |
| create | 250 | ok |  |

### shell/lib/WebScripts.js (24)

| function | line | mark | note |
|---|---|---|---|
| __wf | 6 | ok |  |
| readerCss | 13 | ok |  |
| readerShow | 27 | ok |  |
| readerStyle | 44 | ok |  |
| lum | 50 | ok |  |
| sel | 61 | ok |  |
| mv | 63 | ok |  |
| ck | 65 | ok |  |
| ky | 66 | ok |  |
| hideApply | 70 | ok |  |
| say | 83 | ok |  |
| shown | 84 | ok |  |
| passes | 85 | ok |  |
| nameFor | 86 | ok |  |
| report | 92 | ok |  |
| setField | 114 | ok |  |
| put | 114 | ok |  |
| loginFill | 116 | ok |  |
| shown | 118 | ok |  |
| strongFill | 127 | ok |  |
| contactFill | 132 | ok |  |
| trApply | 159 | ok |  |
| trTitle | 163 | ok |  |
| pipSeek | 187 | ok |  |

### shell/lib/Widgets.js (26)

| function | line | mark | note |
|---|---|---|---|
| info | 71 | ok |  |
| known | 72 | ok |  |
| name | 73 | ok |  |
| family | 74 | ok |  |
| w | 78 | ok |  |
| h | 79 | ok |  |
| pad | 84 | ok |  |
| mmss | 85 | ok |  |
| span | 90 | ok |  |
| speed | 91 | ok |  |
| gb | 92 | ok |  |
| clock | 93 | ok |  |
| ampm | 97 | ok |  |
| daysBetween | 101 | ok |  |
| localDay | 103 | ok |  |
| newRow | 106 | ok |  |
| dayKey | 113 | ok |  |
| condition | 116 | ok |  |
| skyKind | 120 | ok |  |
| skyColors | 124 | ok |  |
| evaluate | 157 | ok |  |
| peek | 162 | ok |  |
| num | 163 | ok |  |
| term | 169 | ok |  |
| sum | 170 | ok |  |
| webBookmarks | 184 | ok |  |

### shell/settings/PageAbout.qml (1)

| function | line | mark | note |
|---|---|---|---|
| since | 14 | ok |  |

### shell/settings/PageAddress.qml (3)

| function | line | mark | note |
|---|---|---|---|
| fill | 17 | ok |  |
| onToggled | 31 | ok |  |
| onToggled | 48 | ok |  |

### shell/settings/PageAdvanced.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/settings/PageAndroid.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/settings/PageAppearance.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 45 | ok |  |

### shell/settings/PageBackup.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/settings/PageBarOrder.qml (1)

| function | line | mark | note |
|---|---|---|---|
| move | 19 | ok |  |

### shell/settings/PageBattery.qml (4)

| function | line | mark | note |
|---|---|---|---|
| span | 19 | ok |  |
| samples | 56 | ok |  |
| edges | 62 | ok |  |
| stamp | 71 | ok |  |

### shell/settings/PageBluetooth.qml (3)

| function | line | mark | note |
|---|---|---|---|
| onToggled | 23 | ok |  |
| onClicked | 40 | ok |  |
| onClicked | 53 | ok |  |

### shell/settings/PageCapture.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/settings/PageDetails.qml (2)

| function | line | mark | note |
|---|---|---|---|
| onStreamFinished | 15 | ok |  |
| site | 18 | ok |  |

### shell/settings/PageDisplays.qml (2)

| function | line | mark | note |
|---|---|---|---|
| set | 17 | ok |  |
| onMoved | 61 | fixed | the brightness slider did not follow the brightness keys |

### shell/settings/PageDock.qml (1)

| function | line | mark | note |
|---|---|---|---|
| addSite | 14 | ok |  |

### shell/settings/PageFocus.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/settings/PageGames.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/settings/PageHotspot.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onToggled | 20 | ok |  |

### shell/settings/PageIcons.qml (2)

| function | line | mark | note |
|---|---|---|---|
| run | 16 | ok |  |
| onStreamFinished | 24 | ok |  |

### shell/settings/PageLayouts.qml (4)

| function | line | mark | note |
|---|---|---|---|
| names | 15 | ok |  |
| onStreamFinished | 16 | ok |  |
| put | 17 | ok |  |
| onClicked | 29 | ok |  |

### shell/settings/PageLock.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/settings/PageLogin.qml (1)

| function | line | mark | note |
|---|---|---|---|
| sync | 16 | ok |  |

### shell/settings/PageMac.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onToggled | 17 | ok |  |

### shell/settings/PageNetwork.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/settings/PageNotifications.qml (2)

| function | line | mark | note |
|---|---|---|---|
| change | 15 | ok |  |
| onClicked | 20 | ok |  |

### shell/settings/PagePassword.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 22 | ok |  |

### shell/settings/PagePrinters.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/settings/PageSaver.qml (5)

| function | line | mark | note |
|---|---|---|---|
| onToggled | 26 | ok |  |
| onPicked | 36 | ok |  |
| onLoaded | 74 | ok |  |
| onClicked | 76 | ok |  |
| onLoaded | 137 | ok |  |

### shell/settings/PageShortcuts.qml (2)

| function | line | mark | note |
|---|---|---|---|
| onStreamFinished | 23 | ok |  |
| onPicked | 42 | ok |  |

### shell/settings/PageSound.qml (7)

| function | line | mark | note |
|---|---|---|---|
| onMoved | 21 | ok |  |
| onToggled | 23 | ok |  |
| setBalance | 29 | ok |  |
| onMoved | 72 | ok |  |
| onToggled | 73 | ok |  |
| onPicked | 82 | ok |  |
| hear | 88 | ok |  |

### shell/settings/PageStartup.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/settings/PageStorage.qml (2)

| function | line | mark | note |
|---|---|---|---|
| human | 18 | ok |  |
| onConfirmed | 53 | ok |  |

### shell/settings/PageTime.qml (6)

| function | line | mark | note |
|---|---|---|---|
| date | 18 | ok |  |
| last7 | 20 | ok |  |
| used | 22 | ok |  |
| limit | 29 | ok |  |
| onLoaded | 34 | ok |  |
| onPicked | 49 | ok |  |

### shell/settings/PageUpdate.qml (2)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 26 | ok |  |
| onTriggered | 30 | ok |  |

### shell/settings/PageUsage.qml (1)

| function | line | mark | note |
|---|---|---|---|
| human | 14 | ok |  |

### shell/settings/PageUsers.qml (4)

| function | line | mark | note |
|---|---|---|---|
| setFace | 17 | ok |  |
| onTriggered | 26 | ok |  |
| soon | 27 | ok |  |
| onStreamFinished | 78 | ok |  |

### shell/settings/PageVpn.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/settings/PageWallpaper.qml (33)

| function | line | mark | note |
|---|---|---|---|
| Component.onCompleted | 17 | ok |  |
| isSelected | 22 | ok |  |
| stateOf | 30 | ok |  |
| percentOf | 36 | ok |  |
| picturesOf | 40 | ok |  |
| press | 47 | ok |  |
| menuFor | 63 | ok |  |
| onPicked | 86 | ok |  |
| firstError | 94 | ok |  |
| megabytes | 101 | ok |  |
| missingRows | 102 | ok |  |
| onClicked | 130 | ok |  |
| onClicked | 136 | ok |  |
| asItems | 180 | ok |  |
| categories | 181 | ok |  |
| open | 186 | ok |  |
| onClicked | 293 | ok |  |
| onDone | 308 | ok |  |
| onToggled | 344 | ok |  |
| onToggled | 384 | ok |  |
| onPicked | 388 | ok |  |
| onPicked | 395 | ok |  |
| onDone | 401 | ok |  |
| browse | 436 | ok |  |
| onStreamFinished | 440 | ok |  |
| onRead | 450 | ok |  |
| select | 457 | ok |  |
| onPicked | 472 | ok |  |
| size | 516 | ok |  |
| onToggled | 521 | ok |  |
| onPicked | 525 | ok |  |
| onPicked | 529 | ok |  |
| groups | 591 | ok |  |

### shell/settings/PageWeather.qml (3)

| function | line | mark | note |
|---|---|---|---|
| name | 15 | ok |  |
| onStreamFinished | 19 | ok |  |
| onPicked | 48 | ok |  |

### shell/settings/PageWifi.qml (4)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 44 | ok |  |
| onClicked | 56 | ok |  |
| onClicked | 72 | ok |  |
| onClicked | 73 | ok |  |

### shell/settings/PageWindows.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/settings/SetAsk.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 16 | ok |  |

### shell/settings/SetBars.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/settings/SetBits.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/settings/SetData.qml (5)

| function | line | mark | note |
|---|---|---|---|
| reload | 18 | ok |  |
| onStreamFinished | 25 | ok |  |
| act | 30 | ok |  |
| onStarted | 40 | ok |  |
| onStreamFinished | 42 | ok |  |

### shell/settings/SetError.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/settings/SetGroup.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/settings/SetHeader.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/settings/SetNote.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/settings/SetPage.qml (2)

| function | line | mark | note |
|---|---|---|---|
| show | 18 | ok |  |
| onTriggered | 26 | ok |  |

### shell/settings/SetResults.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/settings/SetRow.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/settings/SetRows.qml (9)

| function | line | mark | note |
|---|---|---|---|
| sysKeys | 21 | ok |  |
| dynKeys | 22 | ok |  |
| val | 23 | ok |  |
| put | 27 | ok |  |
| allowed | 32 | ok |  |
| onStreamFinished | 40 | ok |  |
| onStreamFinished | 46 | ok |  |
| onMoved | 102 | ok |  |
| onClicked | 108 | ok |  |

### shell/settings/SetTile.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/settings/SetUi.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/shell.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/widgets/Bar.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/widgets/Clocks.qml (14)

| function | line | mark | note |
|---|---|---|---|
| digits | 13 | ok |  |
| clockNow | 14 | ok |  |
| dateLine | 15 | ok |  |
| cellW | 16 | ok |  |
| lineW | 17 | ok |  |
| onClicked | 76 | ok |  |
| onChChanged | 166 | ok |  |
| onChChanged | 228 | ok |  |
| onSecsChanged | 256 | ok |  |
| hue | 271 | ok |  |
| onClicked | 351 | ok |  |
| toggle | 360 | ok |  |
| reset | 361 | ok |  |
| onClicked | 425 | ok |  |

### shell/widgets/Empty.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/widgets/Expanded.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onOpenChanged | 29 | ok |  |

### shell/widgets/Extras.qml (6)

| function | line | mark | note |
|---|---|---|---|
| mins | 15 | ok |  |
| hm | 20 | ok |  |
| moonAge | 46 | ok |  |
| moonName | 48 | ok |  |
| moonPath | 49 | ok |  |
| target | 68 | ok |  |

### shell/widgets/Face.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onLoaded | 22 | ok |  |

### shell/widgets/Family.qml (2)

| function | line | mark | note |
|---|---|---|---|
| save | 16 | ok |  |
| close | 17 | ok |  |

### shell/widgets/Field.qml (2)

| function | line | mark | note |
|---|---|---|---|
| take | 14 | ok |  |
| onAccepted | 23 | ok |  |

### shell/widgets/Gallery.qml (11)

| function | line | mark | note |
|---|---|---|---|
| shownTypes | 19 | ok |  |
| rows | 24 | ok |  |
| onOpenChanged | 46 | ok |  |
| onTextChanged | 83 | ok |  |
| Keys.onEscapePressed | 84 | ok |  |
| onPressed | 145 | ok |  |
| onPositionChanged | 146 | ok |  |
| onReleased | 152 | ok |  |
| onClicked | 177 | ok |  |
| onClicked | 181 | ok |  |
| step | 184 | ok |  |

### shell/widgets/Graph.qml (2)

| function | line | mark | note |
|---|---|---|---|
| peak | 10 | ok |  |
| line | 11 | ok |  |

### shell/widgets/Head.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/widgets/Hit.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/widgets/Info.qml (5)

| function | line | mark | note |
|---|---|---|---|
| site | 11 | ok |  |
| tintOf | 12 | ok |  |
| onClicked | 49 | ok |  |
| onClicked | 56 | ok |  |
| onAccepted | 64 | ok |  |

### shell/widgets/Lists.qml (12)

| function | line | mark | note |
|---|---|---|---|
| addRow | 22 | fixed | a place or title with a comma was cut off at the comma |
| dropRow | 26 | ok |  |
| swapRow | 27 | ok |  |
| act | 28 | ok |  |
| initials | 34 | ok |  |
| sub | 35 | ok |  |
| marks | 87 | ok |  |
| mark | 88 | ok |  |
| bookName | 89 | ok |  |
| tintOf | 103 | ok |  |
| onAccepted | 127 | ok |  |
| have | 132 | ok |  |

### shell/widgets/Media.qml (7)

| function | line | mark | note |
|---|---|---|---|
| toggle | 21 | ok |  |
| next | 22 | ok |  |
| prev | 23 | ok |  |
| skip | 24 | ok |  |
| onNowChanged | 112 | ok |  |
| onAccepted | 135 | ok |  |
| onClicked | 136 | ok |  |

### shell/widgets/Online.qml (6)

| function | line | mark | note |
|---|---|---|---|
| pct | 16 | ok |  |
| hue | 17 | ok |  |
| go | 18 | ok |  |
| onClicked | 129 | ok |  |
| onClicked | 144 | ok |  |
| onAccepted | 173 | ok |  |

### shell/widgets/Pad.qml (2)

| function | line | mark | note |
|---|---|---|---|
| take | 16 | ok |  |
| follow | 17 | ok |  |

### shell/widgets/Para.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/widgets/Pill.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/widgets/Plan.qml (11)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 99 | ok |  |
| onClicked | 186 | ok |  |
| onClicked | 242 | ok |  |
| onClicked | 249 | ok |  |
| onAccepted | 257 | ok |  |
| Component.onCompleted | 278 | ok |  |
| onTyped | 281 | ok |  |
| journalBody | 298 | ok |  |
| journalWrite | 299 | ok |  |
| Component.onCompleted | 332 | ok |  |
| onClicked | 344 | ok |  |

### shell/widgets/Ring.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/widgets/Sky.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/widgets/SkyFill.qml (1)

| function | line | mark | note |
|---|---|---|---|
| near | 11 | ok |  |

### shell/widgets/System.qml (3)

| function | line | mark | note |
|---|---|---|---|
| level | 12 | ok |  |
| load | 14 | ok |  |
| onClicked | 160 | ok |  |

### shell/widgets/T.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/widgets/Tile.qml (7)

| function | line | mark | note |
|---|---|---|---|
| removeNow | 48 | ok |  |
| onCardChanged | 96 | ok |  |
| onPressed | 154 | ok |  |
| onPositionChanged | 155 | ok |  |
| onReleased | 164 | ok |  |
| onWheel | 170 | ok |  |
| open | 180 | ok |  |

### shell/widgets/Tools.qml (9)

| function | line | mark | note |
|---|---|---|---|
| shown | 41 | ok |  |
| press | 42 | ok |  |
| Keys.onPressed | 97 | ok |  |
| Component.onCompleted | 130 | ok |  |
| onClicked | 135 | ok |  |
| onTriggered | 147 | ok |  |
| fileName | 247 | ok |  |
| fileKind | 248 | ok |  |
| onClicked | 255 | ok |  |

### shell/widgets/Usage.qml (2)

| function | line | mark | note |
|---|---|---|---|
| time | 12 | ok |  |
| week | 76 | ok |  |

### shell/widgets/Weather.qml (5)

| function | line | mark | note |
|---|---|---|---|
| temp | 13 | ok |  |
| hourWord | 14 | ok |  |
| dayWord | 15 | fixed | showed the day before as the day name west of London |
| clockOf | 18 | ok |  |
| onClicked | 121 | ok |  |

### tests/js/calc.test.js (1)

| function | line | mark | note |
|---|---|---|---|
| value | 4 | unchecked |  |

### tests/js/dates.test.js (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### tests/js/formula.test.js (2)

| function | line | mark | note |
|---|---|---|---|
| grid | 4 | unchecked |  |
| run | 5 | unchecked |  |

### tests/js/load.js (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### tests/js/paths.test.js (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### tests/js/siri.test.js (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### tests/js/tags.test.js (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### tests/js/term.test.js (1)

| function | line | mark | note |
|---|---|---|---|
| rows | 3 | unchecked |  |

### tests/js/widgets.test.js (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### tests/py/test_app.py (3)

| function | line | mark | note |
|---|---|---|---|
| launch | 13 | unchecked |  |
| test_new_document_starts_an_empty_window | 21 | unchecked |  |
| test_plain_launch_keeps_the_running_copy | 24 | unchecked |  |

### tests/py/test_fileop.py (7)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| setUp | 12 | unchecked |  |
| tearDown | 16 | unchecked |  |
| run_tool | 19 | unchecked |  |
| test_items_from_different_folders | 22 | unchecked |  |
| test_name_that_starts_with_a_dash | 31 | unchecked |  |
| test_the_record_of_a_deleted_item_goes_too | 44 | unchecked |  |

### tests/py/test_helpers.py (17)

| function | line | mark | note |
|---|---|---|---|
| load | 14 | unchecked |  |
| test_a_deleted_first_day_does_not_alert | 23 | unchecked |  |
| test_ringing_does_not_hold_up_what_is_due_next | 27 | unchecked |  |
| test_trim_leaves_a_file_it_cannot_read | 41 | unchecked |  |
| test_convert_keeps_transparency | 50 | unchecked |  |
| set_host | 62 | unchecked |  |
| test_an_address_typed_with_http_and_a_port | 72 | unchecked |  |
| test_a_plain_name | 75 | unchecked |  |
| app | 80 | unchecked |  |
| module | 88 | unchecked |  |
| test_a_failed_reinstall_keeps_the_old_app | 94 | unchecked |  |
| test_a_name_cannot_add_lines_to_the_launcher | 106 | unchecked |  |
| test_a_download_cut_short_is_not_kept | 115 | unchecked |  |
| __exit__ | 122 | unchecked |  |
| test_a_download_cut_short_is_an_error | 134 | unchecked |  |
| __exit__ | 141 | unchecked |  |
| test_turning_it_on_twice_still_goes_back | 152 | unchecked |  |

### tests/py/test_sheet.py (9)

| function | line | mark | note |
|---|---|---|---|
| test_tsv_saved_as_csv_uses_commas | 13 | unchecked |  |
| tool | 21 | unchecked |  |
| cells | 26 | unchecked |  |
| with_sheet | 30 | unchecked |  |
| setUp | 46 | unchecked |  |
| tearDown | 51 | unchecked |  |
| test_save_as_over_another_file_replaces_it | 54 | unchecked |  |
| test_cells_sharing_a_formula_are_read_with_their_own | 59 | unchecked |  |
| test_replacing_the_first_cell_of_a_shared_formula_keeps_the_others | 63 | unchecked |  |

### tests/qml/appstore-ready.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onExited | 14 | ok |  |

### tests/qml/appstore.qml (5)

| function | line | mark | note |
|---|---|---|---|
| add | 10 | unchecked |  |
| check | 11 | unchecked |  |
| onTriggered | 15 | unchecked |  |
| onTriggered | 16 | unchecked |  |
| onTriggered | 17 | unchecked |  |

### tests/qml/paths.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onTriggered | 23 | unchecked |  |

### tests/qml/screentime-files.qml (2)

| function | line | mark | note |
|---|---|---|---|
| onExited | 13 | unchecked |  |
| onTriggered | 17 | unchecked |  |

### tests/qml/widgetdata-ready.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onExited | 12 | unchecked |  |

### tests/run.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### tools/decoration/decoration.cpp (5)

| function | line | mark | note |
|---|---|---|---|
| isDark | 42 | unchecked |  |
| glassPrefs | 53 | unchecked |  |
| makeShadow | 75 | unchecked |  |
| WacosButton::WacosButton | 303 | unchecked |  |
| WacosButton::paint | 309 | unchecked |  |

### tools/dev/appshot.sh (13)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| app | 37 | unchecked |  |
| shot | 38 | unchecked |  |
| ptr | 40 | unchecked |  |
| move | 41 | unchecked |  |
| click | 42 | unchecked |  |
| rclick | 43 | unchecked |  |
| dclick | 44 | unchecked |  |
| drag | 45 | unchecked |  |
| scroll | 46 | unchecked |  |
| key | 47 | unchecked |  |
| keys | 48 | unchecked |  |
| type | 49 | unchecked |  |

### tools/dev/bisect.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### tools/dev/fakeweather.py (3)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| log_message | 12 | unchecked |  |
| do_GET | 13 | unchecked |  |

### tools/dev/headless/do.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### tools/dev/headless/session.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### tools/dev/headless/up.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### tools/dev/headless/vp.c (3)

| function | line | mark | note |
|---|---|---|---|
| add | 11 | unchecked |  |
| rem | 15 | unchecked |  |
| main | 18 | unchecked |  |

### tools/dev/headless/x.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### tools/dev/inroot.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### tools/dev/kwin-shot.py (2)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| read | 13 | unchecked |  |

### tools/dev/native.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### tools/dev/qemu.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### tools/dev/shellsession.sh (4)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| inr | 20 | unchecked |  |
| copy | 21 | unchecked |  |
| shell | 22 | unchecked |  |

### tools/dev/vm.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### tools/dev/vmdisk.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### tools/dev/vmiso.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### tools/dev/vmopt.py (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### tools/dev/vmrun.py (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### tools/dev/vmsettest.sh (2)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| t | 4 | unchecked |  |

### tools/dev/vmshot.py (2)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| qmp | 5 | unchecked |  |

### tools/dev/vmsync.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### tools/dev/vptr.py (3)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| send | 11 | unchecked |  |
| string | 14 | unchecked |  |

### tools/dev/wacos-devsession (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### tools/dev/webinput/pointer.py (4)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| now | 25 | unchecked |  |
| move | 26 | unchecked |  |
| button | 27 | unchecked |  |

### tools/dev/webrun.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### tools/dev/websession.sh (2)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| inr | 17 | unchecked |  |

### tools/emoji.py (2)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| span | 5 | unchecked |  |

### tools/genie/genie.cpp (14)

| function | line | mark | note |
|---|---|---|---|
| plainId | 28 | unchecked |  |
| parseRect | 33 | unchecked |  |
| smooth | 43 | unchecked |  |
| GenieEffect::GenieEffect | 49 | unchecked |  |
| GenieEffect::supported | 66 | unchecked |  |
| GenieEffect::reconfigure | 71 | unchecked |  |
| GenieEffect::targetFor | 102 | unchecked |  |
| GenieEffect::prePaintScreen | 126 | unchecked |  |
| GenieEffect::prePaintWindow | 133 | unchecked |  |
| GenieEffect::apply | 143 | unchecked |  |
| GenieEffect::postPaintScreen | 180 | unchecked |  |
| GenieEffect::windowAdded | 196 | unchecked |  |
| GenieEffect::start | 203 | unchecked |  |
| GenieEffect::isActive | 231 | unchecked |  |

### tools/genie/genie.h (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### tools/genie/main.cpp (1)

| function | line | mark | note |
|---|---|---|---|
| KWIN_EFFECT_FACTORY_SUPPORTED | 9 | unchecked |  |

### tools/glass/blur.cpp (26)

| function | line | mark | note |
|---|---|---|---|
| Q_LOGGING_CATEGORY | 43 | unchecked |  |
| ensureResources | 45 | unchecked |  |
| colorTransformMatrix | 56 | unchecked |  |
| BlurEffect::BlurEffect | 84 | unchecked |  |
| BlurEffect::~BlurEffect | 167 | unchecked |  |
| BlurEffect::initBlurStrengthValues | 172 | unchecked |  |
| BlurEffect::reconfigure | 230 | unchecked |  |
| BlurEffect::updateBlurRegion | 252 | unchecked |  |
| BlurEffect::glassShapes | 326 | unchecked |  |
| BlurEffect::slotWindowAdded | 376 | unchecked |  |
| BlurEffect::slotWindowDeleted | 400 | unchecked |  |
| BlurEffect::slotViewRemoved | 412 | unchecked |  |
| BlurEffect::setupDecorationConnections | 423 | unchecked |  |
| BlurEffect::eventFilter | 434 | unchecked |  |
| BlurEffect::enabledByDefault | 448 | unchecked |  |
| BlurEffect::supported | 469 | unchecked |  |
| BlurEffect::decorationSupportsBlurBehind | 474 | unchecked |  |
| BlurEffect::decorationBlurRegion | 479 | unchecked |  |
| BlurEffect::blurRegion | 490 | unchecked |  |
| BlurEffect::prePaintScreen | 516 | unchecked |  |
| BlurEffect::shouldBlur | 523 | unchecked |  |
| BlurEffect::drawWindow | 543 | unchecked |  |
| BlurEffect::ensureNoiseTexture | 551 | unchecked |  |
| BlurEffect::blur | 587 | unchecked |  |
| BlurEffect::isActive | 972 | unchecked |  |
| BlurEffect::blocksDirectScanout | 977 | unchecked |  |

### tools/glass/blur.h (1)

| function | line | mark | note |
|---|---|---|---|
| BlurEffect::provides | 190 | unchecked |  |

### tools/glass/main.cpp (1)

| function | line | mark | note |
|---|---|---|---|
| KWIN_EFFECT_FACTORY_SUPPORTED_ENABLED | 9 | unchecked |  |

### tools/icons/boot.py (3)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| vee | 15 | unchecked |  |
| pill | 30 | unchecked |  |

### tools/icons/cursors.py (22)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| __init__ | 23 | unchecked |  |
| poly | 28 | unchecked |  |
| line | 31 | unchecked |  |
| rrect | 38 | unchecked |  |
| disc | 41 | unchecked |  |
| ring | 44 | unchecked |  |
| rot | 48 | unchecked |  |
| arrow | 56 | unchecked |  |
| two_way | 59 | unchecked |  |
| bar | 67 | unchecked |  |
| hand | 71 | unchecked |  |
| ibeam | 80 | unchecked |  |
| seams | 86 | unchecked |  |
| draw | 88 | unchecked |  |
| cross | 100 | unchecked |  |
| badge | 105 | unchecked |  |
| spinner | 130 | unchecked |  |
| soften | 155 | unchecked |  |
| render | 160 | unchecked |  |
| xcursor | 182 | unchecked |  |
| main | 232 | unchecked |  |

### tools/icons/gen.py (17)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| squircle | 19 | unchecked |  |
| rect | 28 | unchecked |  |
| circle | 32 | unchecked |  |
| poly | 36 | unchecked |  |
| line | 43 | unchecked |  |
| icon | 49 | unchecked |  |
| lift | 72 | unchecked |  |
| glint | 78 | unchecked |  |
| path | 85 | unchecked |  |
| text | 89 | unchecked |  |
| fade | 94 | unchecked |  |
| two | 99 | unchecked |  |
| band | 103 | unchecked |  |
| cog | 133 | unchecked |  |
| ring | 142 | unchecked |  |
| main | 346 | unchecked |  |

### tools/notesdoc/notedoc.cpp (42)

| function | line | mark | note |
|---|---|---|---|
| restyle | 40 | ok |  |
| flagsOf | 48 | ok |  |
| tableFormat | 62 | ok |  |
| paras | 78 | ok |  |
| NoteDoc::NoteDoc | 94 | ok |  |
| NoteDoc::setDocument | 96 | ok |  |
| NoteDoc::setCursor | 106 | ok |  |
| NoteDoc::selection | 114 | ok |  |
| NoteDoc::applyBlock | 124 | ok |  |
| NoteDoc::forBlocks | 154 | ok |  |
| NoteDoc::insertObject | 167 | ok |  |
| NoteDoc::makeChip | 177 | ok |  |
| NoteDoc::load | 208 | ok |  |
| NoteDoc::text | 273 | ok |  |
| NoteDoc::format | 286 | ok |  |
| NoteDoc::parse | 330 | ok |  |
| NoteDoc::blocks | 372 | ok |  |
| NoteDoc::isOn | 393 | ok |  |
| NoteDoc::command | 419 | ok |  |
| NoteDoc::markColors | 466 | ok |  |
| NoteDoc::enter | 473 | ok |  |
| NoteDoc::backspace | 514 | ok |  |
| NoteDoc::tab | 537 | ok |  |
| NoteDoc::toggleCheck | 563 | ok |  |
| NoteDoc::changed | 574 | ok |  |
| NoteDoc::relink | 615 | ok |  |
| NoteDoc::linkAt | 649 | ok |  |
| NoteDoc::tableCommand | 669 | ok |  |
| NoteDoc::place | 735 | ok |  |
| NoteDoc::attach | 761 | ok |  |
| NoteDoc::paste | 775 | ok |  |
| NoteDoc::objectAt | 795 | ok |  |
| NoteDoc::discard | 804 | ok |  |
| NoteDoc::refresh | 818 | ok |  |
| NoteDoc::toPlain | 852 | ok |  |
| NoteDoc::toMarkdown | 883 | ok |  |
| NoteDoc::toHtml | 951 | ok |  |
| NoteDoc::title | 1011 | ok |  |
| NoteDoc::links | 1020 | ok |  |
| NoteDoc::savePdf | 1033 | ok |  |
| NoteDoc::saveText | 1047 | ok |  |
| NoteDoc::takeInbox | 1058 | ok |  |

### tools/notesdoc/notedoc.h (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### tools/update/apply.sh (2)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| hide | 23 | unchecked |  |

### tools/update/mkupdate.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### tools/update/test-ssh.sh (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### tools/wallpapers/catalog.py (3)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| preview | 22 | unchecked |  |
| main | 36 | unchecked |  |

### tools/wallpapers/gen.py (8)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| rgb | 20 | unchecked |  |
| smooth | 24 | unchecked |  |
| save | 29 | unchecked |  |
| field | 35 | unchecked |  |
| ridge | 52 | unchecked |  |
| hills | 63 | unchecked |  |
| main | 128 | unchecked |  |

### tools/webengine/shim.cpp (3)

| function | line | mark | note |
|---|---|---|---|
| siteOf | 20 | unchecked |  |
| _ZN12QApplicationC1ERiPPci | 154 | unchecked |  |
| _ZN15QGuiApplicationC1ERiPPci | 159 | unchecked |  |

### web/js/apps.js (43)

| function | line | mark | note |
|---|---|---|---|
| app | 4 | unchecked |  |
| isInstalled | 5 | unchecked |  |
| allApps | 6 | unchecked |  |
| install | 8 | unchecked |  |
| askInstall | 14 | unchecked |  |
| trashFile | 34 | unchecked |  |
| fileLook | 35 | unchecked |  |
| openFile | 43 | unchecked |  |
| folder | 54 | unchecked |  |
| go | 55 | unchecked |  |
| opener | 56 | unchecked |  |
| draw | 57 | unchecked |  |
| toTrash | 63 | unchecked |  |
| putBack | 64 | unchecked |  |
| ctx | 65 | unchecked |  |
| open | 69 | unchecked |  |
| done | 88 | unchecked |  |
| filter | 114 | unchecked |  |
| changed | 115 | unchecked |  |
| draw | 116 | unchecked |  |
| card | 118 | unchecked |  |
| drawMain | 124 | unchecked |  |
| add | 127 | unchecked |  |
| grid | 145 | unchecked |  |
| show | 147 | unchecked |  |
| load | 173 | unchecked |  |
| draw | 186 | unchecked |  |
| evaluate | 204 | unchecked |  |
| show | 205 | unchecked |  |
| press | 210 | unchecked |  |
| draw | 226 | unchecked |  |
| print | 240 | unchecked |  |
| dark | 247 | unchecked |  |
| light | 248 | unchecked |  |
| drawTabs | 272 | unchecked |  |
| draw | 274 | unchecked |  |
| card | 281 | unchecked |  |
| slow | 290 | unchecked |  |
| draw | 301 | unchecked |  |
| apply | 328 | unchecked |  |
| ctl | 329 | unchecked |  |
| send | 337 | unchecked |  |
| pos | 346 | unchecked |  |

### web/js/core.js (24)

| function | line | mark | note |
|---|---|---|---|
| h | 5 | unchecked |  |
| put | 21 | unchecked |  |
| ic | 22 | unchecked |  |
| tagFor | 23 | unchecked |  |
| save | 61 | unchecked |  |
| on | 65 | unchecked |  |
| emit | 66 | unchecked |  |
| off | 67 | unchecked |  |
| scope | 69 | unchecked |  |
| isDark | 74 | unchecked |  |
| applyLook | 75 | unchecked |  |
| fmtClock | 97 | unchecked |  |
| layerStatus | 122 | unchecked |  |
| wakeLayer | 127 | unchecked |  |
| layerIdleCheck | 133 | unchecked |  |
| memoryUsed | 144 | unchecked |  |
| fmtMem | 150 | unchecked |  |
| notify | 155 | unchecked |  |
| gone | 164 | unchecked |  |
| dialog | 175 | unchecked |  |
| close | 176 | unchecked |  |
| range | 191 | unchecked |  |
| fill | 193 | unchecked |  |
| toggle | 197 | unchecked |  |

### web/js/extras.js (31)

| function | line | mark | note |
|---|---|---|---|
| stamp | 4 | unchecked |  |
| wait | 5 | unchecked |  |
| sheetText | 10 | unchecked |  |
| snap | 15 | unchecked |  |
| crop | 36 | unchecked |  |
| keep | 41 | unchecked |  |
| shot | 54 | unchecked |  |
| pickArea | 68 | unchecked |  |
| end | 73 | unchecked |  |
| key | 74 | unchecked |  |
| record | 83 | unchecked |  |
| closeBar | 107 | unchecked |  |
| shotBar | 108 | unchecked |  |
| b | 110 | unchecked |  |
| dictating | 122 | unchecked |  |
| stopDictation | 123 | unchecked |  |
| dictate | 124 | unchecked |  |
| put2 | 140 | unchecked |  |
| phoneSample | 153 | unchecked |  |
| phoneLoop | 160 | unchecked |  |
| pair | 164 | unchecked |  |
| unpair | 170 | unchecked |  |
| standBy | 176 | unchecked |  |
| exit | 181 | unchecked |  |
| go | 182 | unchecked |  |
| key | 183 | unchecked |  |
| hm | 187 | unchecked |  |
| draw | 188 | unchecked |  |
| u | 198 | unchecked |  |
| u | 202 | unchecked |  |
| strip | 205 | unchecked |  |

### web/js/glass.js (8)

| function | line | mark | note |
|---|---|---|---|
| lensMap | 18 | unchecked |  |
| el | 37 | unchecked |  |
| filterFor | 38 | unchecked |  |
| fit | 56 | unchecked |  |
| flush | 67 | unchecked |  |
| watch | 68 | unchecked |  |
| scan | 69 | unchecked |  |
| start | 70 | unchecked |  |

### web/js/icons.js (2)

| function | line | mark | note |
|---|---|---|---|
| svg | 87 | unchecked |  |
| artIcon | 128 | unchecked |  |

### web/js/settings.js (19)

| function | line | mark | note |
|---|---|---|---|
| pref | 12 | unchecked |  |
| setPref | 13 | unchecked |  |
| goto | 23 | unchecked |  |
| row | 26 | unchecked |  |
| group | 27 | unchecked |  |
| sec | 28 | unchecked |  |
| tog | 29 | unchecked |  |
| real | 30 | unchecked |  |
| val | 31 | unchecked |  |
| pick | 32 | unchecked |  |
| slide | 33 | unchecked |  |
| seg | 34 | unchecked |  |
| set | 35 | unchecked |  |
| note | 36 | unchecked |  |
| dev | 37 | unchecked |  |
| drawSide | 105 | unchecked |  |
| draw | 112 | unchecked |  |
| nav | 114 | unchecked |  |
| relook | 119 | unchecked |  |

### web/js/shell.js (108)

| function | line | mark | note |
|---|---|---|---|
| closePop | 8 | unchecked |  |
| showPop | 9 | unchecked |  |
| settings | 11 | unchecked |  |
| time | 12 | unchecked |  |
| boot | 15 | unchecked |  |
| lock | 23 | unchecked |  |
| tick | 28 | unchecked |  |
| unlock | 30 | unchecked |  |
| shutDown | 42 | unchecked |  |
| menuEl | 49 | unchecked |  |
| place | 52 | unchecked |  |
| menu | 57 | unchecked |  |
| menuAt | 58 | unchecked |  |
| menuItems | 59 | unchecked |  |
| drawMenuBar | 74 | unchecked |  |
| mb | 76 | unchecked |  |
| pb | 77 | unchecked |  |
| stat | 78 | unchecked |  |
| fitBar | 99 | unchecked |  |
| over | 103 | unchecked |  |
| tickBar | 106 | unchecked |  |
| set | 107 | unchecked |  |
| panel | 114 | unchecked |  |
| head | 119 | unchecked |  |
| lab | 120 | unchecked |  |
| link | 121 | unchecked |  |
| pick | 122 | unchecked |  |
| listPanel | 123 | unchecked |  |
| draw | 125 | unchecked |  |
| wifiPanel | 134 | unchecked |  |
| btPanel | 135 | unchecked |  |
| soundPanel | 136 | unchecked |  |
| draw | 138 | unchecked |  |
| batteryPanel | 143 | unchecked |  |
| draw | 145 | unchecked |  |
| weatherPanel | 150 | unchecked |  |
| monthGrid | 155 | unchecked |  |
| calendarPanel | 162 | unchecked |  |
| noteCenter | 168 | unchecked |  |
| draw | 170 | unchecked |  |
| noteRow | 174 | unchecked |  |
| drawIsland | 182 | unchecked |  |
| badge | 187 | unchecked |  |
| playerBox | 193 | unchecked |  |
| upd | 196 | unchecked |  |
| assistant | 202 | unchecked |  |
| openIsland | 214 | unchecked |  |
| tick | 220 | unchecked |  |
| draw | 221 | unchecked |  |
| tu | 226 | unchecked |  |
| stack | 249 | unchecked |  |
| open | 251 | unchecked |  |
| fid | 260 | unchecked |  |
| newFolder | 261 | unchecked |  |
| intoFolder | 269 | unchecked |  |
| outOfFolder | 274 | unchecked |  |
| ungroup | 278 | unchecked |  |
| tidyFolders | 282 | unchecked |  |
| folderPop | 283 | unchecked |  |
| oncontextmenu | 290 | unchecked |  |
| drawDock | 296 | unchecked |  |
| dragProps | 301 | unchecked |  |
| ondragstart | 302 | unchecked |  |
| ondragend | 303 | unchecked |  |
| folderBtn | 305 | unchecked |  |
| oncontextmenu | 307 | unchecked |  |
| btn | 310 | unchecked |  |
| fileDrop | 311 | unchecked |  |
| appBtn | 312 | unchecked |  |
| oncontextmenu | 314 | unchecked |  |
| oncontextmenu | 322 | unchecked |  |
| hideDock | 354 | unchecked |  |
| launcher | 360 | unchecked |  |
| draw | 364 | unchecked |  |
| spotlight | 379 | unchecked |  |
| walk | 382 | unchecked |  |
| draw | 383 | unchecked |  |
| flip | 406 | unchecked |  |
| go | 407 | unchecked |  |
| controlCenter | 437 | unchecked |  |
| setCC | 442 | unchecked |  |
| fixed | 444 | unchecked |  |
| sizeOf | 445 | unchecked |  |
| dims | 446 | unchecked |  |
| setSize | 447 | unchecked |  |
| sizer | 448 | unchecked |  |
| want | 454 | unchecked |  |
| move | 458 | unchecked |  |
| up | 459 | unchecked |  |
| tileFor | 464 | unchecked |  |
| oncontextmenu | 471 | unchecked |  |
| draw | 483 | unchecked |  |
| clockFace | 500 | unchecked |  |
| upd | 503 | unchecked |  |
| wopen | 506 | unchecked |  |
| u | 514 | unchecked |  |
| u | 520 | unchecked |  |
| u | 523 | unchecked |  |
| u | 526 | unchecked |  |
| u | 529 | unchecked |  |
| u | 535 | unchecked |  |
| u | 540 | unchecked |  |
| u | 543 | unchecked |  |
| widgetEl | 547 | unchecked |  |
| drawWidgets | 548 | unchecked |  |
| editWidgets | 564 | unchecked |  |
| draw | 570 | unchecked |  |
| setRec | 601 | unchecked |  |

### web/js/wm.js (22)

| function | line | mark | note |
|---|---|---|---|
| area | 6 | unchecked |  |
| list | 7 | unchecked |  |
| front | 8 | unchecked |  |
| focus | 10 | unchecked |  |
| show | 13 | unchecked |  |
| close | 20 | unchecked |  |
| minimize | 29 | unchecked |  |
| park | 34 | unchecked |  |
| still | 39 | unchecked |  |
| dockSpot | 40 | unchecked |  |
| genieOn | 44 | unchecked |  |
| genie | 47 | unchecked |  |
| ease | 63 | unchecked |  |
| frame | 64 | unchecked |  |
| layoutStage | 79 | unchecked |  |
| zoom | 91 | unchecked |  |
| open | 103 | unchecked |  |
| create | 115 | unchecked |  |
| drag | 148 | unchecked |  |
| move | 153 | unchecked |  |
| up | 163 | unchecked |  |
| toggleOverview | 168 | unchecked |  |

### web/test/t2.py (3)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| ok | 5 | unchecked |  |
| dock | 17 | unchecked |  |

### web/test/t3.py (3)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| ok | 5 | unchecked |  |
| dock | 17 | unchecked |  |

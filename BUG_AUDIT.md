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
| (top level) | 1 | unchecked |  |
| rename_app | 44 | unchecked |  |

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
| onActivate | 5 | unchecked |  |
| onLeave | 6 | unchecked |  |

### rootfs-overlay/usr/bin/prime-run (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-android (4)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| say | 6 | unchecked |  |
| ready | 8 | unchecked |  |
| start | 9 | unchecked |  |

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
| (top level) | 1 | unchecked |  |
| opts | 36 | unchecked |  |
| notify | 43 | unchecked |  |
| fail | 48 | unchecked |  |
| ui | 54 | unchecked |  |
| kwin | 63 | unchecked |  |
| read | 72 | unchecked |  |
| screen | 91 | unchecked |  |
| grab | 108 | unchecked |  |
| thumbs | 117 | unchecked |  |
| shot_folder | 133 | unchecked |  |
| unused | 139 | unchecked |  |
| clipboard | 147 | unchecked |  |
| old_to_trash | 153 | unchecked |  |
| save | 165 | unchecked |  |
| finish | 183 | unchecked |  |
| open_ui | 193 | unchecked |  |
| window | 202 | unchecked |  |
| running | 216 | unchecked |  |
| stop | 227 | unchecked |  |
| rec_folder | 233 | unchecked |  |
| even | 239 | unchecked |  |
| audio_sources | 243 | unchecked |  |
| pipeline | 255 | unchecked |  |
| portal | 282 | unchecked |  |
| ask | 296 | unchecked |  |
| heard | 301 | unchecked |  |
| start | 334 | unchecked |  |
| halt | 360 | unchecked |  |
| trim | 387 | unchecked |  |
| frame | 412 | unchecked |  |
| trash | 419 | unchecked |  |
| main | 428 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-clockd (10)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| sound_file | 34 | unchecked |  |
| player | 58 | unchecked |  |
| read | 65 | unchecked |  |
| ring | 73 | unchecked |  |
| falls_on | 99 | unchecked |  |
| due_now | 112 | unchecked |  |
| announce | 138 | unchecked |  |
| loop | 147 | unchecked |  |
| main | 185 | unchecked |  |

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
| from_trash | 137 | unsure | Undo of Trash on another drive (.Trash-uid) finds nothing; not tried |
| undo | 161 | unsure | a step that fails is still dropped from the undo list |
| main | 186 | fixed | compress from several folders left items out; rename errors were silent |

### rootfs-overlay/usr/bin/wacos-forcequit (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-genie (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-glass (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-greeter (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/bin/wacos-image (4)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| free | 10 | unchecked |  |
| one | 18 | unchecked |  |
| main | 32 | unchecked |  |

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
| (top level) | 1 | unchecked |  |
| say | 44 | unchecked |  |
| downloads | 49 | unchecked |  |
| certificate | 59 | unchecked |  |
| add_peer | 71 | unchecked |  |
| safe_name | 85 | unchecked |  |
| free_path | 92 | unchecked |  |
| log_message | 106 | unchecked |  |
| reply | 109 | unchecked |  |
| chunks | 121 | unchecked |  |
| body | 151 | unchecked |  |
| do_GET | 154 | unchecked |  |
| do_POST | 159 | unchecked |  |
| prepare | 181 | unchecked |  |
| upload | 210 | unchecked |  |
| cancel | 260 | unchecked |  |
| connect | 271 | unchecked |  |
| post | 289 | unchecked |  |
| send | 300 | unchecked |  |
| multicast_send | 362 | unchecked |  |
| listen | 372 | unchecked |  |
| register | 400 | unchecked |  |
| add_by_address | 410 | unchecked |  |
| main | 423 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-mac (27)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| architectures | 43 | unchecked |  |
| read_app | 68 | unchecked |  |
| safe | 97 | unchecked |  |
| make_icon | 101 | unchecked |  |
| write_launcher | 129 | unchecked |  |
| refresh_launchers | 161 | unchecked |  |
| installed | 167 | unchecked |  |
| sync | 182 | unchecked |  |
| unpack | 198 | unchecked |  |
| install | 232 | unchecked |  |
| darling_env | 255 | unchecked |  |
| mach_o | 297 | unchecked |  |
| in_layer | 339 | unchecked |  |
| offers | 355 | unchecked |  |
| missing_parts | 370 | unchecked |  |
| keep_ready | 400 | unchecked |  |
| lower_priority | 409 | unchecked |  |
| warm | 418 | unchecked |  |
| mac_layer_memory | 446 | unchecked |  |
| timing | 477 | unchecked |  |
| shell_seconds | 483 | unchecked |  |
| app_seconds | 488 | unchecked |  |
| notify | 527 | unchecked |  |
| run | 531 | unchecked |  |
| remove | 573 | unchecked |  |
| main | 582 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-memo (11)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| source | 17 | unchecked |  |
| header | 29 | unchecked |  |
| load | 34 | unchecked |  |
| store | 42 | unchecked |  |
| record | 51 | unchecked |  |
| peaks | 94 | unchecked |  |
| trim | 119 | unchecked |  |
| enhance | 125 | unchecked |  |
| transcribe | 133 | unchecked |  |
| main | 143 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-nightlight (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-note (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/bin/wacos-ocr (3)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| note | 9 | unchecked |  |
| main | 13 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-open (2)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |
| say | 4 | ok |  |

### rootfs-overlay/usr/bin/wacos-origin (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-pcm (21)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| run | 22 | unchecked |  |
| size_of | 30 | unchecked |  |
| browser_caches | 49 | unchecked |  |
| old_files | 58 | unchecked |  |
| groups | 70 | unchecked |  |
| junk | 92 | unchecked |  |
| empty | 101 | unchecked |  |
| clean | 120 | unchecked |  |
| meminfo | 134 | unchecked |  |
| disks | 145 | unchecked |  |
| battery | 164 | unchecked |  |
| status | 185 | unchecked |  |
| large | 207 | unchecked |  |
| folder_map | 225 | unchecked |  |
| apps | 241 | unchecked |  |
| security | 271 | unchecked |  |
| row | 274 | unchecked |  |
| boost | 295 | unchecked |  |
| game | 303 | unchecked |  |
| main | 318 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-pdf (8)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| flat | 14 | unchecked |  |
| frames | 25 | unchecked |  |
| join | 34 | unchecked |  |
| reduce | 39 | unchecked |  |
| reducepdf | 58 | unchecked |  |
| convert | 76 | unchecked |  |
| main | 88 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-phone (6)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| out | 14 | unchecked |  |
| battery | 21 | unchecked |  |
| parse | 27 | unchecked |  |
| status | 39 | unchecked |  |
| switch | 50 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-photos (13)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| kind_of | 17 | unchecked |  |
| taken | 33 | unchecked |  |
| video_thumb | 46 | unchecked |  |
| video_info | 59 | unchecked |  |
| index | 69 | unchecked |  |
| curve | 126 | unchecked |  |
| apply | 130 | unchecked |  |
| tone | 157 | unchecked |  |
| render | 214 | unchecked |  |
| auto | 233 | unchecked |  |
| bring | 252 | unchecked |  |
| main | 268 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-procs (9)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| text | 14 | unchecked |  |
| user | 22 | unchecked |  |
| processes | 31 | unchecked |  |
| cpu | 64 | unchecked |  |
| disks | 69 | unchecked |  |
| network | 79 | unchecked |  |
| memory | 93 | unchecked |  |
| main | 103 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-pty (2)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| main | 12 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-resolve-install (5)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| say | 14 | unchecked |  |
| check | 16 | unchecked |  |
| convert | 42 | unchecked |  |
| install | 53 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-screenshot (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-session (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/bin/wacos-setting (50)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| run | 27 | unchecked |  |
| have | 34 | unchecked |  |
| truth | 38 | unchecked |  |
| kread | 44 | unchecked |  |
| kwrite | 55 | unchecked |  |
| kwin | 74 | unchecked |  |
| reconfigure | 78 | unchecked |  |
| effect | 82 | unchecked |  |
| effect_on | 87 | unchecked |  |
| shortcut | 91 | unchecked |  |
| devices | 97 | unchecked |  |
| dev_get | 110 | unchecked |  |
| dev_set | 116 | unchecked |  |
| outputs | 126 | unchecked |  |
| main_output | 135 | unchecked |  |
| mode_of | 140 | unchecked |  |
| set_min_effect | 157 | unchecked |  |
| set_open_effect | 163 | unchecked |  |
| set_filter | 169 | unchecked |  |
| set_night | 181 | unchecked |  |
| browsers | 191 | unchecked |  |
| res_options | 205 | unchecked |  |
| rate_options | 218 | unchecked |  |
| set_mode | 227 | unchecked |  |
| zones | 240 | unchecked |  |
| autostart_dir | 244 | unchecked |  |
| gset | 250 | unchecked |  |
| admin | 257 | unchecked |  |
| proxy | 261 | unchecked |  |
| airplane | 288 | unchecked |  |
| logind | 295 | unchecked |  |
| locale_of | 304 | unchecked |  |
| iso | 317 | unchecked |  |
| locales | 331 | unchecked |  |
| handlers | 361 | unchecked |  |
| set_handler | 376 | unchecked |  |
| text_size | 380 | unchecked |  |
| screen_reader | 388 | unchecked |  |
| contrast | 397 | unchecked |  |
| accel | 422 | unchecked |  |
| shortcut_get | 426 | unchecked |  |
| shortcut_set | 435 | unchecked |  |
| set_layouts | 510 | unchecked |  |
| set_desktops | 517 | unchecked |  |
| set_pointer_size | 528 | unchecked |  |
| fonts | 619 | unchecked |  |
| microphones | 625 | unchecked |  |
| saved | 653 | unchecked |  |
| main | 660 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-settings (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/bin/wacos-share (11)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| say | 21 | unchecked |  |
| size_text | 44 | unchecked |  |
| log_message | 55 | unchecked |  |
| reply | 58 | unchecked |  |
| path_parts | 68 | unchecked |  |
| do_GET | 75 | unchecked |  |
| do_POST | 109 | unchecked |  |
| address | 149 | unchecked |  |
| qr | 161 | unchecked |  |
| main | 172 | unchecked |  |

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
| (top level) | 1 | unchecked |  |
| emit | 61 | unchecked |  |
| keys | 66 | unchecked |  |
| set_key | 73 | unchecked |  |
| __init__ | 87 | unchecked |  |
| headers | 92 | unchecked |  |
| request | 104 | unchecked |  |
| list_models | 134 | unchecked |  |
| choose_model | 143 | unchecked |  |
| sse | 159 | unchecked |  |
| answer | 173 | unchecked |  |
| model_dir | 240 | unchecked |  |
| model_file | 249 | unchecked |  |
| server_binary | 253 | unchecked |  |
| device_status | 257 | unchecked |  |
| fetch | 262 | unchecked |  |
| get_device | 277 | unchecked |  |
| server_up | 288 | unchecked |  |
| stop_device | 296 | unchecked |  |
| ensure_device | 303 | unchecked |  |
| cloud_voice | 332 | unchecked |  |
| main | 366 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-store (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-sysinfo (46)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| run | 40 | unchecked |  |
| admin | 53 | unchecked |  |
| read | 62 | unchecked |  |
| terse | 69 | unchecked |  |
| nm_fields | 74 | unchecked |  |
| counters | 81 | unchecked |  |
| network | 90 | unchecked |  |
| connections | 118 | unchecked |  |
| vpn | 127 | unchecked |  |
| battery | 134 | unchecked |  |
| machine | 159 | unchecked |  |
| desktop_file | 172 | unchecked |  |
| login | 182 | unchecked |  |
| size | 191 | unchecked |  |
| storage | 200 | unchecked |  |
| backups | 219 | unchecked |  |
| layouts | 223 | unchecked |  |
| controllers | 235 | unchecked |  |
| sun | 244 | unchecked |  |
| drives | 270 | unchecked |  |
| uuid | 287 | unchecked |  |
| nm_apply | 293 | unchecked |  |
| ip_manual | 297 | unchecked |  |
| ip_auto | 308 | unchecked |  |
| dns | 313 | unchecked |  |
| metered | 325 | unchecked |  |
| hotspot | 329 | unchecked |  |
| hotspot_state | 338 | unchecked |  |
| vpn_import | 345 | unchecked |  |
| login_set | 353 | unchecked |  |
| app_file | 363 | unchecked |  |
| login_add | 371 | unchecked |  |
| login_remove | 376 | unchecked |  |
| uninstall | 380 | unchecked |  |
| backup | 409 | unchecked |  |
| restore | 418 | unchecked |  |
| eject | 429 | unchecked |  |
| password | 438 | unchecked |  |
| face | 442 | unchecked |  |
| screens_raw | 457 | unchecked |  |
| screens | 466 | unchecked |  |
| logical_size | 495 | unchecked |  |
| screen | 504 | unchecked |  |
| firmware | 563 | unchecked |  |
| main | 587 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-type (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-wallpaper (18)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| allowed | 47 | unchecked |  |
| redirect_request | 55 | unchecked |  |
| open_url | 63 | unchecked |  |
| say | 82 | unchecked |  |
| first_frame | 86 | unchecked |  |
| finish_picture | 95 | unchecked |  |
| get | 120 | unchecked |  |
| previews | 199 | unchecked |  |
| used | 224 | unchecked |  |
| names | 235 | unchecked |  |
| scan | 242 | unchecked |  |
| api | 265 | unchecked |  |
| plain | 270 | unchecked |  |
| commons | 274 | unchecked |  |
| commons_name | 308 | unchecked |  |
| commons_get | 313 | unchecked |  |
| main | 346 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-webext (6)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| fail | 13 | unchecked |  |
| fetch | 17 | unchecked |  |
| zip_part | 22 | unchecked |  |
| unpack | 34 | unchecked |  |
| main | 49 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-websync (2)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| auth | 11 | unchecked |  |

### rootfs-overlay/usr/bin/wacos-windows (2)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| say | 7 | unchecked |  |

### rootfs-overlay/usr/libexec/wacos-admin (12)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| fail | 27 | unchecked |  |
| run | 32 | unchecked |  |
| logind | 39 | unchecked |  |
| locale | 56 | unchecked |  |
| person | 69 | unchecked |  |
| secret | 80 | unchecked |  |
| caller | 87 | unchecked |  |
| add_user | 91 | unchecked |  |
| remove_package | 103 | unchecked |  |
| firmware | 112 | unchecked |  |
| main | 120 | unchecked |  |

### rootfs-overlay/usr/libexec/wacos-btagent (12)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| emit | 21 | unchecked |  |
| name_of | 25 | unchecked |  |
| ask | 34 | unchecked |  |
| RequestConfirmation | 40 | unchecked |  |
| RequestAuthorization | 44 | unchecked |  |
| AuthorizeService | 48 | unchecked |  |
| DisplayPasskey | 52 | unchecked |  |
| DisplayPinCode | 56 | unchecked |  |
| Cancel | 60 | unchecked |  |
| Release | 66 | unchecked |  |
| answer | 70 | unchecked |  |

### rootfs-overlay/usr/libexec/wacos-drivewatch (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### rootfs-overlay/usr/libexec/wacos-islandd (22)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| emit | 23 | unchecked |  |
| run | 29 | unchecked |  |
| recording | 36 | unchecked |  |
| read | 43 | unchecked |  |
| lines_of | 51 | unchecked |  |
| thread | 61 | unchecked |  |
| guarded | 62 | unchecked |  |
| led | 72 | unchecked |  |
| airplane | 78 | unchecked |  |
| cpu_times | 83 | unchecked |  |
| fast | 89 | unchecked |  |
| net_state | 141 | unchecked |  |
| network | 152 | unchecked |  |
| devices | 171 | unchecked |  |
| bluetooth | 195 | unchecked |  |
| clipboard | 225 | unchecked |  |
| layout | 244 | unchecked |  |
| folders | 261 | unchecked |  |
| privacy | 309 | unchecked |  |
| copy_job | 350 | unchecked |  |
| copies | 374 | unchecked |  |

### rootfs-overlay/usr/libexec/wacos-nvidia-setup (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |

### rootfs-overlay/usr/libexec/wacos-session-startup (1)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | ok |  |

### rootfs-overlay/usr/libexec/wacos-sleepwatch (4)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| hold | 18 | unchecked |  |
| release | 22 | unchecked |  |
| changed | 29 | unchecked |  |

### rootfs-overlay/usr/libexec/wacos-speechd (29)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| emit | 67 | unchecked |  |
| place | 73 | unchecked |  |
| have | 78 | unchecked |  |
| status | 82 | unchecked |  |
| fetch | 89 | unchecked |  |
| wheel_for | 104 | unchecked |  |
| download | 122 | unchecked |  |
| friendly | 162 | unchecked |  |
| sherpa | 173 | unchecked |  |
| pick | 180 | unchecked |  |
| streaming | 191 | unchecked |  |
| own_model | 203 | unchecked |  |
| whisper_part | 213 | unchecked |  |
| whisper | 219 | unchecked |  |
| vad | 230 | unchecked |  |
| tidy | 247 | unchecked |  |
| __init__ | 268 | unchecked |  |
| read | 279 | unchecked |  |
| close | 290 | unchecked |  |
| __init__ | 298 | unchecked |  |
| final | 308 | unchecked |  |
| run | 314 | unchecked |  |
| offline | 397 | unchecked |  |
| shutup | 409 | unchecked |  |
| speak | 416 | unchecked |  |
| __init__ | 459 | unchecked |  |
| run | 465 | unchecked |  |
| main | 505 | unchecked |  |

### rootfs-overlay/usr/share/kwin-wayland/effects/wacoszoom/contents/code/main.js (2)

| function | line | mark | note |
|---|---|---|---|
| readOrigin | 11 | unchecked |  |
| run | 22 | unchecked |  |

### rootfs-overlay/usr/share/kwin/scripts/wacosgestures/contents/ui/main.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### rootfs-overlay/usr/share/kwin/scripts/wacosrules/contents/code/main.js (2)

| function | line | mark | note |
|---|---|---|---|
| settle | 7 | unchecked |  |
| watch | 24 | unchecked |  |

### shell/AppIcon.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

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
| (whole file) | 1 | unchecked |  |

### shell/Battery.qml (6)

| function | line | mark | note |
|---|---|---|---|
| refresh | 23 | unchecked |  |
| setMode | 24 | unchecked |  |
| onStreamFinished | 36 | unchecked |  |
| setExtreme | 58 | unchecked |  |
| refreshPhones | 81 | unchecked |  |
| onStreamFinished | 86 | unchecked |  |

### shell/BatteryGlyph.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/CaptureGlyph.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/CapturePicker.qml (20)

| function | line | mark | note |
|---|---|---|---|
| fit | 40 | unchecked |  |
| centred | 44 | unchecked |  |
| size | 48 | unchecked |  |
| shape | 49 | unchecked |  |
| last | 55 | unchecked |  |
| cancel | 62 | unchecked |  |
| pixels | 63 | unchecked |  |
| go | 64 | unchecked |  |
| finish | 72 | unchecked |  |
| Keys.onPressed | 100 | unchecked |  |
| at | 128 | unchecked |  |
| onPressed | 140 | unchecked |  |
| onPositionChanged | 147 | unchecked |  |
| onReleased | 163 | unchecked |  |
| onDoubleClicked | 167 | unchecked |  |
| implicit | 209 | unchecked |  |
| onPicked | 213 | unchecked |  |
| onPicked | 214 | unchecked |  |
| onPicked | 233 | unchecked |  |
| choose | 251 | unchecked |  |

### shell/CaptureStop.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onTriggered | 18 | unchecked |  |

### shell/CaptureThumb.qml (6)

| function | line | mark | note |
|---|---|---|---|
| leave | 27 | unchecked |  |
| open | 28 | unchecked |  |
| Component.onCompleted | 36 | unchecked |  |
| onPressed | 77 | unchecked |  |
| onPositionChanged | 78 | unchecked |  |
| onReleased | 84 | unchecked |  |

### shell/CaptureTrim.qml (9)

| function | line | mark | note |
|---|---|---|---|
| peek | 34 | unchecked |  |
| next | 35 | unchecked |  |
| onExited | 42 | unchecked |  |
| onStreamFinished | 48 | unchecked |  |
| time | 54 | unchecked |  |
| store | 59 | unchecked |  |
| onPositionChanged | 130 | unchecked |  |
| onPicked | 147 | unchecked |  |
| onPicked | 149 | unchecked |  |

### shell/ControlCentre.qml (16)

| function | line | mark | note |
|---|---|---|---|
| layout | 50 | unchecked |  |
| save | 55 | unchecked |  |
| places | 56 | unchecked |  |
| place | 74 | unchecked |  |
| set | 200 | unchecked |  |
| onToggled | 279 | unchecked |  |
| onToggled | 288 | unchecked |  |
| onToggled | 294 | unchecked |  |
| onToggled | 320 | unchecked |  |
| onToggled | 341 | unchecked |  |
| onMoved | 348 | unchecked |  |
| onMoved | 356 | unchecked |  |
| onToggled | 363 | unchecked |  |
| onToggled | 369 | unchecked |  |
| onReleased | 394 | unchecked |  |
| onClicked | 415 | unchecked |  |

### shell/Dictation.qml (7)

| function | line | mark | note |
|---|---|---|---|
| type | 30 | unchecked |  |
| start | 35 | unchecked |  |
| onViewChanged | 42 | unchecked |  |
| onHeard | 47 | unchecked |  |
| onFinished | 51 | unchecked |  |
| onHaveChanged | 55 | unchecked |  |
| onClicked | 90 | unchecked |  |

### shell/Dock.qml (37)

| function | line | mark | note |
|---|---|---|---|
| along | 19 | unchecked |  |
| origin | 21 | unchecked |  |
| peekAt | 38 | unchecked |  |
| onWantedChanged | 46 | unchecked |  |
| onMagnifyingChanged | 73 | unchecked |  |
| tiles | 74 | unchecked |  |
| onTriggered | 81 | unchecked |  |
| endDrag | 100 | unchecked |  |
| dockMenu | 118 | unchecked |  |
| onHoveredChanged | 145 | unchecked |  |
| genieTargets | 199 | unchecked |  |
| onTriggered | 212 | unchecked |  |
| onWidthChanged | 214 | unchecked |  |
| onXChanged | 214 | unchecked |  |
| onHeightChanged | 214 | unchecked |  |
| onYChanged | 214 | unchecked |  |
| onCountChanged | 215 | unchecked |  |
| onTargetsChanged | 216 | unchecked |  |
| onIconChanged | 217 | unchecked |  |
| onHeightChanged | 217 | unchecked |  |
| onDone | 228 | unchecked |  |
| restCentre | 255 | unchecked |  |
| goal | 266 | unchecked |  |
| step | 277 | unchecked |  |
| shift | 295 | unchecked |  |
| launch | 310 | unchecked |  |
| onStartingChanged | 316 | unchecked |  |
| onTriggered | 321 | unchecked |  |
| onDropped | 407 | unchecked |  |
| menuItems | 425 | unchecked |  |
| spot | 474 | unchecked |  |
| open | 475 | unchecked |  |
| onContainsMouseChanged | 492 | unchecked |  |
| onPressed | 506 | unchecked |  |
| onPositionChanged | 507 | unchecked |  |
| onReleased | 517 | unchecked |  |
| onClicked | 520 | unchecked |  |

### shell/DockPeek.qml (2)

| function | line | mark | note |
|---|---|---|---|
| grab | 25 | unchecked |  |
| onClicked | 64 | unchecked |  |

### shell/DockStack.qml (4)

| function | line | mark | note |
|---|---|---|---|
| read | 19 | unchecked |  |
| onStackPathChanged | 25 | unchecked |  |
| open | 38 | unchecked |  |
| openFolder | 39 | unchecked |  |

### shell/Extra.qml (15)

| function | line | mark | note |
|---|---|---|---|
| pickColour | 12 | unchecked |  |
| onStreamFinished | 17 | unchecked |  |
| ocr | 26 | unchecked |  |
| image | 31 | unchecked |  |
| pasteScript | 38 | unchecked |  |
| onStreamFinished | 42 | unchecked |  |
| fetchSports | 54 | unchecked |  |
| fetchStocks | 77 | unchecked |  |
| dnd | 93 | unchecked |  |
| onDoNotDisturbChanged | 102 | unchecked |  |
| keyCode | 109 | unchecked |  |
| register | 123 | unchecked |  |
| onRead | 135 | unchecked |  |
| onRead | 149 | unchecked |  |
| btAnswer | 159 | unchecked |  |

### shell/Glass.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/GlassRim.qml (2)

| function | line | mark | note |
|---|---|---|---|
| along | 32 | unchecked |  |
| onPaint | 39 | unchecked |  |

### shell/GlassShadow.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/HotCorners.qml (1)

| function | line | mark | note |
|---|---|---|---|
| keyOk | 37 | unchecked |  |

### shell/Ico.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/IconFiles.qml (3)

| function | line | mark | note |
|---|---|---|---|
| find | 21 | unchecked |  |
| rescan | 26 | unchecked |  |
| onStreamFinished | 32 | unchecked |  |

### shell/Island.qml (13)

| function | line | mark | note |
|---|---|---|---|
| face | 14 | unchecked |  |
| onFaceChanged | 27 | unchecked |  |
| onPressed | 37 | unchecked |  |
| want | 73 | unchecked |  |
| hoverOpens | 95 | unchecked |  |
| onFaceChanged | 97 | unchecked |  |
| onHoveredChanged | 166 | unchecked |  |
| onTapped | 177 | unchecked |  |
| onWheel | 195 | unchecked |  |
| onActiveScaleChanged | 210 | unchecked |  |
| onEntered | 219 | unchecked |  |
| onDropped | 220 | unchecked |  |
| onClicked | 268 | unchecked |  |

### shell/IslandAvatar.qml (1)

| function | line | mark | note |
|---|---|---|---|
| looksLikeName | 12 | unchecked |  |

### shell/IslandBars.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/IslandButton.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/IslandCard.qml (40)

| function | line | mark | note |
|---|---|---|---|
| onActiveChanged | 43 | unchecked |  |
| onLoaded | 152 | unchecked |  |
| onClicked | 181 | unchecked |  |
| setDone | 230 | unchecked |  |
| onClicked | 234 | unchecked |  |
| onClicked | 238 | unchecked |  |
| onAccepted | 257 | unchecked |  |
| onStreamFinished | 275 | unchecked |  |
| onPaint | 280 | unchecked |  |
| hand | 286 | unchecked |  |
| run | 315 | unchecked |  |
| onClicked | 371 | unchecked |  |
| onClicked | 372 | unchecked |  |
| list | 412 | unchecked |  |
| onClicked | 477 | unchecked |  |
| onStreamFinished | 491 | unchecked |  |
| onStreamFinished | 514 | unchecked |  |
| onAccepted | 543 | unchecked |  |
| pair | 558 | unchecked |  |
| mins | 613 | unchecked |  |
| onPaint | 644 | unchecked |  |
| onClicked | 673 | unchecked |  |
| rows | 702 | unchecked |  |
| days | 735 | unchecked |  |
| onClicked | 738 | unchecked |  |
| onClicked | 773 | unchecked |  |
| onClicked | 790 | unchecked |  |
| onClicked | 795 | unchecked |  |
| onClicked | 849 | unchecked |  |
| refresh | 863 | unchecked |  |
| onStreamFinished | 868 | unchecked |  |
| flip | 871 | unchecked |  |
| onClicked | 909 | unchecked |  |
| onEdited | 919 | unchecked |  |
| go | 930 | unchecked |  |
| onClicked | 953 | unchecked |  |
| onStreamFinished | 986 | unchecked |  |
| onClicked | 999 | unchecked |  |
| item | 1012 | unchecked |  |
| onClicked | 1046 | unchecked |  |

### shell/IslandChargeFx.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/IslandFace.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/IslandField.qml (1)

| function | line | mark | note |
|---|---|---|---|
| focusNow | 12 | unchecked |  |

### shell/IslandLive.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/IslandMedia.qml (4)

| function | line | mark | note |
|---|---|---|---|
| time | 16 | unchecked |  |
| onPositionChanged | 51 | unchecked |  |
| onReleased | 52 | unchecked |  |
| onWheel | 74 | unchecked |  |

### shell/IslandMoreCard.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/IslandPill.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/IslandPinned.qml (2)

| function | line | mark | note |
|---|---|---|---|
| onPositionChanged | 32 | unchecked |  |
| onReleased | 33 | unchecked |  |

### shell/IslandPop.qml (3)

| function | line | mark | note |
|---|---|---|---|
| onPopChanged | 10 | unchecked |  |
| set | 68 | unchecked |  |
| onPositionChanged | 70 | unchecked |  |

### shell/IslandPrompter.qml (3)

| function | line | mark | note |
|---|---|---|---|
| onTriggered | 23 | unchecked |  |
| onClicked | 29 | unchecked |  |
| onClicked | 33 | unchecked |  |

### shell/IslandRing.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/IslandSheet.qml (19)

| function | line | mark | note |
|---|---|---|---|
| jump | 130 | unchecked |  |
| go | 136 | unchecked |  |
| Component.onCompleted | 138 | unchecked |  |
| onWheel | 187 | unchecked |  |
| onClicked | 289 | unchecked |  |
| onClicked | 334 | unchecked |  |
| onTapped | 339 | unchecked |  |
| onClicked | 369 | unchecked |  |
| onClicked | 418 | unchecked |  |
| onClicked | 451 | unchecked |  |
| hits | 463 | unchecked |  |
| onTriggered | 471 | unchecked |  |
| onAccepted | 481 | unchecked |  |
| onClicked | 497 | unchecked |  |
| openFile | 500 | unchecked |  |
| onPositionChanged | 564 | unchecked |  |
| onReleased | 565 | unchecked |  |
| onCanceled | 573 | unchecked |  |
| onClicked | 610 | unchecked |  |

### shell/IslandSlider.qml (2)

| function | line | mark | note |
|---|---|---|---|
| at | 19 | unchecked |  |
| onPositionChanged | 21 | unchecked |  |

### shell/IslandSymbol.qml (1)

| function | line | mark | note |
|---|---|---|---|
| found | 39 | unchecked |  |

### shell/IslandText.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/IslandToast.qml (5)

| function | line | mark | note |
|---|---|---|---|
| onToastChanged | 11 | unchecked |  |
| onPressed | 28 | unchecked |  |
| onPositionChanged | 29 | unchecked |  |
| onReleased | 35 | unchecked |  |
| onTapped | 99 | unchecked |  |

### shell/Isle.qml (133)

| function | line | mark | note |
|---|---|---|---|
| on | 16 | unchecked |  |
| num | 17 | unchecked |  |
| str | 18 | unchecked |  |
| hoverIn | 41 | unchecked |  |
| onOpenChanged | 48 | unchecked |  |
| pull | 63 | unchecked |  |
| tap | 64 | unchecked |  |
| toggle | 76 | unchecked |  |
| close | 77 | unchecked |  |
| openTab | 78 | unchecked |  |
| show | 83 | unchecked |  |
| onPanelChanged | 84 | unchecked |  |
| onLockedChanged | 85 | unchecked |  |
| tabs | 94 | unchecked |  |
| tabCards | 102 | unchecked |  |
| cardDef | 153 | unchecked |  |
| cardOrder | 155 | unchecked |  |
| cardShown | 161 | unchecked |  |
| rowCards | 165 | unchecked |  |
| placeFirst | 170 | unchecked |  |
| setCardShown | 171 | unchecked |  |
| moveCard | 175 | unchecked |  |
| resetCards | 179 | unchecked |  |
| cardTint | 181 | unchecked |  |
| player | 187 | unchecked |  |
| onTriggered | 200 | unchecked |  |
| playPause | 203 | unchecked |  |
| seekTo | 209 | unchecked |  |
| onTrackKeyChanged | 211 | unchecked |  |
| lyricIndex | 230 | unchecked |  |
| fetchLyrics | 237 | unchecked |  |
| allows | 268 | unchecked |  |
| placeCard | 277 | unchecked |  |
| onStreamFinished | 287 | unchecked |  |
| holdPop | 292 | unchecked |  |
| showPop | 293 | unchecked |  |
| sound | 301 | unchecked |  |
| setVolume | 311 | unchecked |  |
| volumePop | 312 | unchecked |  |
| onSinkChanged | 317 | unchecked |  |
| setBrightness | 325 | unchecked |  |
| onDoNotDisturbChanged | 328 | unchecked |  |
| onChargingChanged | 337 | unchecked |  |
| onBatteryLevelChanged | 343 | unchecked |  |
| onRead | 365 | unchecked |  |
| event | 369 | unchecked |  |
| human | 418 | unchecked |  |
| setActivity | 423 | unchecked |  |
| endActivity | 430 | unchecked |  |
| activityAct | 431 | unchecked |  |
| timeUp | 445 | unchecked |  |
| meetingCheck | 450 | unchecked |  |
| manualActivity | 457 | unchecked |  |
| timeOf | 467 | unchecked |  |
| noteGroups | 471 | unchecked |  |
| onNotificationsChanged | 479 | unchecked |  |
| holdToast | 496 | unchecked |  |
| snooze | 497 | unchecked |  |
| openNote | 498 | unchecked |  |
| muteToday | 504 | unchecked |  |
| initials | 505 | unchecked |  |
| pins | 512 | unchecked |  |
| addClip | 513 | unchecked |  |
| copy | 517 | unchecked |  |
| pinClip | 518 | unchecked |  |
| shelve | 520 | unchecked |  |
| unshelve | 525 | unchecked |  |
| dropAction | 526 | unchecked |  |
| pomoToggle | 543 | unchecked |  |
| pomoReset | 544 | unchecked |  |
| mmss | 545 | unchecked |  |
| day | 547 | unchecked |  |
| dayAdd | 552 | unchecked |  |
| onTriggered | 558 | unchecked |  |
| onTriggered | 573 | unchecked |  |
| addTimer | 587 | unchecked |  |
| toggleTimer | 588 | unchecked |  |
| removeTimer | 589 | unchecked |  |
| tickTimers | 590 | unchecked |  |
| stopwatchToggle | 607 | unchecked |  |
| stopwatchReset | 608 | unchecked |  |
| lap | 609 | unchecked |  |
| pinned | 612 | unchecked |  |
| pin | 613 | unchecked |  |
| movePinned | 614 | unchecked |  |
| unpin | 615 | unchecked |  |
| zoneCalc | 621 | unchecked |  |
| showToastLine | 641 | unchecked |  |
| onStreamFinished | 648 | unchecked |  |
| wantWeather | 649 | unchecked |  |
| getJson | 650 | unchecked |  |
| fetchWeather | 655 | unchecked |  |
| onWeatherCityChanged | 671 | unchecked |  |
| weatherWord | 672 | unchecked |  |
| weatherIcon | 673 | unchecked |  |
| tidy | 679 | unchecked |  |
| calc | 680 | unchecked |  |
| askSiri | 704 | unchecked |  |
| onWoke | 705 | unchecked |  |
| onDownloadsChanged | 712 | unchecked |  |
| onDownloadErrorChanged | 718 | unchecked |  |
| getModel | 720 | unchecked |  |
| onRead | 729 | unchecked |  |
| onStreamFinished | 743 | unchecked |  |
| toggle | 751 | unchecked |  |
| tap | 752 | unchecked |  |
| pull | 753 | unchecked |  |
| open | 754 | unchecked |  |
| close | 755 | unchecked |  |
| note | 756 | unchecked |  |
| calc | 757 | unchecked |  |
| search | 758 | unchecked |  |
| siri | 759 | unchecked |  |
| ask | 760 | unchecked |  |
| siriKey | 761 | unchecked |  |
| siriModel | 762 | unchecked |  |
| siriVoice | 763 | unchecked |  |
| siriSample | 764 | unchecked |  |
| siriModelDelete | 765 | unchecked |  |
| speechDelete | 766 | unchecked |  |
| dictationModels | 767 | unchecked |  |
| siriSpace | 768 | unchecked |  |
| prompter | 769 | unchecked |  |
| pickColour | 770 | unchecked |  |
| dnd | 771 | unchecked |  |
| dictate | 772 | unchecked |  |
| pop | 773 | unchecked |  |
| level | 774 | unchecked |  |
| activity | 776 | unchecked |  |
| end | 777 | unchecked |  |
| event | 778 | unchecked |  |
| shelve | 779 | unchecked |  |
| state | 780 | unchecked |  |

### shell/Launchpad.qml (13)

| function | line | mark | note |
|---|---|---|---|
| back | 37 | unchecked |  |
| folderOf | 44 | unchecked |  |
| move | 46 | unchecked |  |
| rename | 53 | unchecked |  |
| menuFor | 65 | unchecked |  |
| onExited | 96 | unchecked |  |
| matches | 121 | unchecked |  |
| sections | 126 | unchecked |  |
| onClicked | 205 | unchecked |  |
| onShownChanged | 219 | unchecked |  |
| onClicked | 298 | unchecked |  |
| onClicked | 349 | unchecked |  |
| onClicked | 375 | unchecked |  |

### shell/Lock.qml (4)

| function | line | mark | note |
|---|---|---|---|
| onCompleted | 17 | unchecked |  |
| onError | 23 | unchecked |  |
| submit | 25 | unchecked |  |
| onAccepted | 103 | unchecked |  |

### shell/MacInstall.qml (4)

| function | line | mark | note |
|---|---|---|---|
| onExited | 34 | unchecked |  |
| onExited | 44 | unchecked |  |
| install | 50 | unchecked |  |
| onReleased | 125 | unchecked |  |

### shell/MenuBar.qml (18)

| function | line | mark | note |
|---|---|---|---|
| items | 31 | ok |  |
| remove | 35 | ok |  |
| on | 43 | ok |  |
| dateText | 44 | ok |  |
| timeText | 50 | ok |  |
| openFrom | 56 | ok |  |
| readouts | 61 | ok |  |
| drop | 87 | ok |  |
| onDoubleClicked | 95 | ok |  |
| confirm | 98 | ok |  |
| overview | 99 | ok |  |
| press | 101 | ok |  |
| batteryChoices | 111 | ok |  |
| hiddenItems | 121 | ok |  |
| systemMenu | 122 | ok |  |
| appMenu | 150 | ok |  |
| onWheel | 341 | ok |  |
| onClicked | 429 | ok |  |

### shell/Notifications.qml (7)

| function | line | mark | note |
|---|---|---|---|
| onNotification | 16 | unchecked |  |
| choice | 27 | unchecked |  |
| remember | 28 | unchecked |  |
| onLiveChanged | 37 | unchecked |  |
| refresh | 38 | unchecked |  |
| expire | 39 | unchecked |  |
| onClicked | 100 | unchecked |  |

### shell/Overlay.qml (10)

| function | line | mark | note |
|---|---|---|---|
| onPanelChanged | 27 | unchecked |  |
| onTriggered | 54 | unchecked |  |
| matches | 76 | unchecked |  |
| onClicked | 159 | unchecked |  |
| wants | 186 | unchecked |  |
| found | 188 | unchecked |  |
| look | 200 | unchecked |  |
| onTextChanged | 219 | unchecked |  |
| onClicked | 263 | unchecked |  |
| onClicked | 284 | unchecked |  |

### shell/Prefs.qml (3)

| function | line | mark | note |
|---|---|---|---|
| opt | 28 | ok |  |
| setOpt | 29 | ok |  |
| onLoaded | 43 | ok |  |

### shell/QuickLook.qml (16)

| function | line | mark | note |
|---|---|---|---|
| kind | 19 | unchecked |  |
| show | 32 | unchecked |  |
| hide | 33 | unchecked |  |
| step | 34 | unchecked |  |
| size | 39 | unchecked |  |
| onFileChanged | 49 | unchecked |  |
| read | 59 | unchecked |  |
| onStreamFinished | 65 | unchecked |  |
| onActivated | 89 | unchecked |  |
| onActivated | 92 | unchecked |  |
| onClicked | 120 | unchecked |  |
| onPressed | 163 | unchecked |  |
| onPositionChanged | 164 | unchecked |  |
| onDoubleClicked | 165 | unchecked |  |
| onWheel | 166 | unchecked |  |
| onLoaded | 192 | unchecked |  |

### shell/QuickLookMedia.qml (6)

| function | line | mark | note |
|---|---|---|---|
| toggle | 9 | unchecked |  |
| stop | 10 | unchecked |  |
| clock | 11 | unchecked |  |
| seek | 41 | unchecked |  |
| onPositionChanged | 43 | unchecked |  |
| onPositionChanged | 55 | unchecked |  |

### shell/QuickLookPdf.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/Saver.qml (6)

| function | line | mark | note |
|---|---|---|---|
| chosen | 28 | unchecked |  |
| firstScreen | 33 | unchecked |  |
| toggleScreen | 34 | unchecked |  |
| sw | 43 | unchecked |  |
| start | 51 | unchecked |  |
| stop | 57 | unchecked |  |

### shell/SaverScene.qml (6)

| function | line | mark | note |
|---|---|---|---|
| onPaint | 27 | unchecked |  |
| onPaint | 75 | unchecked |  |
| onFinished | 158 | unchecked |  |
| onStreamFinished | 172 | unchecked |  |
| step | 180 | unchecked |  |
| onStreamFinished | 213 | unchecked |  |

### shell/Screensaver.qml (11)

| function | line | mark | note |
|---|---|---|---|
| start | 12 | unchecked |  |
| stop | 13 | unchecked |  |
| onIsIdleChanged | 19 | unchecked |  |
| Component.onCompleted | 45 | unchecked |  |
| end | 48 | unchecked |  |
| onLoaded | 54 | unchecked |  |
| onLeave | 56 | unchecked |  |
| Keys.onPressed | 57 | unchecked |  |
| onPositionChanged | 72 | unchecked |  |
| onClicked | 78 | unchecked |  |
| onWheel | 83 | unchecked |  |

### shell/Settings.qml (14)

| function | line | mark | note |
|---|---|---|---|
| go | 33 | unchecked |  |
| step | 39 | unchecked |  |
| reveal | 44 | unchecked |  |
| onPageChanged | 50 | unchecked |  |
| onSettingsPageChanged | 55 | unchecked |  |
| act | 57 | unchecked |  |
| onStreamFinished | 71 | unchecked |  |
| onStreamFinished | 85 | unchecked |  |
| Keys.onEscapePressed | 121 | unchecked |  |
| show | 167 | unchecked |  |
| onClicked | 186 | unchecked |  |
| fill | 258 | unchecked |  |
| swap | 259 | unchecked |  |
| onFinished | 278 | unchecked |  |

### shell/SettingsAgent.qml (16)

| function | line | mark | note |
|---|---|---|---|
| on | 15 | unchecked |  |
| daylight | 23 | unchecked |  |
| onStreamFinished | 33 | unchecked |  |
| sleepMinutes | 38 | unchecked |  |
| onRead | 50 | unchecked |  |
| onRead | 59 | unchecked |  |
| play | 68 | unchecked |  |
| onVolumeChanged | 72 | unchecked |  |
| onNotificationsChanged | 88 | unchecked |  |
| onLoaded | 133 | unchecked |  |
| onTriggered | 140 | unchecked |  |
| onWantSavingChanged | 154 | unchecked |  |
| onLoaded | 177 | unchecked |  |
| onTriggered | 184 | unchecked |  |
| onActiveWindowChanged | 193 | unchecked |  |
| limit | 195 | unchecked |  |

### shell/Shell.qml (51)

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
| (whole file) | 1 | unchecked |  |

### shell/SidePanel.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/SideRow.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/SideSearch.qml (2)

| function | line | mark | note |
|---|---|---|---|
| Keys.onEscapePressed | 25 | unchecked |  |
| onClicked | 34 | unchecked |  |

### shell/Siri.qml (26)

| function | line | mark | note |
|---|---|---|---|
| listen | 30 | unchecked |  |
| onPartialChanged | 41 | unchecked |  |
| onHeard | 42 | unchecked |  |
| onStateChanged | 43 | unchecked |  |
| Component.onCompleted | 45 | unchecked |  |
| onTriggered | 59 | unchecked |  |
| Component.onDestruction | 60 | unchecked |  |
| takeAsk | 63 | unchecked |  |
| onSiriAskChanged | 64 | unchecked |  |
| ask | 65 | unchecked |  |
| onStarted | 85 | unchecked |  |
| onRead | 87 | unchecked |  |
| finish | 97 | unchecked |  |
| say | 102 | unchecked |  |
| onStarted | 112 | unchecked |  |
| reply | 116 | unchecked |  |
| run | 117 | unchecked |  |
| onTriggered | 156 | unchecked |  |
| onClicked | 191 | unchecked |  |
| onClicked | 216 | unchecked |  |
| onClicked | 217 | unchecked |  |
| onAccepted | 223 | unchecked |  |
| onStarted | 230 | unchecked |  |
| onExited | 231 | unchecked |  |
| onClicked | 247 | unchecked |  |
| onAccepted | 254 | unchecked |  |

### shell/Speech.qml (18)

| function | line | mark | note |
|---|---|---|---|
| send | 31 | unchecked |  |
| listen | 32 | unchecked |  |
| stop | 36 | unchecked |  |
| cancel | 37 | unchecked |  |
| download | 38 | unchecked |  |
| downloadAll | 39 | unchecked |  |
| speak | 40 | unchecked |  |
| remove | 41 | unchecked |  |
| shutup | 42 | unchecked |  |
| refresh | 43 | unchecked |  |
| megabytes | 44 | unchecked |  |
| progress | 46 | unchecked |  |
| setWake | 51 | unchecked |  |
| onOptsChanged | 54 | unchecked |  |
| onTriggered | 57 | unchecked |  |
| onRead | 62 | unchecked |  |
| onExited | 63 | unchecked |  |
| event | 65 | unchecked |  |

### shell/Spring.qml (4)

| function | line | mark | note |
|---|---|---|---|
| snap | 16 | unchecked |  |
| kick | 17 | unchecked |  |
| onTargetChanged | 18 | unchecked |  |
| step | 23 | unchecked |  |

### shell/Stage.qml (6)

| function | line | mark | note |
|---|---|---|---|
| groups | 17 | unchecked |  |
| toggle | 30 | unchecked |  |
| onOnChanged | 31 | unchecked |  |
| onActiveWindowChanged | 36 | unchecked |  |
| arrange | 41 | unchecked |  |
| bring | 58 | unchecked |  |

### shell/StageStrip.qml (2)

| function | line | mark | note |
|---|---|---|---|
| publish | 23 | unchecked |  |
| Component.onCompleted | 53 | unchecked |  |

### shell/StandBy.qml (15)

| function | line | mark | note |
|---|---|---|---|
| night | 26 | unchecked |  |
| hm | 35 | unchecked |  |
| go | 37 | unchecked |  |
| nextFace | 38 | unchecked |  |
| key | 44 | unchecked |  |
| tap | 51 | unchecked |  |
| wheel | 52 | unchecked |  |
| onNowChanged | 76 | unchecked |  |
| onLoaded | 147 | unchecked |  |
| onDigitChanged | 179 | unchecked |  |
| part | 259 | unchecked |  |
| onPaint | 266 | unchecked |  |
| onPaint | 300 | unchecked |  |
| player | 375 | unchecked |  |
| onPaint | 437 | unchecked |  |

### shell/StatusGlyph.qml (1)

| function | line | mark | note |
|---|---|---|---|
| wave | 40 | unchecked |  |

### shell/StatusPanel.qml (15)

| function | line | mark | note |
|---|---|---|---|
| toggle | 22 | unchecked |  |
| confirm | 23 | unchecked |  |
| close | 24 | unchecked |  |
| openSettings | 25 | unchecked |  |
| openApp | 26 | unchecked |  |
| onPanelChanged | 28 | unchecked |  |
| onPicked | 189 | unchecked |  |
| title | 270 | unchecked |  |
| onMoved | 276 | unchecked |  |
| span | 317 | unchecked |  |
| Component.onCompleted | 335 | unchecked |  |
| step | 388 | unchecked |  |
| Component.onCompleted | 438 | unchecked |  |
| onClicked | 506 | unchecked |  |
| onActivated | 513 | unchecked |  |

### shell/Theme.qml (2)

| function | line | mark | note |
|---|---|---|---|
| highlight | 55 | ok |  |
| folder | 56 | ok |  |

### shell/Thumbs.qml (6)

| function | line | mark | note |
|---|---|---|---|
| file | 14 | unchecked |  |
| take | 15 | unchecked |  |
| next | 20 | unchecked |  |
| release | 28 | unchecked |  |
| finish | 32 | unchecked |  |
| onTriggered | 42 | unchecked |  |

### shell/TrafficLights.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 72 | unchecked |  |

### shell/UiButton.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/UiField.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/UiFilePanel.qml (10)

| function | line | mark | note |
|---|---|---|---|
| pickFolder | 18 | unchecked |  |
| open | 19 | unchecked |  |
| save | 20 | unchecked |  |
| finish | 23 | unchecked |  |
| accept | 24 | unchecked |  |
| onClicked | 54 | unchecked |  |
| onClicked | 62 | unchecked |  |
| onClicked | 88 | unchecked |  |
| onDoubleClicked | 89 | unchecked |  |
| onClicked | 97 | unchecked |  |

### shell/UiGroup.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/UiMenu.qml (3)

| function | line | mark | note |
|---|---|---|---|
| popup | 12 | unchecked |  |
| close | 18 | unchecked |  |
| onClicked | 57 | unchecked |  |

### shell/UiSeg.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 44 | unchecked |  |

### shell/UiSheet.qml (1)

| function | line | mark | note |
|---|---|---|---|
| close | 15 | unchecked |  |

### shell/UiSlider.qml (3)

| function | line | mark | note |
|---|---|---|---|
| at | 26 | unchecked |  |
| onPositionChanged | 28 | unchecked |  |
| onDoubleClicked | 29 | unchecked |  |

### shell/UiSwitch.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 17 | unchecked |  |

### shell/UiTool.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/WMenu.qml (2)

| function | line | mark | note |
|---|---|---|---|
| show | 11 | unchecked |  |
| onClicked | 36 | unchecked |  |

### shell/WPop.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/WSeg.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/WToggle.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/WTool.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 38 | unchecked |  |

### shell/WallTile.qml (3)

| function | line | mark | note |
|---|---|---|---|
| any | 48 | unchecked |  |
| onPaint | 104 | unchecked |  |
| onClicked | 134 | unchecked |  |

### shell/WallVideo.qml (3)

| function | line | mark | note |
|---|---|---|---|
| onErrorOccurred | 16 | unchecked |  |
| sync | 19 | unchecked |  |
| onSourceChanged | 21 | unchecked |  |

### shell/Wallpaper.qml (7)

| function | line | mark | note |
|---|---|---|---|
| onLoaded | 48 | unchecked |  |
| key | 58 | unchecked |  |
| show | 59 | unchecked |  |
| go | 75 | unchecked |  |
| onFinished | 82 | unchecked |  |
| onNowChanged | 91 | unchecked |  |
| onClicked | 98 | unchecked |  |

### shell/Walls.qml (57)

| function | line | mark | note |
|---|---|---|---|
| dlRoot | 26 | unchecked |  |
| pathOf | 27 | unchecked |  |
| design | 36 | unchecked |  |
| mode | 45 | unchecked |  |
| dayPart | 54 | unchecked |  |
| previewDay | 58 | unchecked |  |
| onTriggered | 60 | unchecked |  |
| now | 63 | unchecked |  |
| clipFile | 82 | unchecked |  |
| use | 90 | unchecked |  |
| useStill | 96 | unchecked |  |
| useDaySet | 97 | unchecked |  |
| useClip | 98 | unchecked |  |
| useOnline | 99 | unchecked |  |
| useFile | 100 | unchecked |  |
| useColour | 101 | unchecked |  |
| setMode | 102 | unchecked |  |
| themeOf | 152 | unchecked |  |
| load | 156 | unchecked |  |
| set | 196 | unchecked |  |
| onStreamFinished | 201 | unchecked |  |
| scan | 212 | unchecked |  |
| hasRef | 215 | unchecked |  |
| stillReady | 216 | unchecked |  |
| setReady | 217 | unchecked |  |
| clipReady | 218 | unchecked |  |
| previewOf | 219 | unchecked |  |
| tileOf | 221 | unchecked |  |
| clipStill | 225 | unchecked |  |
| jobOf | 234 | unchecked |  |
| fileState | 236 | unchecked |  |
| percent | 242 | unchecked |  |
| groupState | 248 | unchecked |  |
| groupPercent | 254 | unchecked |  |
| setJob | 256 | unchecked |  |
| fetchRows | 257 | unchecked |  |
| fetchClip | 265 | unchecked |  |
| clipState | 273 | unchecked |  |
| clipPercent | 278 | unchecked |  |
| clipError | 279 | unchecked |  |
| cancel | 281 | unchecked |  |
| cancelClip | 288 | unchecked |  |
| pump | 290 | unchecked |  |
| onRead | 310 | unchecked |  |
| onExited | 316 | unchecked |  |
| removeRows | 324 | unchecked |  |
| removeClip | 330 | unchecked |  |
| removeOnline | 336 | unchecked |  |
| wantPreview | 342 | unchecked |  |
| flushPreviews | 350 | unchecked |  |
| onRead | 357 | unchecked |  |
| onTriggered | 364 | unchecked |  |
| stamp | 373 | unchecked |  |
| onStreamFinished | 377 | unchecked |  |
| pool | 381 | unchecked |  |
| next | 398 | unchecked |  |
| autoTick | 409 | unchecked |  |

### shell/WeatherFeed.qml (5)

| function | line | mark | note |
|---|---|---|---|
| onWeatherCityChanged | 18 | unchecked |  |
| onStreamFinished | 19 | unchecked |  |
| sky | 22 | unchecked |  |
| get | 26 | unchecked |  |
| refresh | 34 | unchecked |  |

### shell/WebData.qml (74)

| function | line | mark | note |
|---|---|---|---|
| run | 22 | unchecked |  |
| remember | 28 | unchecked |  |
| wipe | 34 | unchecked |  |
| opt | 56 | unchecked |  |
| setOpt | 57 | unchecked |  |
| addProfile | 65 | unchecked |  |
| editProfile | 70 | unchecked |  |
| removeProfile | 75 | unchecked |  |
| leftovers | 77 | unchecked |  |
| removeLeftovers | 81 | unchecked |  |
| checkKeyring | 95 | unchecked |  |
| loginsFor | 96 | unchecked |  |
| password | 97 | unchecked |  |
| saveLogin | 98 | unchecked |  |
| removeLogin | 106 | unchecked |  |
| setNever | 107 | unchecked |  |
| strongPassword | 108 | unchecked |  |
| extensions | 121 | unchecked |  |
| onLoadFinished | 127 | unchecked |  |
| onUnloadFinished | 138 | unchecked |  |
| onUninstallFinished | 139 | unchecked |  |
| onTriggered | 143 | unchecked |  |
| addExtension | 149 | unchecked |  |
| loadExtensions | 161 | unchecked |  |
| removeExtension | 162 | unchecked |  |
| enableExtension | 168 | unchecked |  |
| extList | 174 | unchecked |  |
| storeId | 175 | unchecked |  |
| hasExtension | 176 | unchecked |  |
| myLanguage | 182 | unchecked |  |
| languageName | 183 | unchecked |  |
| translateTexts | 186 | unchecked |  |
| resolve | 223 | unchecked |  |
| host | 231 | unchecked |  |
| suggest | 232 | unchecked |  |
| isFav | 252 | unchecked |  |
| isMarked | 253 | unchecked |  |
| addFav | 254 | unchecked |  |
| addMark | 255 | unchecked |  |
| removeMark | 256 | unchecked |  |
| addFolder | 257 | unchecked |  |
| removeFolder | 258 | unchecked |  |
| inReading | 259 | unchecked |  |
| addReading | 260 | unchecked |  |
| removeReading | 261 | unchecked |  |
| markRead | 262 | unchecked |  |
| iconFor | 266 | unchecked |  |
| noteIcon | 267 | unchecked |  |
| site | 277 | unchecked |  |
| setSite | 278 | unchecked |  |
| visit | 288 | unchecked |  |
| clearHistory | 296 | unchecked |  |
| forget | 300 | unchecked |  |
| clearWebsiteData | 301 | unchecked |  |
| frequent | 303 | unchecked |  |
| onReadyChanged | 309 | unchecked |  |
| saveGroup | 318 | unchecked |  |
| removeGroup | 323 | unchecked |  |
| group | 324 | unchecked |  |
| saveSession | 326 | unchecked |  |
| addClosed | 328 | unchecked |  |
| takeClosed | 329 | unchecked |  |
| blockedWeek | 334 | unchecked |  |
| day | 341 | unchecked |  |
| count | 342 | unchecked |  |
| onTriggered | 351 | unchecked |  |
| agent | 364 | unchecked |  |
| Component.onCompleted | 376 | unchecked |  |
| onDownloadRequested | 388 | unchecked |  |
| allowInsecure | 410 | unchecked |  |
| applySynced | 415 | unchecked |  |
| download | 420 | unchecked |  |
| clearDownloads | 425 | unchecked |  |
| size | 427 | unchecked |  |

### shell/WebOverview.qml (2)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 69 | unchecked |  |
| onClicked | 90 | unchecked |  |

### shell/WebPage.qml (33)

| function | line | mark | note |
|---|---|---|---|
| load | 38 | unchecked |  |
| run | 39 | unchecked |  |
| runApart | 41 | unchecked |  |
| watchLogin | 44 | unchecked |  |
| gotLogin | 49 | unchecked |  |
| fillLogin | 55 | unchecked |  |
| fillStrong | 56 | unchecked |  |
| fillContact | 57 | unchecked |  |
| translate | 61 | unchecked |  |
| showOriginal | 91 | unchecked |  |
| toggleReader | 92 | unchecked |  |
| readerLook | 97 | unchecked |  |
| restyleReader | 98 | unchecked |  |
| setDark | 99 | unchecked |  |
| startHiding | 103 | unchecked |  |
| stopHiding | 104 | unchecked |  |
| showHidden | 105 | unchecked |  |
| setZoom | 106 | unchecked |  |
| find | 111 | unchecked |  |
| settle | 113 | unchecked |  |
| onTrackerBlocked | 132 | unchecked |  |
| onUrlChanged | 155 | unchecked |  |
| onIconChanged | 156 | unchecked |  |
| onLoadingChanged | 158 | unchecked |  |
| onFindTextFinished | 174 | unchecked |  |
| onJavaScriptConsoleMessage | 175 | unchecked |  |
| onFullScreenRequested | 186 | unchecked |  |
| onContextMenuRequested | 187 | unchecked |  |
| onCertificateError | 188 | unchecked |  |
| onPermissionRequested | 189 | unchecked |  |
| onJavaScriptDialogRequested | 190 | unchecked |  |
| onAuthenticationDialogRequested | 191 | unchecked |  |
| onRenderProcessTerminated | 192 | unchecked |  |

### shell/WebPanels.qml (40)

| function | line | mark | note |
|---|---|---|---|
| beginMark | 16 | unchecked |  |
| onClicked | 68 | unchecked |  |
| onPicked | 72 | unchecked |  |
| onClicked | 75 | unchecked |  |
| onClicked | 76 | unchecked |  |
| onClicked | 79 | unchecked |  |
| onClicked | 80 | unchecked |  |
| onClicked | 86 | unchecked |  |
| onClicked | 108 | unchecked |  |
| onClicked | 110 | unchecked |  |
| onClicked | 111 | unchecked |  |
| onClicked | 112 | unchecked |  |
| onClicked | 115 | unchecked |  |
| onClicked | 116 | unchecked |  |
| onClicked | 126 | unchecked |  |
| onClicked | 127 | unchecked |  |
| onClicked | 129 | unchecked |  |
| onClicked | 131 | unchecked |  |
| onClicked | 132 | unchecked |  |
| onClicked | 134 | unchecked |  |
| onClicked | 135 | unchecked |  |
| onClicked | 148 | unchecked |  |
| onClicked | 173 | unchecked |  |
| onClicked | 175 | unchecked |  |
| onClicked | 211 | unchecked |  |
| onClicked | 215 | unchecked |  |
| onClicked | 267 | unchecked |  |
| onClicked | 281 | unchecked |  |
| onClicked | 300 | unchecked |  |
| onClicked | 304 | unchecked |  |
| onClicked | 305 | unchecked |  |
| onClicked | 307 | unchecked |  |
| onClosed | 314 | unchecked |  |
| onClicked | 325 | unchecked |  |
| onClicked | 330 | unchecked |  |
| onWindowCloseRequested | 342 | unchecked |  |
| onNewWindowRequested | 343 | unchecked |  |
| onClicked | 364 | unchecked |  |
| onClicked | 368 | unchecked |  |
| onClicked | 386 | unchecked |  |

### shell/WebPip.qml (10)

| function | line | mark | note |
|---|---|---|---|
| begin | 30 | unchecked |  |
| end | 38 | unchecked |  |
| spot | 46 | unchecked |  |
| settle | 47 | unchecked |  |
| clock | 50 | unchecked |  |
| onPressed | 77 | unchecked |  |
| onPositionChanged | 78 | unchecked |  |
| onReleased | 85 | unchecked |  |
| onWheel | 91 | unchecked |  |
| onClicked | 118 | unchecked |  |

### shell/WebRun.qml (3)

| function | line | mark | note |
|---|---|---|---|
| onStarted | 18 | unchecked |  |
| onExited | 19 | unchecked |  |
| run | 22 | unchecked |  |

### shell/WebSettings.qml (18)

| function | line | mark | note |
|---|---|---|---|
| onVisibleChanged | 13 | unchecked |  |
| clear | 22 | unchecked |  |
| onClicked | 107 | unchecked |  |
| onClicked | 132 | unchecked |  |
| onDone | 165 | unchecked |  |
| onClicked | 178 | unchecked |  |
| onClicked | 179 | unchecked |  |
| onDone | 185 | unchecked |  |
| onClicked | 185 | unchecked |  |
| onClicked | 216 | unchecked |  |
| onDone | 257 | unchecked |  |
| onClicked | 257 | unchecked |  |
| onClicked | 259 | unchecked |  |
| onDone | 273 | unchecked |  |
| onClicked | 278 | unchecked |  |
| onClicked | 307 | unchecked |  |
| onClicked | 308 | unchecked |  |
| onClicked | 349 | unchecked |  |

### shell/WebSidebar.qml (12)

| function | line | mark | note |
|---|---|---|---|
| menuAt | 14 | unchecked |  |
| open | 15 | unchecked |  |
| dayName | 16 | unchecked |  |
| onClicked | 32 | unchecked |  |
| onPicked | 42 | unchecked |  |
| onClicked | 72 | unchecked |  |
| onAccepted | 83 | unchecked |  |
| onClicked | 99 | unchecked |  |
| onClicked | 138 | unchecked |  |
| onAccepted | 154 | unchecked |  |
| onClicked | 177 | unchecked |  |
| onClicked | 214 | unchecked |  |

### shell/WebStart.qml (5)

| function | line | mark | note |
|---|---|---|---|
| tint | 30 | unchecked |  |
| open | 31 | unchecked |  |
| known | 45 | unchecked |  |
| onClicked | 57 | unchecked |  |
| onClicked | 133 | unchecked |  |

### shell/WebSync.qml (7)

| function | line | mark | note |
|---|---|---|---|
| soon | 23 | unchecked |  |
| onReadyChanged | 26 | unchecked |  |
| place | 29 | unchecked |  |
| env | 30 | unchecked |  |
| setDavPassword | 38 | unchecked |  |
| now | 42 | unchecked |  |
| merge | 54 | unchecked |  |

### shell/WebWindow.qml (70)

| function | line | mark | note |
|---|---|---|---|
| openSettings | 21 | unchecked |  |
| startPip | 23 | unchecked |  |
| loginFocused | 28 | unchecked |  |
| pinCount | 90 | unchecked |  |
| makeTab | 92 | unchecked |  |
| setState | 93 | unchecked |  |
| ensurePage | 95 | unchecked |  |
| activate | 101 | unchecked |  |
| snap | 112 | unchecked |  |
| select | 118 | unchecked |  |
| newTab | 119 | unchecked |  |
| startAddress | 127 | unchecked |  |
| go | 128 | unchecked |  |
| closeTab | 136 | unchecked |  |
| drop | 149 | unchecked |  |
| closeOthers | 150 | unchecked |  |
| reopen | 151 | unchecked |  |
| moveTab | 152 | unchecked |  |
| pinTab | 157 | unchecked |  |
| duplicate | 162 | unchecked |  |
| arrange | 163 | unchecked |  |
| openRequest | 167 | unchecked |  |
| inspect | 175 | unchecked |  |
| serial | 183 | unchecked |  |
| persist | 184 | unchecked |  |
| pageLoaded | 191 | unchecked |  |
| fill | 192 | unchecked |  |
| switchGroup | 199 | unchecked |  |
| newGroup | 205 | unchecked |  |
| Component.onCompleted | 212 | unchecked |  |
| onTriggered | 226 | unchecked |  |
| copy | 233 | unchecked |  |
| say | 234 | unchecked |  |
| onExtensionResult | 236 | unchecked |  |
| focusAddress | 237 | unchecked |  |
| openPop | 238 | unchecked |  |
| addBookmark | 243 | unchecked |  |
| addReading | 244 | unchecked |  |
| exportPdf | 250 | unchecked |  |
| pdfDone | 256 | unchecked |  |
| savePage | 261 | unchecked |  |
| translate | 262 | unchecked |  |
| addToDock | 263 | unchecked |  |
| pageMenu | 274 | unchecked |  |
| tabMenu | 300 | unchecked |  |
| showMenu | 320 | unchecked |  |
| buildSugg | 323 | unchecked |  |
| pickSugg | 343 | unchecked |  |
| onActivated | 355 | unchecked |  |
| onActivated | 381 | unchecked |  |
| onActivated | 384 | unchecked |  |
| onActivated | 392 | unchecked |  |
| onPressed | 452 | unchecked |  |
| onPositionChanged | 453 | unchecked |  |
| onReleased | 454 | unchecked |  |
| onClicked | 455 | unchecked |  |
| onClicked | 526 | unchecked |  |
| slotX | 536 | unchecked |  |
| onClicked | 572 | unchecked |  |
| onAccepted | 595 | unchecked |  |
| onClicked | 649 | unchecked |  |
| onClicked | 668 | unchecked |  |
| onPositionChanged | 727 | unchecked |  |
| onClicked | 784 | unchecked |  |
| onClicked | 789 | unchecked |  |
| onClicked | 827 | unchecked |  |
| kindOf | 835 | unchecked |  |
| answer | 848 | unchecked |  |
| answer | 866 | unchecked |  |
| done | 939 | unchecked |  |

### shell/WidgetData.qml (66)

| function | line | mark | note |
|---|---|---|---|
| inUse | 20 | unchecked |  |
| want | 26 | unchecked |  |
| time | 33 | unchecked |  |
| onStreamFinished | 41 | unchecked |  |
| cityTime | 49 | unchecked |  |
| reminderWhen | 81 | unchecked |  |
| toggleReminder | 82 | unchecked |  |
| addReminder | 83 | unchecked |  |
| removeReminder | 84 | unchecked |  |
| noteTitle | 89 | unchecked |  |
| notePreview | 90 | unchecked |  |
| edited | 91 | unchecked |  |
| addNote | 95 | unchecked |  |
| setNote | 96 | unchecked |  |
| removeNote | 97 | unchecked |  |
| journalHead | 99 | unchecked |  |
| journalToday | 101 | unchecked |  |
| coming | 105 | unchecked |  |
| eventsOn | 109 | unchecked |  |
| dayWord | 110 | unchecked |  |
| addEvent | 115 | unchecked |  |
| removeEvent | 116 | unchecked |  |
| sticky | 121 | unchecked |  |
| newSticky | 122 | unchecked |  |
| setSticky | 123 | unchecked |  |
| timerLeft | 127 | unchecked |  |
| marks | 130 | unchecked |  |
| watchToggle | 141 | unchecked |  |
| watchReset | 142 | unchecked |  |
| watchLap | 143 | unchecked |  |
| onTimerRunningChanged | 147 | unchecked |  |
| player | 150 | unchecked |  |
| onTriggered | 156 | unchecked |  |
| batteries | 159 | unchecked |  |
| onStreamFinished | 190 | unchecked |  |
| uptimeText | 215 | unchecked |  |
| freeUp | 222 | unchecked |  |
| onLoaded | 231 | unchecked |  |
| onTriggered | 235 | unchecked |  |
| screenDay | 252 | unchecked |  |
| onStreamFinished | 266 | unchecked |  |
| setWifi | 273 | unchecked |  |
| setBt | 274 | unchecked |  |
| onStreamFinished | 281 | unchecked |  |
| onStreamFinished | 295 | unchecked |  |
| album | 297 | unchecked |  |
| relist | 302 | unchecked |  |
| wallStep | 322 | unchecked |  |
| open | 328 | unchecked |  |
| openUrl | 329 | unchecked |  |
| app | 330 | unchecked |  |
| get | 334 | unchecked |  |
| getJson | 339 | unchecked |  |
| onLoaded | 351 | unchecked |  |
| deg | 353 | unchecked |  |
| fetchWeather | 356 | unchecked |  |
| onWeatherCityChanged | 376 | unchecked |  |
| weatherHour | 379 | unchecked |  |
| turnOn | 403 | unchecked |  |
| turnOff | 404 | unchecked |  |
| refresh | 405 | unchecked |  |
| done | 406 | unchecked |  |
| feed | 410 | unchecked |  |
| onTriggered | 411 | unchecked |  |
| quote | 414 | unchecked |  |
| money | 419 | unchecked |  |

### shell/WidgetStore.qml (44)

| function | line | mark | note |
|---|---|---|---|
| setHidden | 35 | unchecked |  |
| onGalleryOpenChanged | 40 | unchecked |  |
| openGallery | 41 | unchecked |  |
| done | 42 | unchecked |  |
| expand | 45 | unchecked |  |
| collapse | 46 | unchecked |  |
| settle | 77 | unchecked |  |
| seed | 86 | unchecked |  |
| newId | 94 | unchecked |  |
| byId | 95 | unchecked |  |
| face | 97 | unchecked |  |
| change | 102 | unchecked |  |
| setData | 104 | unchecked |  |
| free | 113 | unchecked |  |
| snap | 124 | unchecked |  |
| firstFree | 146 | unchecked |  |
| add | 159 | unchecked |  |
| remove | 169 | unchecked |  |
| resize | 170 | unchecked |  |
| move | 175 | unchecked |  |
| arrange | 177 | unchecked |  |
| cardsOf | 188 | unchecked |  |
| stack | 189 | unchecked |  |
| turn | 196 | unchecked |  |
| unstack | 198 | unchecked |  |
| removeCard | 210 | unchecked |  |
| band | 219 | unchecked |  |
| used | 220 | unchecked |  |
| usesOf | 221 | unchecked |  |
| smartPick | 223 | unchecked |  |
| list | 232 | unchecked |  |
| setList | 233 | unchecked |  |
| gallery | 237 | unchecked |  |
| hide | 238 | unchecked |  |
| add | 239 | unchecked |  |
| remove | 240 | unchecked |  |
| resize | 241 | unchecked |  |
| expand | 242 | unchecked |  |
| collapse | 243 | unchecked |  |
| clear | 244 | unchecked |  |
| stack | 245 | unchecked |  |
| turn | 246 | unchecked |  |
| edit | 247 | unchecked |  |
| list | 248 | unchecked |  |

### shell/Widgets.qml (11)

| function | line | mark | note |
|---|---|---|---|
| onWidthChanged | 41 | unchecked |  |
| onHeightChanged | 42 | unchecked |  |
| sync | 47 | unchecked |  |
| onIdsChanged | 54 | unchecked |  |
| Component.onCompleted | 55 | unchecked |  |
| regions | 59 | unchecked |  |
| under | 69 | unchecked |  |
| held | 80 | unchecked |  |
| dropped | 81 | unchecked |  |
| onClicked | 177 | unchecked |  |
| tileMenu | 186 | unchecked |  |

### shell/WinShot.qml (3)

| function | line | mark | note |
|---|---|---|---|
| load | 10 | unchecked |  |
| onWinIdChanged | 16 | unchecked |  |
| onStampChanged | 18 | unchecked |  |

### shell/app-about.qml (5)

| function | line | mark | note |
|---|---|---|---|
| real | 26 | unchecked |  |
| model | 31 | unchecked |  |
| graphics | 39 | unchecked |  |
| onStreamFinished | 66 | unchecked |  |
| onClicked | 164 | unchecked |  |

### shell/app-activity.qml (18)

| function | line | mark | note |
|---|---|---|---|
| energy | 29 | unchecked |  |
| bytes | 30 | unchecked |  |
| clock | 37 | unchecked |  |
| columns | 42 | unchecked |  |
| shown | 51 | unchecked |  |
| sortBy | 59 | unchecked |  |
| end | 63 | unchecked |  |
| rowMenu | 69 | unchecked |  |
| onRead | 81 | unchecked |  |
| Keys.onPressed | 97 | unchecked |  |
| onPicked | 116 | unchecked |  |
| onClicked | 165 | unchecked |  |
| onDoubleClicked | 166 | unchecked |  |
| pairs | 177 | unchecked |  |
| onPaint | 210 | unchecked |  |
| ask | 235 | unchecked |  |
| onClicked | 244 | unchecked |  |
| onClicked | 245 | unchecked |  |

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

### shell/app-calendar.qml (30)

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
| (whole file) | 1 | unchecked |  |

### shell/app-clock.qml (47)

| function | line | mark | note |
|---|---|---|---|
| set | 22 | unchecked |  |
| onStreamFinished | 53 | unchecked |  |
| onTriggered | 58 | unchecked |  |
| offOf | 60 | unchecked |  |
| cityDate | 61 | unchecked |  |
| secsOfDay | 62 | unchecked |  |
| clockText | 63 | unchecked |  |
| ampm | 67 | unchecked |  |
| dayWord | 68 | unchecked |  |
| repeatText | 82 | unchecked |  |
| saveAlarm | 90 | unchecked |  |
| live | 98 | unchecked |  |
| dropAlarm | 105 | unchecked |  |
| startTimer | 106 | unchecked |  |
| patchTimer | 114 | unchecked |  |
| toggleTimer | 115 | unchecked |  |
| dropTimer | 119 | unchecked |  |
| leftOf | 120 | unchecked |  |
| sweep | 122 | unchecked |  |
| span | 123 | unchecked |  |
| spanWords | 129 | unchecked |  |
| daemon | 133 | unchecked |  |
| Component.onCompleted | 134 | unchecked |  |
| readRing | 146 | unchecked |  |
| stopRing | 147 | unchecked |  |
| swToggle | 158 | unchecked |  |
| swLap | 162 | unchecked |  |
| swText | 166 | unchecked |  |
| setTo | 216 | unchecked |  |
| onTextEdited | 225 | unchecked |  |
| Keys.onPressed | 261 | unchecked |  |
| px | 292 | unchecked |  |
| py | 293 | unchecked |  |
| onPaint | 311 | unchecked |  |
| onReleased | 384 | unchecked |  |
| onClicked | 427 | unchecked |  |
| onClicked | 620 | unchecked |  |
| edit | 631 | unchecked |  |
| patch | 636 | unchecked |  |
| onClicked | 667 | unchecked |  |
| onPicked | 675 | unchecked |  |
| onClicked | 684 | unchecked |  |
| onClicked | 688 | unchecked |  |
| onClicked | 712 | unchecked |  |
| onPicked | 723 | unchecked |  |
| onClicked | 729 | unchecked |  |
| addNew | 754 | unchecked |  |

### shell/app-emoji.qml (12)

| function | line | mark | note |
|---|---|---|---|
| say | 28 | unchecked |  |
| keep | 31 | unchecked |  |
| find | 32 | unchecked |  |
| shown | 33 | unchecked |  |
| pick | 50 | unchecked |  |
| toggleFav | 56 | unchecked |  |
| searchGifs | 63 | unchecked |  |
| pickGif | 85 | unchecked |  |
| onEdited | 100 | unchecked |  |
| onAccepted | 101 | unchecked |  |
| onClicked | 136 | unchecked |  |
| onClicked | 185 | unchecked |  |

### shell/app-files.qml (75)

| function | line | mark | note |
|---|---|---|---|
| remember | 39 | unchecked |  |
| tagColor | 47 | unchecked |  |
| setTag | 48 | unchecked |  |
| showView | 49 | unchecked |  |
| saveSearch | 51 | unchecked |  |
| name | 54 | unchecked |  |
| dirOf | 55 | unchecked |  |
| setTab | 56 | unchecked |  |
| go | 57 | unchecked |  |
| goBack | 63 | unchecked |  |
| goFwd | 64 | unchecked |  |
| newTab | 65 | unchecked |  |
| closeTab | 66 | unchecked |  |
| isApp | 67 | unchecked |  |
| shown | 71 | unchecked |  |
| emptyTrash | 73 | unchecked |  |
| isArchive | 74 | unchecked |  |
| open | 76 | unchecked |  |
| undo | 81 | unchecked |  |
| invert | 82 | unchecked |  |
| openSel | 83 | unchecked |  |
| isDirPath | 84 | unchecked |  |
| op | 85 | unchecked |  |
| newFolder | 86 | unchecked |  |
| toTrash | 91 | unchecked |  |
| deleteNow | 92 | unchecked |  |
| copy | 93 | unchecked |  |
| paste | 94 | unchecked |  |
| rename | 95 | unchecked |  |
| pin | 100 | unchecked |  |
| unpin | 101 | unchecked |  |
| pick | 102 | unchecked |  |
| step | 111 | unchecked |  |
| size | 118 | unchecked |  |
| ext | 119 | unchecked |  |
| kind | 120 | unchecked |  |
| isImage | 125 | unchecked |  |
| isText | 126 | unchecked |  |
| itemMenu | 127 | unchecked |  |
| spaceMenu | 151 | unchecked |  |
| names | 170 | unchecked |  |
| paths | 171 | unchecked |  |
| onStreamFinished | 190 | unchecked |  |
| onActivated | 236 | unchecked |  |
| onActivated | 238 | unchecked |  |
| onActivated | 239 | unchecked |  |
| onActivated | 240 | unchecked |  |
| onActivated | 241 | unchecked |  |
| onActivated | 244 | unchecked |  |
| onClicked | 349 | unchecked |  |
| onClicked | 404 | unchecked |  |
| onClicked | 413 | unchecked |  |
| Keys.onEscapePressed | 426 | unchecked |  |
| onPathChanged | 427 | unchecked |  |
| onClicked | 452 | unchecked |  |
| onClicked | 471 | unchecked |  |
| onClicked | 481 | unchecked |  |
| onDoubleClicked | 487 | unchecked |  |
| Component.onCompleted | 497 | unchecked |  |
| onAccepted | 498 | unchecked |  |
| Keys.onEscapePressed | 499 | unchecked |  |
| onClicked | 560 | unchecked |  |
| chain | 593 | unchecked |  |
| onClicked | 627 | unchecked |  |
| onClicked | 691 | unchecked |  |
| Component.onCompleted | 706 | unchecked |  |
| onAccepted | 707 | unchecked |  |
| onStreamFinished | 717 | unchecked |  |
| onLookChanged | 729 | unchecked |  |
| onMoved | 738 | unchecked |  |
| onClicked | 746 | unchecked |  |
| onStreamFinished | 763 | unchecked |  |
| onClicked | 828 | unchecked |  |
| onClicked | 833 | unchecked |  |
| onClicked | 863 | unchecked |  |

### shell/app-fileshare.qml (9)

| function | line | mark | note |
|---|---|---|---|
| note | 24 | unchecked |  |
| send | 25 | unchecked |  |
| add | 26 | unchecked |  |
| drop | 27 | unchecked |  |
| launch | 29 | unchecked |  |
| onRead | 36 | unchecked |  |
| onPaint | 71 | unchecked |  |
| onQrChanged | 78 | unchecked |  |
| onDropped | 109 | unchecked |  |

### shell/app-localsend.qml (11)

| function | line | mark | note |
|---|---|---|---|
| tell | 27 | unchecked |  |
| add | 28 | unchecked |  |
| name | 29 | unchecked |  |
| size | 30 | unchecked |  |
| heard | 31 | unchecked |  |
| onExited | 52 | unchecked |  |
| onDropped | 71 | unchecked |  |
| onAccepted | 118 | unchecked |  |
| onPicked | 121 | unchecked |  |
| onPicked | 139 | unchecked |  |
| onPicked | 140 | unchecked |  |

### shell/app-notes.qml (91)

| function | line | mark | note |
|---|---|---|---|
| tags | 54 | unchecked |  |
| matches | 74 | unchecked |  |
| group | 83 | unchecked |  |
| rows | 91 | unchecked |  |
| lines | 99 | unchecked |  |
| titleOf | 100 | unchecked |  |
| restOf | 101 | unchecked |  |
| when | 102 | unchecked |  |
| count | 106 | unchecked |  |
| setItems | 111 | unchecked |  |
| setExtra | 112 | unchecked |  |
| patch | 113 | unchecked |  |
| flush | 116 | unchecked |  |
| open | 131 | unchecked |  |
| openFirst | 149 | unchecked |  |
| pick | 150 | unchecked |  |
| add | 154 | unchecked |  |
| remove | 165 | unchecked |  |
| recover | 173 | unchecked |  |
| forget | 182 | unchecked |  |
| purge | 186 | unchecked |  |
| togglePin | 187 | unchecked |  |
| move | 188 | unchecked |  |
| duplicate | 189 | unchecked |  |
| okName | 195 | unchecked |  |
| newFolder | 196 | unchecked |  |
| renameFolder | 199 | unchecked |  |
| removeFolder | 207 | unchecked |  |
| tell | 212 | unchecked |  |
| moveMenu | 215 | unchecked |  |
| noteMenu | 219 | unchecked |  |
| folderMenu | 246 | unchecked |  |
| trashMenu | 249 | unchecked |  |
| fileName | 254 | unchecked |  |
| shareMenu | 259 | unchecked |  |
| mail | 277 | unchecked |  |
| shareFile | 285 | unchecked |  |
| exportAs | 290 | unchecked |  |
| printNote | 302 | unchecked |  |
| onExited | 311 | unchecked |  |
| on | 315 | unchecked |  |
| table | 317 | unchecked |  |
| tableItems | 323 | unchecked |  |
| attach | 327 | unchecked |  |
| pageMenu | 332 | unchecked |  |
| launch | 340 | unchecked |  |
| takeInbox | 342 | unchecked |  |
| format | 357 | unchecked |  |
| onStateChanged | 364 | unchecked |  |
| onEdited | 365 | unchecked |  |
| load | 371 | unchecked |  |
| onItemsChanged | 382 | unchecked |  |
| onExtraChanged | 383 | unchecked |  |
| onTriggered | 388 | unchecked |  |
| onActivated | 394 | unchecked |  |
| onActivated | 395 | unchecked |  |
| onActivated | 414 | unchecked |  |
| onClicked | 455 | unchecked |  |
| onPressed | 519 | unchecked |  |
| onPositionChanged | 520 | unchecked |  |
| onReleased | 528 | unchecked |  |
| onClicked | 533 | unchecked |  |
| onClicked | 600 | unchecked |  |
| onClicked | 611 | unchecked |  |
| onClicked | 613 | unchecked |  |
| onTextChanged | 629 | unchecked |  |
| onDropped | 647 | unchecked |  |
| reveal | 662 | unchecked |  |
| onWheel | 669 | unchecked |  |
| onClicked | 682 | unchecked |  |
| onCursorPositionChanged | 694 | unchecked |  |
| land | 698 | unchecked |  |
| charAt | 700 | unchecked |  |
| onPointChanged | 712 | unchecked |  |
| onTapped | 717 | unchecked |  |
| onDoubleTapped | 718 | unchecked |  |
| onTapped | 722 | unchecked |  |
| Keys.onPressed | 727 | unchecked |  |
| first | 744 | unchecked |  |
| last | 745 | unchecked |  |
| onPressed | 779 | unchecked |  |
| onClicked | 822 | unchecked |  |
| onClicked | 899 | unchecked |  |
| go | 927 | unchecked |  |
| accept | 928 | unchecked |  |
| onClicked | 961 | unchecked |  |
| onClicked | 985 | unchecked |  |
| onSheetChanged | 1010 | unchecked |  |
| accept | 1021 | unchecked |  |
| dismiss | 1022 | unchecked |  |
| onClicked | 1081 | unchecked |  |

### shell/app-pcmanager.qml (23)

| function | line | mark | note |
|---|---|---|---|
| say | 34 | unchecked |  |
| setBusy | 36 | unchecked |  |
| size | 37 | unchecked |  |
| onStreamFinished | 44 | unchecked |  |
| start | 70 | unchecked |  |
| read | 71 | unchecked |  |
| boost | 79 | unchecked |  |
| clean | 80 | unchecked |  |
| ask | 84 | unchecked |  |
| launch | 86 | unchecked |  |
| onExited | 90 | unchecked |  |
| run | 92 | unchecked |  |
| onStreamFinished | 101 | unchecked |  |
| onPageChanged | 114 | unchecked |  |
| onCurrentChanged | 191 | unchecked |  |
| onClicked | 271 | unchecked |  |
| onClicked | 289 | unchecked |  |
| onToggled | 408 | unchecked |  |
| onClicked | 420 | unchecked |  |
| onClicked | 421 | unchecked |  |
| onClicked | 468 | unchecked |  |
| onClicked | 469 | unchecked |  |
| onClicked | 498 | unchecked |  |

### shell/app-phone.qml (4)

| function | line | mark | note |
|---|---|---|---|
| refresh | 22 | unchecked |  |
| set | 23 | unchecked |  |
| act | 24 | unchecked |  |
| onStreamFinished | 31 | unchecked |  |

### shell/app-photos.qml (65)

| function | line | mark | note |
|---|---|---|---|
| say | 43 | unchecked |  |
| keep | 46 | unchecked |  |
| Component.onCompleted | 50 | unchecked |  |
| onStreamFinished | 64 | unchecked |  |
| scan | 71 | unchecked |  |
| onExited | 73 | unchecked |  |
| onExited | 81 | unchecked |  |
| run | 83 | unchecked |  |
| launch | 85 | unchecked |  |
| count | 89 | unchecked |  |
| inSection | 90 | unchecked |  |
| monthOf | 98 | unchecked |  |
| shown | 99 | unchecked |  |
| isFav | 110 | unchecked |  |
| isVideo | 111 | unchecked |  |
| size | 112 | unchecked |  |
| pick | 113 | unchecked |  |
| toggleFav | 120 | unchecked |  |
| addToAlbum | 125 | unchecked |  |
| removeFromAlbum | 129 | unchecked |  |
| newAlbum | 130 | unchecked |  |
| remove | 134 | unchecked |  |
| askRemove | 143 | unchecked |  |
| bring | 144 | unchecked |  |
| exportTo | 145 | unchecked |  |
| menuFor | 146 | unchecked |  |
| onActivated | 190 | unchecked |  |
| onActivated | 191 | unchecked |  |
| Keys.onPressed | 196 | unchecked |  |
| onClicked | 234 | unchecked |  |
| onClicked | 260 | unchecked |  |
| onPicked | 285 | unchecked |  |
| onClicked | 288 | unchecked |  |
| onClicked | 289 | unchecked |  |
| onClicked | 312 | unchecked |  |
| rows | 331 | unchecked |  |
| onClicked | 381 | unchecked |  |
| onPressed | 412 | unchecked |  |
| show | 443 | unchecked |  |
| shut | 450 | unchecked |  |
| step | 451 | unchecked |  |
| playPause | 452 | unchecked |  |
| onWheel | 485 | unchecked |  |
| set | 511 | unchecked |  |
| onPositionChanged | 524 | unchecked |  |
| onPositionChanged | 542 | unchecked |  |
| onPositionChanged | 555 | unchecked |  |
| begin | 635 | unchecked |  |
| change | 636 | unchecked |  |
| draw | 638 | unchecked |  |
| finish | 648 | unchecked |  |
| cancel | 653 | unchecked |  |
| done | 654 | unchecked |  |
| onExited | 664 | unchecked |  |
| onClicked | 673 | unchecked |  |
| onClicked | 756 | unchecked |  |
| onClicked | 773 | unchecked |  |
| pictureFrom | 790 | unchecked |  |
| start | 791 | unchecked |  |
| stop | 792 | unchecked |  |
| next | 793 | unchecked |  |
| onDropped | 809 | unchecked |  |
| onClicked | 825 | unchecked |  |
| onClicked | 835 | unchecked |  |
| make | 843 | unchecked |  |

### shell/app-preview.qml (53)

| function | line | mark | note |
|---|---|---|---|
| say | 36 | unchecked |  |
| isPdf | 39 | unchecked |  |
| blank | 40 | unchecked |  |
| onStreamFinished | 47 | unchecked |  |
| load | 58 | unchecked |  |
| Component.onCompleted | 66 | unchecked |  |
| remember | 69 | unchecked |  |
| undo | 70 | unchecked |  |
| redo | 71 | unchecked |  |
| patch | 72 | unchecked |  |
| rotate | 73 | unchecked |  |
| flip | 74 | unchecked |  |
| addMark | 75 | unchecked |  |
| applyCrop | 76 | unchecked |  |
| movePage | 83 | unchecked |  |
| dropPage | 84 | unchecked |  |
| shownW | 86 | unchecked |  |
| shownH | 87 | unchecked |  |
| render | 92 | unchecked |  |
| renderNext | 93 | unchecked |  |
| onTriggered | 100 | unchecked |  |
| onExited | 107 | unchecked |  |
| run | 108 | unchecked |  |
| exportTo | 109 | unchecked |  |
| reduceTo | 114 | unchecked |  |
| printAll | 118 | unchecked |  |
| paintMarks | 122 | unchecked |  |
| onPaint | 190 | unchecked |  |
| Keys.onPressed | 211 | unchecked |  |
| onClicked | 247 | unchecked |  |
| onClicked | 273 | unchecked |  |
| onClicked | 313 | unchecked |  |
| zoomBy | 351 | unchecked |  |
| at | 376 | unchecked |  |
| onPressed | 377 | unchecked |  |
| onPositionChanged | 388 | unchecked |  |
| onReleased | 393 | unchecked |  |
| reset | 403 | unchecked |  |
| commit | 404 | unchecked |  |
| onPressed | 431 | unchecked |  |
| onPositionChanged | 432 | unchecked |  |
| onPositionChanged | 447 | unchecked |  |
| place | 475 | unchecked |  |
| commit | 476 | unchecked |  |
| onMoved | 502 | unchecked |  |
| onDropped | 521 | unchecked |  |
| onClicked | 536 | unchecked |  |
| onClicked | 550 | unchecked |  |
| onPaint | 567 | unchecked |  |
| onPressed | 570 | unchecked |  |
| onPositionChanged | 571 | unchecked |  |
| onClicked | 575 | unchecked |  |
| onClicked | 581 | unchecked |  |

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
| tick | 46 | ok |  |
| add | 57 | ok |  |
| setLists | 63 | ok |  |
| deleteList | 64 | ok |  |
| itemMenu | 68 | ok |  |
| addList | 79 | ok |  |
| onClicked | 103 | ok |  |
| onClicked | 113 | ok |  |
| onAccepted | 130 | ok |  |
| onClicked | 164 | ok |  |
| onAccepted | 197 | ok |  |
| edit | 208 | ok |  |
| done | 209 | ok |  |

### shell/app-sheets.qml (58)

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
| note | 20 | unchecked |  |
| sync | 21 | unchecked |  |
| read | 25 | unchecked |  |
| write | 32 | unchecked |  |
| change | 36 | unchecked |  |
| add | 41 | unchecked |  |
| remove | 45 | unchecked |  |
| launch | 51 | unchecked |  |
| Component.onCompleted | 62 | unchecked |  |
| refresh | 91 | unchecked |  |
| Component.onCompleted | 102 | unchecked |  |
| stash | 104 | unchecked |  |
| toggle | 111 | unchecked |  |
| resize | 119 | unchecked |  |
| list | 121 | unchecked |  |
| send | 135 | unchecked |  |
| close | 139 | unchecked |  |
| Component.onCompleted | 148 | unchecked |  |
| onClicked | 169 | unchecked |  |
| follow | 187 | unchecked |  |
| Keys.onPressed | 199 | unchecked |  |
| onTapped | 215 | unchecked |  |

### shell/app-teleprompter.qml (18)

| function | line | mark | note |
|---|---|---|---|
| keep | 49 | unchecked |  |
| clock | 50 | unchecked |  |
| play | 51 | unchecked |  |
| faster | 57 | unchecked |  |
| bigger | 58 | unchecked |  |
| edit | 59 | unchecked |  |
| done | 60 | unchecked |  |
| quit | 61 | unchecked |  |
| onTriggered | 63 | unchecked |  |
| onTriggered | 66 | unchecked |  |
| Component.onCompleted | 69 | unchecked |  |
| Keys.onPressed | 89 | unchecked |  |
| onClicked | 127 | unchecked |  |
| onCursorRectangleChanged | 145 | unchecked |  |
| onHit | 171 | unchecked |  |
| onHit | 177 | unchecked |  |
| onHit | 178 | unchecked |  |
| onLoaded | 189 | unchecked |  |

### shell/app-terminal.qml (31)

| function | line | mark | note |
|---|---|---|---|
| keep | 23 | unchecked |  |
| newTab | 47 | unchecked |  |
| closeTab | 48 | unchecked |  |
| launch | 55 | unchecked |  |
| onStreamFinished | 59 | unchecked |  |
| Keys.onPressed | 68 | unchecked |  |
| type | 161 | unchecked |  |
| refresh | 162 | unchecked |  |
| scrollBy | 163 | unchecked |  |
| clear | 164 | unchecked |  |
| selectAll | 165 | unchecked |  |
| selected | 166 | unchecked |  |
| order | 167 | unchecked |  |
| copy | 168 | unchecked |  |
| paste | 169 | unchecked |  |
| cellAt | 174 | unchecked |  |
| keySeq | 176 | unchecked |  |
| onTriggered | 212 | unchecked |  |
| onRead | 217 | unchecked |  |
| onLookChanged | 230 | unchecked |  |
| onFontSizeChanged | 230 | unchecked |  |
| onPaint | 236 | unchecked |  |
| onPressed | 305 | unchecked |  |
| onPositionChanged | 317 | unchecked |  |
| onDoubleClicked | 318 | unchecked |  |
| onWheel | 326 | unchecked |  |
| show | 342 | unchecked |  |
| hide | 343 | unchecked |  |
| go | 344 | unchecked |  |
| onEdited | 362 | unchecked |  |
| onClicked | 382 | unchecked |  |

### shell/app-textedit.qml (32)

| function | line | mark | note |
|---|---|---|---|
| isPlain | 32 | ok |  |
| openPath | 33 | ok |  |
| save | 38 | fixed | after cancelling the save panel on close, a later save quit the app |
| saveAs | 42 | ok |  |
| saveTo | 45 | ok |  |
| makePlain | 50 | ok |  |
| say | 62 | ok |  |
| sel | 66 | ok |  |
| toggle | 67 | ok |  |
| setSize | 75 | ok |  |
| setFamily | 76 | ok |  |
| setInk | 77 | ok |  |
| setAlign | 78 | ok |  |
| bullets | 79 | ok |  |
| find | 92 | ok |  |
| replaceOne | 103 | ok |  |
| replaceAll | 107 | fixed | overlapping matches |
| words | 114 | ok |  |
| onActivated | 145 | ok |  |
| onActivated | 156 | ok |  |
| onClicked | 166 | ok |  |
| onClicked | 186 | ok |  |
| onClicked | 190 | ok |  |
| onClicked | 233 | ok |  |
| onCursorRectangleChanged | 270 | ok |  |
| onClicked | 277 | ok |  |
| onClicked | 281 | ok |  |
| onClicked | 324 | ok |  |
| run | 342 | ok |  |
| next | 347 | ok |  |
| onExited | 354 | ok |  |
| onClicked | 385 | ok |  |

### shell/app-voicememos.qml (37)

| function | line | mark | note |
|---|---|---|---|
| say | 36 | unchecked |  |
| put | 39 | unchecked |  |
| fileOf | 40 | unchecked |  |
| clock | 41 | unchecked |  |
| stamp | 42 | unchecked |  |
| onExited | 48 | unchecked |  |
| run | 50 | unchecked |  |
| launch | 52 | unchecked |  |
| onStreamFinished | 59 | unchecked |  |
| readWave | 67 | unchecked |  |
| onCurrentChanged | 68 | unchecked |  |
| onRead | 80 | unchecked |  |
| onExited | 86 | unchecked |  |
| record | 89 | unchecked |  |
| pauseRecording | 107 | unchecked |  |
| finishRecording | 108 | unchecked |  |
| remove | 110 | unchecked |  |
| duplicate | 115 | unchecked |  |
| enhance | 119 | unchecked |  |
| transcribe | 124 | unchecked |  |
| applyTrim | 132 | unchecked |  |
| menuFor | 136 | unchecked |  |
| onPositionChanged | 158 | unchecked |  |
| Keys.onPressed | 170 | unchecked |  |
| onClicked | 189 | unchecked |  |
| onClicked | 209 | unchecked |  |
| onClicked | 238 | unchecked |  |
| onClicked | 257 | unchecked |  |
| onClicked | 274 | unchecked |  |
| onEditingFinished | 290 | unchecked |  |
| Keys.onEscapePressed | 291 | unchecked |  |
| seek | 320 | unchecked |  |
| onPositionChanged | 334 | unchecked |  |
| onClicked | 364 | unchecked |  |
| onClicked | 374 | unchecked |  |
| onClicked | 378 | unchecked |  |
| make | 416 | unchecked |  |

### shell/app-weather.qml (31)

| function | line | mark | note |
|---|---|---|---|
| set | 19 | unchecked |  |
| key | 32 | unchecked |  |
| feed | 33 | unchecked |  |
| get | 35 | unchecked |  |
| put | 40 | unchecked |  |
| load | 41 | unchecked |  |
| refresh | 54 | unchecked |  |
| Component.onCompleted | 56 | unchecked |  |
| zoneCity | 68 | unchecked |  |
| share | 72 | unchecked |  |
| addCity | 78 | unchecked |  |
| removeCity | 83 | unchecked |  |
| deg | 86 | unchecked |  |
| speed | 87 | unchecked |  |
| kind | 88 | unchecked |  |
| words | 89 | unchecked |  |
| hourText | 95 | unchecked |  |
| timeText | 96 | unchecked |  |
| localTime | 97 | unchecked |  |
| compass | 98 | unchecked |  |
| aqiWord | 99 | unchecked |  |
| uvWord | 100 | unchecked |  |
| sky | 102 | unchecked |  |
| Keys.onPressed | 182 | unchecked |  |
| onCurrentChanged | 253 | unchecked |  |
| t | 363 | unchecked |  |
| onEdited | 439 | unchecked |  |
| onAccepted | 440 | unchecked |  |
| onTriggered | 441 | unchecked |  |
| onClicked | 463 | unchecked |  |
| onClicked | 477 | unchecked |  |

### shell/app-web.qml (16)

| function | line | mark | note |
|---|---|---|---|
| syncProfiles | 18 | unchecked |  |
| onProfilesChanged | 25 | unchecked |  |
| dataFor | 31 | unchecked |  |
| onProfileRemoved | 39 | unchecked |  |
| onTriggered | 50 | unchecked |  |
| openWindow | 51 | unchecked |  |
| closeWindow | 61 | unchecked |  |
| front | 67 | unchecked |  |
| onReadyChanged | 93 | unchecked |  |
| begin | 94 | unchecked |  |
| open | 108 | unchecked |  |
| window | 113 | unchecked |  |
| secret | 114 | unchecked |  |
| webapp | 115 | unchecked |  |
| extension | 117 | unchecked |  |
| option | 119 | unchecked |  |

### shell/app-welcome.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/controls/WButton.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/controls/WCheckbox.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 45 | unchecked |  |

### shell/controls/WColorWell.qml (6)

| function | line | mark | note |
|---|---|---|---|
| onPaint | 20 | unchecked |  |
| hex | 35 | unchecked |  |
| show | 36 | unchecked |  |
| set | 48 | unchecked |  |
| at | 76 | unchecked |  |
| at | 89 | unchecked |  |

### shell/controls/WField.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/controls/WKeys.qml (2)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 30 | unchecked |  |
| Keys.onPressed | 31 | unchecked |  |

### shell/controls/WPopUp.qml (10)

| function | line | mark | note |
|---|---|---|---|
| at | 16 | unchecked |  |
| onClicked | 53 | unchecked |  |
| Keys.onSpacePressed | 55 | unchecked |  |
| Keys.onDownPressed | 56 | unchecked |  |
| show | 58 | unchecked |  |
| close | 76 | unchecked |  |
| choose | 77 | unchecked |  |
| widest | 83 | unchecked |  |
| Keys.onUpPressed | 96 | unchecked |  |
| Keys.onDownPressed | 97 | unchecked |  |

### shell/controls/WRadio.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 41 | unchecked |  |

### shell/controls/WSegmented.qml (2)

| function | line | mark | note |
|---|---|---|---|
| at | 13 | unchecked |  |
| widest | 24 | unchecked |  |

### shell/controls/WSlider.qml (5)

| function | line | mark | note |
|---|---|---|---|
| set | 89 | unchecked |  |
| onPressed | 90 | unchecked |  |
| onPositionChanged | 91 | unchecked |  |
| Keys.onLeftPressed | 94 | unchecked |  |
| Keys.onRightPressed | 95 | unchecked |  |

### shell/controls/WStepper.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/controls/WSwitch.qml (7)

| function | line | mark | note |
|---|---|---|---|
| wake | 38 | unchecked |  |
| onTriggered | 48 | unchecked |  |
| mix | 70 | unchecked |  |
| onPressed | 132 | unchecked |  |
| onPositionChanged | 133 | unchecked |  |
| onReleased | 138 | unchecked |  |
| onCanceled | 143 | unchecked |  |

### shell/lib/BatteryLog.js (5)

| function | line | mark | note |
|---|---|---|---|
| add | 6 | ok |  |
| merge | 13 | ok |  |
| levels | 19 | ok |  |
| usage | 30 | ok |  |
| lastCharge | 39 | ok |  |

### shell/lib/Calc.js (14)

| function | line | mark | note |
|---|---|---|---|
| factorial | 4 | ok |  |
| evaluate | 13 | fixed | 2e+5 read as 2x(e)+5 |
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

### shell/lib/Dates.js (20)

| function | line | mark | note |
|---|---|---|---|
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
| toIcs | 133 | fixed | deleted days came back after export |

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
| (whole file) | 1 | unchecked |  |

### shell/lib/IslandPages.js (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/lib/Keys.js (3)

| function | line | mark | note |
|---|---|---|---|
| text | 11 | unchecked |  |
| number | 27 | unchecked |  |
| fits | 32 | unchecked |  |

### shell/lib/Lyrics.js (1)

| function | line | mark | note |
|---|---|---|---|
| parse | 4 | unchecked |  |

### shell/lib/Round.js (4)

| function | line | mark | note |
|---|---|---|---|
| parse | 11 | unchecked |  |
| f | 49 | unchecked |  |
| write | 51 | unchecked |  |
| path | 83 | unchecked |  |

### shell/lib/ScreenTime.js (6)

| function | line | mark | note |
|---|---|---|---|
| key | 4 | unchecked |  |
| add | 6 | unchecked |  |
| seconds | 17 | unchecked |  |
| total | 18 | unchecked |  |
| apps | 19 | unchecked |  |
| text | 23 | unchecked |  |

### shell/lib/SettingsPages.js (9)

| function | line | mark | note |
|---|---|---|---|
| entry | 641 | unchecked |  |
| face | 642 | unchecked |  |
| page | 647 | unchecked |  |
| title | 648 | unchecked |  |
| parentOf | 654 | unchecked |  |
| rootOf | 658 | unchecked |  |
| path | 660 | unchecked |  |
| search | 662 | unchecked |  |
| hit | 665 | unchecked |  |

### shell/lib/SiriLocal.js (7)

| function | line | mark | note |
|---|---|---|---|
| num | 8 | ok |  |
| duration | 10 | fixed | one and a half hours set 30 minutes |
| words | 23 | ok |  |
| said | 31 | ok |  |
| level | 33 | ok |  |
| onOff | 42 | ok |  |
| handle | 45 | fixed | reminders and notes were lower-cased |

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
| find | 22 | unchecked |  |
| place | 32 | unchecked |  |
| dayOfYear | 36 | unchecked |  |
| times | 39 | unchecked |  |
| part | 52 | unchecked |  |
| clock | 70 | unchecked |  |

### shell/lib/Term.js (3)

| function | line | mark | note |
|---|---|---|---|
| Term | 5 | unchecked |  |
| colour | 211 | unchecked |  |
| create | 242 | unchecked |  |

### shell/lib/WebScripts.js (17)

| function | line | mark | note |
|---|---|---|---|
| __wf | 6 | unchecked |  |
| readerCss | 13 | unchecked |  |
| readerShow | 27 | unchecked |  |
| readerStyle | 44 | unchecked |  |
| lum | 50 | unchecked |  |
| sel | 61 | unchecked |  |
| mv | 63 | unchecked |  |
| ck | 65 | unchecked |  |
| ky | 66 | unchecked |  |
| hideApply | 70 | unchecked |  |
| setField | 114 | unchecked |  |
| loginFill | 116 | unchecked |  |
| strongFill | 127 | unchecked |  |
| contactFill | 132 | unchecked |  |
| trApply | 159 | unchecked |  |
| trTitle | 163 | unchecked |  |
| pipSeek | 187 | unchecked |  |

### shell/lib/Widgets.js (22)

| function | line | mark | note |
|---|---|---|---|
| info | 71 | unchecked |  |
| known | 72 | unchecked |  |
| name | 73 | unchecked |  |
| family | 74 | unchecked |  |
| w | 78 | unchecked |  |
| h | 79 | unchecked |  |
| pad | 84 | unchecked |  |
| mmss | 85 | unchecked |  |
| span | 90 | unchecked |  |
| speed | 91 | unchecked |  |
| gb | 92 | unchecked |  |
| clock | 93 | unchecked |  |
| ampm | 97 | unchecked |  |
| dayKey | 100 | unchecked |  |
| condition | 103 | unchecked |  |
| skyKind | 107 | unchecked |  |
| skyColors | 111 | unchecked |  |
| evaluate | 144 | unchecked |  |
| peek | 149 | unchecked |  |
| num | 150 | unchecked |  |
| term | 156 | unchecked |  |
| sum | 157 | unchecked |  |

### shell/settings/PageAbout.qml (1)

| function | line | mark | note |
|---|---|---|---|
| since | 14 | unchecked |  |

### shell/settings/PageAddress.qml (3)

| function | line | mark | note |
|---|---|---|---|
| fill | 17 | unchecked |  |
| onToggled | 31 | unchecked |  |
| onToggled | 48 | unchecked |  |

### shell/settings/PageAdvanced.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/settings/PageAndroid.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/settings/PageAppearance.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 45 | unchecked |  |

### shell/settings/PageBackup.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/settings/PageBarOrder.qml (1)

| function | line | mark | note |
|---|---|---|---|
| move | 19 | unchecked |  |

### shell/settings/PageBattery.qml (4)

| function | line | mark | note |
|---|---|---|---|
| span | 19 | unchecked |  |
| samples | 56 | unchecked |  |
| edges | 62 | unchecked |  |
| stamp | 71 | unchecked |  |

### shell/settings/PageBluetooth.qml (3)

| function | line | mark | note |
|---|---|---|---|
| onToggled | 23 | unchecked |  |
| onClicked | 40 | unchecked |  |
| onClicked | 53 | unchecked |  |

### shell/settings/PageCapture.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/settings/PageDetails.qml (2)

| function | line | mark | note |
|---|---|---|---|
| onStreamFinished | 15 | unchecked |  |
| site | 18 | unchecked |  |

### shell/settings/PageDisplays.qml (2)

| function | line | mark | note |
|---|---|---|---|
| set | 17 | unchecked |  |
| onMoved | 61 | unchecked |  |

### shell/settings/PageDock.qml (1)

| function | line | mark | note |
|---|---|---|---|
| addSite | 14 | unchecked |  |

### shell/settings/PageFocus.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/settings/PageGames.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/settings/PageHotspot.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onToggled | 20 | unchecked |  |

### shell/settings/PageIcons.qml (2)

| function | line | mark | note |
|---|---|---|---|
| run | 16 | unchecked |  |
| onStreamFinished | 24 | unchecked |  |

### shell/settings/PageLayouts.qml (4)

| function | line | mark | note |
|---|---|---|---|
| names | 15 | unchecked |  |
| onStreamFinished | 16 | unchecked |  |
| put | 17 | unchecked |  |
| onClicked | 29 | unchecked |  |

### shell/settings/PageLock.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/settings/PageLogin.qml (1)

| function | line | mark | note |
|---|---|---|---|
| sync | 16 | unchecked |  |

### shell/settings/PageMac.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onToggled | 17 | unchecked |  |

### shell/settings/PageNetwork.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/settings/PageNotifications.qml (2)

| function | line | mark | note |
|---|---|---|---|
| change | 15 | unchecked |  |
| onClicked | 20 | unchecked |  |

### shell/settings/PagePassword.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 22 | unchecked |  |

### shell/settings/PagePrinters.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/settings/PageSaver.qml (5)

| function | line | mark | note |
|---|---|---|---|
| onToggled | 26 | unchecked |  |
| onPicked | 36 | unchecked |  |
| onLoaded | 74 | unchecked |  |
| onClicked | 76 | unchecked |  |
| onLoaded | 137 | unchecked |  |

### shell/settings/PageShortcuts.qml (2)

| function | line | mark | note |
|---|---|---|---|
| onStreamFinished | 23 | unchecked |  |
| onPicked | 42 | unchecked |  |

### shell/settings/PageSound.qml (7)

| function | line | mark | note |
|---|---|---|---|
| onMoved | 21 | unchecked |  |
| onToggled | 23 | unchecked |  |
| setBalance | 29 | unchecked |  |
| onMoved | 72 | unchecked |  |
| onToggled | 73 | unchecked |  |
| onPicked | 82 | unchecked |  |
| hear | 88 | unchecked |  |

### shell/settings/PageStartup.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/settings/PageStorage.qml (2)

| function | line | mark | note |
|---|---|---|---|
| human | 18 | unchecked |  |
| onConfirmed | 53 | unchecked |  |

### shell/settings/PageTime.qml (6)

| function | line | mark | note |
|---|---|---|---|
| date | 18 | unchecked |  |
| last7 | 20 | unchecked |  |
| used | 22 | unchecked |  |
| limit | 29 | unchecked |  |
| onLoaded | 34 | unchecked |  |
| onPicked | 49 | unchecked |  |

### shell/settings/PageUpdate.qml (2)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 26 | unchecked |  |
| onTriggered | 30 | unchecked |  |

### shell/settings/PageUsage.qml (1)

| function | line | mark | note |
|---|---|---|---|
| human | 14 | unchecked |  |

### shell/settings/PageUsers.qml (4)

| function | line | mark | note |
|---|---|---|---|
| setFace | 17 | unchecked |  |
| onTriggered | 26 | unchecked |  |
| soon | 27 | unchecked |  |
| onStreamFinished | 78 | unchecked |  |

### shell/settings/PageVpn.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/settings/PageWallpaper.qml (33)

| function | line | mark | note |
|---|---|---|---|
| Component.onCompleted | 16 | unchecked |  |
| isSelected | 21 | unchecked |  |
| stateOf | 29 | unchecked |  |
| percentOf | 35 | unchecked |  |
| picturesOf | 39 | unchecked |  |
| press | 46 | unchecked |  |
| menuFor | 62 | unchecked |  |
| onPicked | 85 | unchecked |  |
| firstError | 93 | unchecked |  |
| megabytes | 100 | unchecked |  |
| missingRows | 101 | unchecked |  |
| onClicked | 129 | unchecked |  |
| onClicked | 135 | unchecked |  |
| asItems | 179 | unchecked |  |
| categories | 180 | unchecked |  |
| open | 185 | unchecked |  |
| onClicked | 292 | unchecked |  |
| onDone | 307 | unchecked |  |
| onToggled | 343 | unchecked |  |
| onToggled | 383 | unchecked |  |
| onPicked | 387 | unchecked |  |
| onPicked | 394 | unchecked |  |
| onDone | 400 | unchecked |  |
| browse | 435 | unchecked |  |
| onStreamFinished | 439 | unchecked |  |
| onRead | 449 | unchecked |  |
| select | 456 | unchecked |  |
| onPicked | 471 | unchecked |  |
| size | 515 | unchecked |  |
| onToggled | 520 | unchecked |  |
| onPicked | 524 | unchecked |  |
| onPicked | 528 | unchecked |  |
| groups | 590 | unchecked |  |

### shell/settings/PageWeather.qml (3)

| function | line | mark | note |
|---|---|---|---|
| name | 15 | unchecked |  |
| onStreamFinished | 19 | unchecked |  |
| onPicked | 48 | unchecked |  |

### shell/settings/PageWifi.qml (4)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 44 | unchecked |  |
| onClicked | 56 | unchecked |  |
| onClicked | 72 | unchecked |  |
| onClicked | 73 | unchecked |  |

### shell/settings/PageWindows.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/settings/SetAsk.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 16 | unchecked |  |

### shell/settings/SetBars.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/settings/SetBits.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/settings/SetData.qml (5)

| function | line | mark | note |
|---|---|---|---|
| reload | 18 | unchecked |  |
| onStreamFinished | 25 | unchecked |  |
| act | 30 | unchecked |  |
| onStarted | 40 | unchecked |  |
| onStreamFinished | 42 | unchecked |  |

### shell/settings/SetError.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/settings/SetGroup.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/settings/SetHeader.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/settings/SetNote.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/settings/SetPage.qml (2)

| function | line | mark | note |
|---|---|---|---|
| show | 18 | unchecked |  |
| onTriggered | 26 | unchecked |  |

### shell/settings/SetResults.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/settings/SetRow.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/settings/SetRows.qml (9)

| function | line | mark | note |
|---|---|---|---|
| sysKeys | 21 | unchecked |  |
| dynKeys | 22 | unchecked |  |
| val | 23 | unchecked |  |
| put | 27 | unchecked |  |
| allowed | 32 | unchecked |  |
| onStreamFinished | 40 | unchecked |  |
| onStreamFinished | 46 | unchecked |  |
| onMoved | 102 | unchecked |  |
| onClicked | 108 | unchecked |  |

### shell/settings/SetTile.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/settings/SetUi.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/shell.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | ok |  |

### shell/widgets/Bar.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/widgets/Clocks.qml (14)

| function | line | mark | note |
|---|---|---|---|
| digits | 13 | unchecked |  |
| clockNow | 14 | unchecked |  |
| dateLine | 15 | unchecked |  |
| cellW | 16 | unchecked |  |
| lineW | 17 | unchecked |  |
| onClicked | 76 | unchecked |  |
| onChChanged | 166 | unchecked |  |
| onChChanged | 228 | unchecked |  |
| onSecsChanged | 256 | unchecked |  |
| hue | 271 | unchecked |  |
| onClicked | 351 | unchecked |  |
| toggle | 360 | unchecked |  |
| reset | 361 | unchecked |  |
| onClicked | 425 | unchecked |  |

### shell/widgets/Empty.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/widgets/Expanded.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onOpenChanged | 29 | unchecked |  |

### shell/widgets/Extras.qml (6)

| function | line | mark | note |
|---|---|---|---|
| mins | 15 | unchecked |  |
| hm | 20 | unchecked |  |
| moonAge | 46 | unchecked |  |
| moonName | 48 | unchecked |  |
| moonPath | 49 | unchecked |  |
| target | 68 | unchecked |  |

### shell/widgets/Face.qml (1)

| function | line | mark | note |
|---|---|---|---|
| onLoaded | 22 | unchecked |  |

### shell/widgets/Family.qml (2)

| function | line | mark | note |
|---|---|---|---|
| save | 16 | unchecked |  |
| close | 17 | unchecked |  |

### shell/widgets/Field.qml (2)

| function | line | mark | note |
|---|---|---|---|
| take | 14 | unchecked |  |
| onAccepted | 23 | unchecked |  |

### shell/widgets/Gallery.qml (11)

| function | line | mark | note |
|---|---|---|---|
| shownTypes | 19 | unchecked |  |
| rows | 24 | unchecked |  |
| onOpenChanged | 46 | unchecked |  |
| onTextChanged | 83 | unchecked |  |
| Keys.onEscapePressed | 84 | unchecked |  |
| onPressed | 145 | unchecked |  |
| onPositionChanged | 146 | unchecked |  |
| onReleased | 152 | unchecked |  |
| onClicked | 177 | unchecked |  |
| onClicked | 181 | unchecked |  |
| step | 184 | unchecked |  |

### shell/widgets/Graph.qml (2)

| function | line | mark | note |
|---|---|---|---|
| peak | 10 | unchecked |  |
| line | 11 | unchecked |  |

### shell/widgets/Head.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/widgets/Hit.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/widgets/Info.qml (5)

| function | line | mark | note |
|---|---|---|---|
| site | 11 | unchecked |  |
| tintOf | 12 | unchecked |  |
| onClicked | 49 | unchecked |  |
| onClicked | 56 | unchecked |  |
| onAccepted | 64 | unchecked |  |

### shell/widgets/Lists.qml (12)

| function | line | mark | note |
|---|---|---|---|
| addRow | 22 | unchecked |  |
| dropRow | 27 | unchecked |  |
| swapRow | 28 | unchecked |  |
| act | 29 | unchecked |  |
| initials | 35 | unchecked |  |
| sub | 36 | unchecked |  |
| marks | 88 | unchecked |  |
| mark | 89 | unchecked |  |
| bookName | 90 | unchecked |  |
| tintOf | 104 | unchecked |  |
| onAccepted | 128 | unchecked |  |
| have | 133 | unchecked |  |

### shell/widgets/Media.qml (7)

| function | line | mark | note |
|---|---|---|---|
| toggle | 20 | unchecked |  |
| next | 21 | unchecked |  |
| prev | 22 | unchecked |  |
| skip | 23 | unchecked |  |
| onNowChanged | 111 | unchecked |  |
| onAccepted | 134 | unchecked |  |
| onClicked | 135 | unchecked |  |

### shell/widgets/Online.qml (6)

| function | line | mark | note |
|---|---|---|---|
| pct | 16 | unchecked |  |
| hue | 17 | unchecked |  |
| go | 18 | unchecked |  |
| onClicked | 129 | unchecked |  |
| onClicked | 144 | unchecked |  |
| onAccepted | 173 | unchecked |  |

### shell/widgets/Pad.qml (2)

| function | line | mark | note |
|---|---|---|---|
| take | 16 | unchecked |  |
| follow | 17 | unchecked |  |

### shell/widgets/Para.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/widgets/Pill.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/widgets/Plan.qml (11)

| function | line | mark | note |
|---|---|---|---|
| onClicked | 99 | unchecked |  |
| onClicked | 186 | unchecked |  |
| onClicked | 242 | unchecked |  |
| onClicked | 249 | unchecked |  |
| onAccepted | 257 | unchecked |  |
| Component.onCompleted | 278 | unchecked |  |
| onTyped | 281 | unchecked |  |
| journalBody | 298 | unchecked |  |
| journalWrite | 299 | unchecked |  |
| Component.onCompleted | 332 | unchecked |  |
| onClicked | 344 | unchecked |  |

### shell/widgets/Ring.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/widgets/Sky.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/widgets/SkyFill.qml (1)

| function | line | mark | note |
|---|---|---|---|
| near | 11 | unchecked |  |

### shell/widgets/System.qml (3)

| function | line | mark | note |
|---|---|---|---|
| level | 12 | unchecked |  |
| load | 13 | unchecked |  |
| onClicked | 159 | unchecked |  |

### shell/widgets/T.qml (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### shell/widgets/Tile.qml (7)

| function | line | mark | note |
|---|---|---|---|
| removeNow | 48 | unchecked |  |
| onCardChanged | 96 | unchecked |  |
| onPressed | 154 | unchecked |  |
| onPositionChanged | 155 | unchecked |  |
| onReleased | 164 | unchecked |  |
| onWheel | 170 | unchecked |  |
| open | 180 | unchecked |  |

### shell/widgets/Tools.qml (9)

| function | line | mark | note |
|---|---|---|---|
| shown | 40 | unchecked |  |
| press | 41 | unchecked |  |
| Keys.onPressed | 96 | unchecked |  |
| Component.onCompleted | 129 | unchecked |  |
| onClicked | 134 | unchecked |  |
| onTriggered | 146 | unchecked |  |
| fileName | 246 | unchecked |  |
| fileKind | 247 | unchecked |  |
| onClicked | 254 | unchecked |  |

### shell/widgets/Usage.qml (2)

| function | line | mark | note |
|---|---|---|---|
| time | 12 | unchecked |  |
| week | 76 | unchecked |  |

### shell/widgets/Weather.qml (5)

| function | line | mark | note |
|---|---|---|---|
| temp | 13 | unchecked |  |
| hourWord | 14 | unchecked |  |
| dayWord | 15 | unchecked |  |
| clockOf | 18 | unchecked |  |
| onClicked | 121 | unchecked |  |

### tests/js/calc.test.js (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### tests/js/dates.test.js (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### tests/js/formula.test.js (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### tests/js/load.js (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### tests/js/siri.test.js (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

### tests/py/test_app.py (3)

| function | line | mark | note |
|---|---|---|---|
| launch | 13 | unchecked |  |
| test_new_document_starts_an_empty_window | 21 | unchecked |  |
| test_plain_launch_keeps_the_running_copy | 24 | unchecked |  |

### tests/py/test_fileop.py (6)

| function | line | mark | note |
|---|---|---|---|
| (top level) | 1 | unchecked |  |
| setUp | 12 | unchecked |  |
| tearDown | 16 | unchecked |  |
| run_tool | 19 | unchecked |  |
| test_items_from_different_folders | 22 | unchecked |  |
| test_name_that_starts_with_a_dash | 31 | unchecked |  |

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

### tests/qml/appstore.qml (5)

| function | line | mark | note |
|---|---|---|---|
| add | 10 | unchecked |  |
| check | 11 | unchecked |  |
| onTriggered | 15 | unchecked |  |
| onTriggered | 16 | unchecked |  |
| onTriggered | 17 | unchecked |  |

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
| restyle | 40 | unchecked |  |
| flagsOf | 48 | unchecked |  |
| tableFormat | 62 | unchecked |  |
| paras | 78 | unchecked |  |
| NoteDoc::NoteDoc | 94 | unchecked |  |
| NoteDoc::setDocument | 96 | unchecked |  |
| NoteDoc::setCursor | 106 | unchecked |  |
| NoteDoc::selection | 114 | unchecked |  |
| NoteDoc::applyBlock | 124 | unchecked |  |
| NoteDoc::forBlocks | 154 | unchecked |  |
| NoteDoc::insertObject | 167 | unchecked |  |
| NoteDoc::makeChip | 177 | unchecked |  |
| NoteDoc::load | 208 | unchecked |  |
| NoteDoc::text | 271 | unchecked |  |
| NoteDoc::format | 284 | unchecked |  |
| NoteDoc::parse | 328 | unchecked |  |
| NoteDoc::blocks | 370 | unchecked |  |
| NoteDoc::isOn | 391 | unchecked |  |
| NoteDoc::command | 417 | unchecked |  |
| NoteDoc::markColors | 464 | unchecked |  |
| NoteDoc::enter | 471 | unchecked |  |
| NoteDoc::backspace | 512 | unchecked |  |
| NoteDoc::tab | 535 | unchecked |  |
| NoteDoc::toggleCheck | 561 | unchecked |  |
| NoteDoc::changed | 572 | unchecked |  |
| NoteDoc::relink | 613 | unchecked |  |
| NoteDoc::linkAt | 647 | unchecked |  |
| NoteDoc::tableCommand | 667 | unchecked |  |
| NoteDoc::place | 733 | unchecked |  |
| NoteDoc::attach | 759 | unchecked |  |
| NoteDoc::paste | 773 | unchecked |  |
| NoteDoc::objectAt | 793 | unchecked |  |
| NoteDoc::discard | 802 | unchecked |  |
| NoteDoc::refresh | 816 | unchecked |  |
| NoteDoc::toPlain | 850 | unchecked |  |
| NoteDoc::toMarkdown | 881 | unchecked |  |
| NoteDoc::toHtml | 949 | unchecked |  |
| NoteDoc::title | 1009 | unchecked |  |
| NoteDoc::links | 1018 | unchecked |  |
| NoteDoc::savePdf | 1031 | unchecked |  |
| NoteDoc::saveText | 1045 | unchecked |  |
| NoteDoc::takeInbox | 1056 | unchecked |  |

### tools/notesdoc/notedoc.h (1)

| function | line | mark | note |
|---|---|---|---|
| (whole file) | 1 | unchecked |  |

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

### web/js/apps.js (17)

| function | line | mark | note |
|---|---|---|---|
| app | 4 | unchecked |  |
| install | 8 | unchecked |  |
| askInstall | 14 | unchecked |  |
| trashFile | 34 | unchecked |  |
| fileLook | 35 | unchecked |  |
| openFile | 43 | unchecked |  |
| draw | 57 | unchecked |  |
| draw | 116 | unchecked |  |
| drawMain | 124 | unchecked |  |
| load | 173 | unchecked |  |
| draw | 186 | unchecked |  |
| press | 210 | unchecked |  |
| draw | 226 | unchecked |  |
| dark | 247 | unchecked |  |
| light | 248 | unchecked |  |
| draw | 274 | unchecked |  |
| draw | 301 | unchecked |  |

### web/js/core.js (17)

| function | line | mark | note |
|---|---|---|---|
| h | 5 | unchecked |  |
| put | 21 | unchecked |  |
| save | 61 | unchecked |  |
| on | 65 | unchecked |  |
| emit | 66 | unchecked |  |
| off | 67 | unchecked |  |
| scope | 69 | unchecked |  |
| isDark | 74 | unchecked |  |
| applyLook | 75 | unchecked |  |
| layerStatus | 122 | unchecked |  |
| wakeLayer | 127 | unchecked |  |
| layerIdleCheck | 133 | unchecked |  |
| memoryUsed | 144 | unchecked |  |
| notify | 155 | unchecked |  |
| dialog | 175 | unchecked |  |
| range | 191 | unchecked |  |
| toggle | 197 | unchecked |  |

### web/js/extras.js (17)

| function | line | mark | note |
|---|---|---|---|
| sheetText | 10 | unchecked |  |
| snap | 15 | unchecked |  |
| crop | 36 | unchecked |  |
| keep | 41 | unchecked |  |
| shot | 54 | unchecked |  |
| pickArea | 68 | unchecked |  |
| record | 83 | unchecked |  |
| closeBar | 107 | unchecked |  |
| shotBar | 108 | unchecked |  |
| stopDictation | 123 | unchecked |  |
| dictate | 124 | unchecked |  |
| phoneSample | 153 | unchecked |  |
| phoneLoop | 160 | unchecked |  |
| pair | 164 | unchecked |  |
| unpair | 170 | unchecked |  |
| standBy | 176 | unchecked |  |
| draw | 188 | unchecked |  |

### web/js/glass.js (6)

| function | line | mark | note |
|---|---|---|---|
| lensMap | 18 | unchecked |  |
| filterFor | 38 | unchecked |  |
| fit | 56 | unchecked |  |
| flush | 67 | unchecked |  |
| scan | 69 | unchecked |  |
| start | 70 | unchecked |  |

### web/js/icons.js (2)

| function | line | mark | note |
|---|---|---|---|
| svg | 87 | unchecked |  |
| artIcon | 128 | unchecked |  |

### web/js/settings.js (2)

| function | line | mark | note |
|---|---|---|---|
| drawSide | 105 | unchecked |  |
| draw | 112 | unchecked |  |

### web/js/shell.js (55)

| function | line | mark | note |
|---|---|---|---|
| closePop | 8 | unchecked |  |
| showPop | 9 | unchecked |  |
| boot | 15 | unchecked |  |
| lock | 23 | unchecked |  |
| shutDown | 42 | unchecked |  |
| menuEl | 49 | unchecked |  |
| place | 52 | unchecked |  |
| menu | 57 | unchecked |  |
| menuAt | 58 | unchecked |  |
| menuItems | 59 | unchecked |  |
| drawMenuBar | 74 | unchecked |  |
| fitBar | 99 | unchecked |  |
| tickBar | 106 | unchecked |  |
| panel | 114 | unchecked |  |
| listPanel | 123 | unchecked |  |
| soundPanel | 136 | unchecked |  |
| batteryPanel | 143 | unchecked |  |
| weatherPanel | 150 | unchecked |  |
| monthGrid | 155 | unchecked |  |
| calendarPanel | 162 | unchecked |  |
| noteCenter | 168 | unchecked |  |
| drawIsland | 182 | unchecked |  |
| playerBox | 193 | unchecked |  |
| assistant | 202 | unchecked |  |
| openIsland | 214 | unchecked |  |
| draw | 221 | unchecked |  |
| stack | 249 | unchecked |  |
| newFolder | 261 | unchecked |  |
| intoFolder | 269 | unchecked |  |
| outOfFolder | 274 | unchecked |  |
| ungroup | 278 | unchecked |  |
| tidyFolders | 282 | unchecked |  |
| folderPop | 283 | unchecked |  |
| oncontextmenu | 290 | unchecked |  |
| drawDock | 296 | unchecked |  |
| ondragstart | 302 | unchecked |  |
| ondragend | 303 | unchecked |  |
| oncontextmenu | 307 | unchecked |  |
| oncontextmenu | 314 | unchecked |  |
| oncontextmenu | 322 | unchecked |  |
| hideDock | 354 | unchecked |  |
| launcher | 360 | unchecked |  |
| draw | 364 | unchecked |  |
| spotlight | 379 | unchecked |  |
| walk | 382 | unchecked |  |
| draw | 383 | unchecked |  |
| controlCenter | 437 | unchecked |  |
| sizer | 448 | unchecked |  |
| tileFor | 464 | unchecked |  |
| oncontextmenu | 471 | unchecked |  |
| draw | 483 | unchecked |  |
| widgetEl | 547 | unchecked |  |
| drawWidgets | 548 | unchecked |  |
| editWidgets | 564 | unchecked |  |
| draw | 570 | unchecked |  |

### web/js/wm.js (12)

| function | line | mark | note |
|---|---|---|---|
| focus | 10 | unchecked |  |
| close | 20 | unchecked |  |
| minimize | 29 | unchecked |  |
| still | 39 | unchecked |  |
| dockSpot | 40 | unchecked |  |
| genie | 47 | unchecked |  |
| layoutStage | 79 | unchecked |  |
| zoom | 91 | unchecked |  |
| open | 103 | unchecked |  |
| create | 115 | unchecked |  |
| drag | 148 | unchecked |  |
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

// test tool: a virtual pointer that stays alive and takes commands from a fifo
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <fcntl.h>
#include <unistd.h>
#include <time.h>
#include <wayland-client.h>
#include "vp.h"
static struct wl_seat *seat; static struct zwlr_virtual_pointer_manager_v1 *mgr;
static void add(void *d, struct wl_registry *r, uint32_t name, const char *iface, uint32_t v) {
	if (!strcmp(iface, "wl_seat")) seat = wl_registry_bind(r, name, &wl_seat_interface, 1);
	else if (!strcmp(iface, "zwlr_virtual_pointer_manager_v1")) mgr = wl_registry_bind(r, name, &zwlr_virtual_pointer_manager_v1_interface, 1);
}
static void rem(void *d, struct wl_registry *r, uint32_t n) {}
static const struct wl_registry_listener l = { add, rem };
static uint32_t now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1000 + t.tv_nsec / 1000000; }
int main(int argc, char **argv) {
	struct wl_display *d = wl_display_connect(NULL); if (!d) return 1;
	struct wl_registry *r = wl_display_get_registry(d); wl_registry_add_listener(r, &l, NULL); wl_display_roundtrip(d);
	if (!mgr) return 2;
	struct zwlr_virtual_pointer_v1 *p = zwlr_virtual_pointer_manager_v1_create_virtual_pointer(mgr, seat);
	wl_display_roundtrip(d);
	int fd = open(argv[1], O_RDWR); FILE *f = fdopen(fd, "r"); char line[128];
	while (fgets(line, sizeof line, f)) {
		int a, b;
		if (sscanf(line, "m %d %d", &a, &b) == 2) zwlr_virtual_pointer_v1_motion_absolute(p, now(), a, b, 1440, 900);
		else if (sscanf(line, "d %d", &a) == 1) zwlr_virtual_pointer_v1_button(p, now(), a, 1);
		else if (sscanf(line, "u %d", &a) == 1) zwlr_virtual_pointer_v1_button(p, now(), a, 0);
		else if (sscanf(line, "s %d", &a) == 1) { zwlr_virtual_pointer_v1_axis_source(p, 0); zwlr_virtual_pointer_v1_axis_discrete(p, now(), 0, wl_fixed_from_int(a * 15), a); }
		zwlr_virtual_pointer_v1_frame(p); wl_display_roundtrip(d);
	}
	return 0;
}

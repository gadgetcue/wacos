//! wacos-windowd: tells the WacOS shell which windows are open, and carries out
//! window actions for it.
//!
//! KWin only offers its window list (org_kde_plasma_window_management) to
//! programs whose desktop file asks for it, so this small program is that
//! client. It prints one JSON line on stdout whenever the window list changes
//! and reads one command per line on stdin:
//!
//!   activate <id> | minimize <id> | unminimize <id> | toggle <id> |
//!   maximize <id> | close <id> | showdesktop on|off
//!
//! `toggle` is the Dock click: raise the window, or minimise it when it is
//! already the active one.

use std::collections::HashMap;
use std::io::{BufRead, Write};
use std::sync::{Arc, Mutex};

use wayland_client::protocol::wl_registry;
use wayland_client::{Connection, Dispatch, QueueHandle};
use wayland_protocols_plasma::plasma_window_management::client::{
    org_kde_plasma_window::{self, OrgKdePlasmaWindow},
    org_kde_plasma_window_management::{self, OrgKdePlasmaWindowManagement},
};

const ACTIVE: u32 = 0x1;
const MINIMIZED: u32 = 0x2;
const MAXIMIZED: u32 = 0x4;
const FULLSCREEN: u32 = 0x8;
const ATTENTION: u32 = 0x80;
const SKIP_TASKBAR: u32 = 0x1000;

/// Newest protocol version this program understands. Version 17 replaced the
/// stacking order event, so stay on 16.
const MAX_VERSION: u32 = 16;

#[derive(Default)]
struct Window {
    proxy: Option<OrgKdePlasmaWindow>,
    title: String,
    app_id: String,
    icon: String,
    resource: String,
    state: u32,
    pid: u32,
    menu_service: String,
    menu_path: String,
    ready: bool,
}

#[derive(Default)]
struct Shared {
    windows: HashMap<String, Window>,
    /// Bottom to top.
    order: Vec<String>,
    /// Order in which windows first appeared, so the Dock keeps a stable order.
    seen: Vec<String>,
    manager: Option<OrgKdePlasmaWindowManagement>,
}

struct State {
    shared: Arc<Mutex<Shared>>,
    dirty: bool,
}

fn json_str(s: &str) -> String {
    let mut out = String::with_capacity(s.len() + 2);
    out.push('"');
    for c in s.chars() {
        match c {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            c if (c as u32) < 0x20 => out.push_str(&format!("\\u{:04x}", c as u32)),
            c => out.push(c),
        }
    }
    out.push('"');
    out
}

fn snapshot(shared: &Shared) -> String {
    let mut out = String::from("{\"windows\":[");
    let mut first = true;
    for id in &shared.seen {
        let Some(w) = shared.windows.get(id) else { continue };
        if !w.ready {
            continue;
        }
        if !first {
            out.push(',');
        }
        first = false;
        out.push_str(&format!(
            "{{\"id\":{},\"title\":{},\"app\":{},\"icon\":{},\"resource\":{},\"pid\":{},\
             \"active\":{},\"minimized\":{},\"maximized\":{},\"fullscreen\":{},\
             \"attention\":{},\"skip\":{},\"menuService\":{},\"menuPath\":{}}}",
            json_str(id),
            json_str(&w.title),
            json_str(&w.app_id),
            json_str(&w.icon),
            json_str(&w.resource),
            w.pid,
            w.state & ACTIVE != 0,
            w.state & MINIMIZED != 0,
            w.state & MAXIMIZED != 0,
            w.state & FULLSCREEN != 0,
            w.state & ATTENTION != 0,
            w.state & SKIP_TASKBAR != 0,
            json_str(&w.menu_service),
            json_str(&w.menu_path),
        ));
    }
    out.push_str("],\"order\":[");
    let mut first = true;
    for id in &shared.order {
        if !first {
            out.push(',');
        }
        first = false;
        out.push_str(&json_str(id));
    }
    out.push_str("]}");
    out
}

impl Dispatch<wl_registry::WlRegistry, ()> for State {
    fn event(
        state: &mut Self,
        registry: &wl_registry::WlRegistry,
        event: wl_registry::Event,
        _: &(),
        _: &Connection,
        qh: &QueueHandle<Self>,
    ) {
        if let wl_registry::Event::Global { name, interface, version } = event {
            if interface == "org_kde_plasma_window_management" {
                let manager = registry.bind::<OrgKdePlasmaWindowManagement, _, _>(
                    name,
                    version.min(MAX_VERSION),
                    qh,
                    (),
                );
                state.shared.lock().unwrap().manager = Some(manager);
            }
        }
    }
}

impl Dispatch<OrgKdePlasmaWindowManagement, ()> for State {
    fn event(
        state: &mut Self,
        manager: &OrgKdePlasmaWindowManagement,
        event: org_kde_plasma_window_management::Event,
        _: &(),
        _: &Connection,
        qh: &QueueHandle<Self>,
    ) {
        use org_kde_plasma_window_management::Event;
        match event {
            Event::WindowWithUuid { uuid, .. } => {
                let proxy = manager.get_window_by_uuid(uuid.clone(), qh, uuid.clone());
                let mut shared = state.shared.lock().unwrap();
                shared.seen.push(uuid.clone());
                shared.windows.insert(uuid, Window { proxy: Some(proxy), ..Default::default() });
            }
            Event::StackingOrderUuidChanged { uuids } => {
                let mut shared = state.shared.lock().unwrap();
                shared.order = uuids.split(';').filter(|s| !s.is_empty()).map(String::from).collect();
                state.dirty = true;
            }
            _ => {}
        }
    }
}

impl Dispatch<OrgKdePlasmaWindow, String> for State {
    fn event(
        state: &mut Self,
        proxy: &OrgKdePlasmaWindow,
        event: org_kde_plasma_window::Event,
        uuid: &String,
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        use org_kde_plasma_window::Event;
        let mut shared = state.shared.lock().unwrap();
        if let Event::Unmapped = event {
            shared.windows.remove(uuid);
            shared.seen.retain(|id| id != uuid);
            shared.order.retain(|id| id != uuid);
            proxy.destroy();
            state.dirty = true;
            return;
        }
        let Some(w) = shared.windows.get_mut(uuid) else { return };
        match event {
            Event::TitleChanged { title } => w.title = title,
            Event::AppIdChanged { app_id } => w.app_id = app_id,
            Event::StateChanged { flags } => w.state = flags,
            Event::ThemedIconNameChanged { name } => w.icon = name,
            Event::ResourceNameChanged { resource_name } => w.resource = resource_name,
            Event::PidChanged { pid } => w.pid = pid,
            Event::ApplicationMenu { service_name, object_path } => {
                w.menu_service = service_name;
                w.menu_path = object_path;
            }
            Event::InitialState => w.ready = true,
            _ => return,
        }
        state.dirty = true;
    }
}

fn handle_command(shared: &Arc<Mutex<Shared>>, line: &str) {
    let mut parts = line.split_whitespace();
    let (Some(cmd), arg) = (parts.next(), parts.next().unwrap_or("")) else { return };
    let shared = shared.lock().unwrap();
    if cmd == "showdesktop" {
        if let Some(m) = &shared.manager {
            m.show_desktop(if arg == "on" { 1 } else { 0 });
        }
        return;
    }
    let Some(w) = shared.windows.get(arg) else { return };
    let Some(p) = &w.proxy else { return };
    match cmd {
        "activate" => {
            p.set_state(MINIMIZED | ACTIVE, ACTIVE);
        }
        "minimize" => p.set_state(MINIMIZED, MINIMIZED),
        "unminimize" => p.set_state(MINIMIZED, 0),
        "toggle" => {
            if w.state & ACTIVE != 0 && w.state & MINIMIZED == 0 {
                p.set_state(MINIMIZED, MINIMIZED);
            } else {
                p.set_state(MINIMIZED | ACTIVE, ACTIVE);
            }
        }
        "maximize" => {
            let on = w.state & MAXIMIZED == 0;
            p.set_state(MAXIMIZED, if on { MAXIMIZED } else { 0 });
        }
        "close" => p.close(),
        _ => {}
    }
}

fn main() {
    let conn = match Connection::connect_to_env() {
        Ok(c) => c,
        Err(e) => {
            eprintln!("wacos-windowd: cannot reach the compositor: {e}");
            std::process::exit(1);
        }
    };
    let mut queue = conn.new_event_queue::<State>();
    let qh = queue.handle();
    conn.display().get_registry(&qh, ());

    let shared = Arc::new(Mutex::new(Shared::default()));
    let mut state = State { shared: shared.clone(), dirty: true };

    if queue.roundtrip(&mut state).is_err() {
        std::process::exit(1);
    }
    if shared.lock().unwrap().manager.is_none() {
        eprintln!("wacos-windowd: the compositor did not offer its window list");
        std::process::exit(2);
    }

    // Commands arrive on stdin; requests are queued on the shared connection
    // and flushed from this thread.
    {
        let shared = shared.clone();
        let conn = conn.clone();
        std::thread::spawn(move || {
            let stdin = std::io::stdin();
            for line in stdin.lock().lines() {
                let Ok(line) = line else { break };
                handle_command(&shared, line.trim());
                let _ = conn.flush();
            }
            // The shell closed our stdin: it is gone, so stop.
            std::process::exit(0);
        });
    }

    let stdout = std::io::stdout();
    let mut last = String::new();
    loop {
        if state.dirty {
            state.dirty = false;
            let line = snapshot(&shared.lock().unwrap());
            if line != last {
                let mut out = stdout.lock();
                if writeln!(out, "{line}").and_then(|_| out.flush()).is_err() {
                    break;
                }
                last = line;
            }
        }
        if queue.blocking_dispatch(&mut state).is_err() {
            break;
        }
    }
}

# DriftWM-GNOME — Architecture Map (Stage 1 Report)

This document maps where the key compositor components live in the driftwm
codebase, and how the GNOME-style "Activities" overlay builds on top of them.

## TL;DR

driftwm already ships ~90% of what DriftWM-GNOME needs:

- **Autostart** — fully implemented (`main.rs` deferred timer). The GNOME UI
  components (waybar, swaync, fuzzel) are launched purely via `[autostart]` in
  `config.toml`. **No Rust changes required for stage 2.**
- **Overview / zoom-to-fit** — `Action::ZoomToFit` toggles a camera+zoom
  animation that fits all windows in view, and saves `overview_return` so a
  second press restores the prior view. This *is* the Activities zoom-out.
- **Click-to-focus** — bare Super-tap binding can enter Activities, and the
  existing click→focus path already navigates to a clicked window. The only
  Rust addition for stages 3–4 is a dedicated `ActivitiesToggle` action plus a
  click-to-select branch that exits Activities and zooms onto the target.

## Where things live

### Camera / viewport model
- `src/canvas.rs` — the whole transform layer.
  - `screen_to_canvas` / `canvas_to_screen` — screen⇄canvas conversion
    (used by Activities click-to-select: `screen = (canvas − camera)·zoom`).
  - `all_windows_bbox` — bounding box over every window's (loc, size).
  - `zoom_to_fit` — zoom level that fits a bbox in the viewport with padding.
  - `camera_for_center`, `camera_to_center_window` — camera that centers a point.
  - `viewport_center` — the Y-up center of the current viewport.
- `src/state/mod.rs`
  - `OutputState` (L229) — per-output camera/zoom + animation targets.
  - `overview_return` (L235) — saved `(camera, zoom)` for toggle-back.
  - `camera_target`, `zoom_target`, `zoom_animation_center` — animation goals.

### Animation (smooth interpolation)
- `src/state/animation.rs`
  - `animation_factor` — frame-rate-independent lerp (`1 − (1−base)^(dt·60)`).
  - `apply_camera_animation`, `apply_zoom_animation` — per-frame lerp toward
    the target, with cursor warping so the pointer stays visually fixed.
  - `tick_all_animations` — multi-output driver called from the udev render loop.

### Input handling
- `src/input/keyboard.rs`
  - `on_keyboard` — key dispatch; uses `TapTracker` so a bare modifier (Super)
    press+release fires a tap binding → the hook for Activities entry.
  - `TapTracker` — distinguishes a held modifier chord from a real key on top.
- `src/input/pointer.rs`
  - `on_pointer_button` — the click dispatch pipeline. Activities click-to-
    select hooks in right after the fullscreen/layer branches (see stage 4).
  - `element_under`, `decoration_under`, `canvas_layer_under` — hit testing.
- `src/input/actions.rs`
  - `execute_action` — the big action→behavior switch.
  - `fit_to_bbox` (L622) — animates camera+zoom to fit a bbox; the exact
    primitive Activities zoom-out reuses.
  - `try_restore_overview` (L604) — toggles back to the saved view.
- `src/config/defaults.rs` — default key/mouse/gesture bindings (incl. the
  `Mod+W`→`ZoomToFit` default).

### Rendering / event loop
- `src/backend/winit.rs` — winit backend, ~60fps timer render loop (nested).
- `src/backend/udev.rs` — udev/DRM backend, VBlank-driven render loop.
- `src/render/mod.rs` — `compose_frame` builds the per-output render elements.

### External process spawning (the autostart pattern)
- `src/main.rs:331-347` — deferred autostart: a 100ms timer spawns each
  `config.autostart` entry via `state::spawn_command`, after WAYLAND_DISPLAY is
  published so GTK apps (swaync) connect cleanly.
- `src/state/mod.rs:153` `spawn_command` — SIGCHLD→SIG_DFL + sigmask clear in
  `pre_exec`, so children that do their own waitpid() (GLib) don't hang.
- `src/xwayland.rs` — reference for holding a child handle for its lifetime.

## Activities design (stages 3–4)

Rather than a separate boolean "ActivitiesMode" with bespoke input routing, the
implementation leans on the primitives driftwm already has:

1. **Entry** — bare Super-tap (config `tap` binding) → `Action::ZoomToFit` →
   `fit_to_bbox` animates the camera/zoom out to fit all windows and stores the
   pre-overview view in `overview_return`. A new `activities` field on
   `OutputState` flags "we're in overview" so clicks select instead of pan.
2. **Click-to-select** — in `on_pointer_button`, when `activities` is set and a
   left click lands on a window, convert screen→canvas, find the containing
   window, clear `overview_return`, and animate camera+zoom back to 100% with
   that window centered (reuse `camera_to_center_window` + the zoom animation
   machinery). Exit `activities`. Clicking empty canvas just exits overview.
3. **Exit** — bare Super-tap again, or Esc, or clicking a window.

This keeps the diff small and the behavior consistent with existing overview
toggle (`try_restore_overview`).

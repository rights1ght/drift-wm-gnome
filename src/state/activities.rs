//! GNOME-style "Activities" overview mode.
//!
//! Entry (ActivitiesToggle): zooms the camera out to fit all windows (reuses
//! `fit_to_bbox`) and sets the `activities` flag on the active output's
//! `OutputState`. While the flag is set, a left click on a window selects it
//! (exits Activities, navigates to that window at zoom 1.0). A left click on
//! empty canvas or a second ActivitiesToggle exits without selecting.
//!
//! The implementation is deliberately thin: it delegates the zoom animation
//! to the existing `fit_to_bbox` / `navigate_to_window` machinery and adds
//! only the `activities` flag + click-to-select branching.

use smithay::utils::{Logical, Point};

use crate::state::DriftWm;

impl DriftWm {
    /// Toggle the GNOME-style Activities overview on the active output.
    ///
    /// * **Enter**: compute the bounding box of all canvas windows, animate
    ///   camera+zoom to fit it (via `fit_to_bbox`), and set the `activities`
    ///   flag so pointer clicks select instead of pan.
    /// * **Exit** (toggle back): clear the flag and restore the saved view
    ///   (via `try_restore_overview`), exactly like `ZoomToFit` toggle.
    pub fn toggle_activities(&mut self) {
        if self.activities() {
            self.exit_activities();
        } else {
            self.enter_activities();
        }
    }

    /// Enter Activities mode: zoom out to fit all windows.
    fn enter_activities(&mut self) {
        let windows = self
            .space
            .elements()
            .filter(|w| self.is_canvas_window(w))
            .map(|w| {
                let loc = self.space.element_location(w).unwrap_or_default();
                let size = w.geometry().size;
                (loc, size)
            });
        let anchors = self
            .config
            .nav_anchors
            .iter()
            .map(|p| (Point::from((p.x as i32, p.y as i32)), smithay::utils::Size::from((0, 0))));

        if let Some(bbox) = driftwm::canvas::all_windows_bbox(windows.chain(anchors)) {
            self.fit_to_bbox(bbox);
            self.set_activities(true);
        }
    }

    /// Exit Activities mode: restore the pre-overview view.
    fn exit_activities(&mut self) {
        self.set_activities(false);
        // If overview_return is set (saved by fit_to_bbox on entry), animate
        // back. Otherwise we just clear the flag — the camera is wherever it
        // was and no animation is needed.
        let _ = self.try_restore_overview();
    }

    /// Handle a left click while Activities mode is active.
    ///
    /// Converts the pointer's screen position to canvas coordinates, finds the
    /// window under that point, and if one is found, exits Activities and
    /// navigates to it (zoom 1.0, centered). Returns `true` if the click was
    /// consumed (caller should stop dispatching).
    pub fn activities_click_select(&mut self) -> bool {
        let pointer = self.seat.get_pointer().unwrap();
        let pos = pointer.current_location();

        // Convert screen position to canvas coordinates using the current
        // camera+zoom. This is the reverse of the render transform:
        //   canvas = screen / zoom + camera
        let canvas_pos = driftwm::canvas::screen_to_canvas(
            driftwm::canvas::ScreenPos(pos),
            self.camera(),
            self.zoom(),
        )
        .0;

        // Find the topmost canvas window under the canvas-space point.
        let clicked = self
            .space
            .elements()
            .filter(|w| self.is_canvas_window(w))
            .find(|w| {
                let loc = self.space.element_location(w).unwrap_or_default();
                let size = w.geometry().size;
                canvas_pos.x >= loc.x as f64
                    && canvas_pos.x <= (loc.x + size.w) as f64
                    && canvas_pos.y >= loc.y as f64
                    && canvas_pos.y <= (loc.y + size.h) as f64
            })
            .cloned();

        match clicked {
            Some(window) => {
                // Exit Activities and navigate to the selected window at zoom 1.0.
                // navigate_to_window already raises + focuses + animates the camera
                // and clears overview_return, so no extra work is needed here.
                self.set_activities(false);
                self.navigate_to_window(&window, true);
                true
            }
            None => {
                // Clicked empty canvas — just exit Activities.
                self.exit_activities();
                false
            }
        }
    }
}

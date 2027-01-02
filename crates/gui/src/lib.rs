pub mod card_positioning;
// Native process signalling is unavailable to the wasm32 frontend.
#[cfg(not(target_arch = "wasm32"))]
pub mod lock;
pub mod physics;
pub mod server;
#[cfg(not(target_arch = "wasm32"))]
pub mod settings;
pub mod slots;

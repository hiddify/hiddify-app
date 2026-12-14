#ifndef GLOBAL_HOTKEYS_H_
#define GLOBAL_HOTKEYS_H_

#include <flutter_linux/flutter_linux.h>

// Global hotkeys, channel "com.hiddify.app/hotkeys" (lib/features/hotkeys/).
//
// Dart sends them all with "setHotkeys" ([{id, key, modifiers}]), replacing the previous ones,
// and gets back the ids that could not be grabbed; a press is sent to Dart as "pressed" with the
// id. X11 only: the keys are grabbed on the root window. Wayland lets no app grab keys, so there
// every id is answered as failed.
typedef struct _GlobalHotkeys GlobalHotkeys;

GlobalHotkeys* global_hotkeys_new(FlBinaryMessenger* messenger);

void global_hotkeys_free(GlobalHotkeys* self);

#endif  // GLOBAL_HOTKEYS_H_

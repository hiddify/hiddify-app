#include "global_hotkeys.h"

#include <gtk/gtk.h>

#include <cstdint>
#include <cstring>
#include <vector>

#ifdef GDK_WINDOWING_X11
#include <X11/Xlib.h>
#include <X11/keysym.h>
#include <gdk/gdkx.h>
#endif

namespace {

struct Grab {
  int64_t id;
  unsigned int keycode;
  unsigned int modifiers;
  // Held down: X repeats the KeyPress while a key is held, and an action runs once per press.
  bool down;
};

}  // namespace

struct _GlobalHotkeys {
  FlMethodChannel* channel;
  std::vector<Grab> grabs;
  bool filter_added;
};

#ifdef GDK_WINDOWING_X11

// Caps Lock and Num Lock are modifiers too: a key is grabbed with each of them on and off, or the
// hotkey would not work while one is on.
const unsigned int kLockVariants[] = {0, LockMask, Mod2Mask, LockMask | Mod2Mask};
const unsigned int kHotkeyModifiers = ControlMask | Mod1Mask | ShiftMask | Mod4Mask;

// The evdev codes (linux/input-event-codes.h) of the keys at the places of "A".."Z" and "0".."9"
// on a US keyboard. X numbers a key by its evdev code plus 8 (Xorg's evdev and libinput drivers,
// and XWayland), whatever the layout.
constexpr unsigned int kLetterEvdevCodes[26] = {
    30, 48, 46, 32, 18, 33, 34, 35, 23, 36, 37, 38, 50,  // A..M
    49, 24, 25, 16, 19, 31, 20, 22, 47, 17, 45, 21, 44,  // N..Z
};
constexpr unsigned int kDigitEvdevCodes[10] = {11, 2, 3, 4, 5, 6, 7, 8, 9, 10};
constexpr unsigned int kEvdevToXKeycode = 8;

// The key code of a letter or digit hotkey key, by its place: the app records the physical key
// (Hotkey.keyOf), as macOS registers it, so on AZERTY "Q" is the key labelled A, the one the user
// pressed; looking up the letter's key symbol would follow the layout and take another key.
// 0 for any other key.
static KeyCode hotkey_place_keycode(const gchar* key) {
  if (strlen(key) != 1) return 0;
  const char c = key[0];
  if (c >= 'A' && c <= 'Z') return kLetterEvdevCodes[c - 'A'] + kEvdevToXKeycode;
  if (c >= '0' && c <= '9') return kDigitEvdevCodes[c - '0'] + kEvdevToXKeycode;
  return 0;
}

// The key symbol of a hotkey's key that is the same under every layout: "F1".."F12" or "Space";
// NoSymbol for any other.
static KeySym hotkey_keysym(const gchar* key) {
  const size_t length = strlen(key);
  if (strcmp(key, "Space") == 0) return XK_space;
  if (length <= 3 && key[0] == 'F') {
    int n = 0;
    for (size_t i = 1; i < length; i++) {
      if (key[i] < '0' || key[i] > '9') return NoSymbol;
      n = n * 10 + (key[i] - '0');
    }
    if (n >= 1 && n <= 12) return XK_F1 + (n - 1);
  }
  return NoSymbol;
}

// The X modifier mask of "ctrl", "alt", "shift" or "meta" (Super).
static unsigned int hotkey_modifier(const gchar* name) {
  if (strcmp(name, "ctrl") == 0) return ControlMask;
  if (strcmp(name, "alt") == 0) return Mod1Mask;
  if (strcmp(name, "shift") == 0) return ShiftMask;
  if (strcmp(name, "meta") == 0) return Mod4Mask;
  return 0;
}

static gboolean is_x11(GdkDisplay* display) {
  return display != nullptr && GDK_IS_X11_DISPLAY(display);
}

static Window root_window() {
  return GDK_WINDOW_XID(gdk_get_default_root_window());
}

static void ungrab(Display* xdisplay, const Grab& grab) {
  for (unsigned int variant : kLockVariants) {
    XUngrabKey(xdisplay, grab.keycode, grab.modifiers | variant, root_window());
  }
}

static void ungrab_all(GlobalHotkeys* self) {
  GdkDisplay* display = gdk_display_get_default();
  if (is_x11(display)) {
    Display* xdisplay = GDK_DISPLAY_XDISPLAY(display);
    gdk_x11_display_error_trap_push(display);
    for (const Grab& grab : self->grabs) ungrab(xdisplay, grab);
    gdk_x11_display_error_trap_pop_ignored(display);
  }
  self->grabs.clear();
}

// Grabs |hotkey| ({key, modifiers}); false when it is not a valid hotkey, the key is not on this
// keyboard, or another client holds the combination (BadAccess).
static bool grab_hotkey(GlobalHotkeys* self, int64_t id, FlValue* hotkey) {
  GdkDisplay* display = gdk_display_get_default();
  if (!is_x11(display)) return false;

  FlValue* key_value = fl_value_lookup_string(hotkey, "key");
  FlValue* modifiers_value = fl_value_lookup_string(hotkey, "modifiers");
  if (key_value == nullptr || fl_value_get_type(key_value) != FL_VALUE_TYPE_STRING ||
      modifiers_value == nullptr || fl_value_get_type(modifiers_value) != FL_VALUE_TYPE_LIST) {
    return false;
  }
  const gchar* key = fl_value_get_string(key_value);
  unsigned int modifiers = 0;
  for (size_t i = 0; i < fl_value_get_length(modifiers_value); i++) {
    FlValue* name = fl_value_get_list_value(modifiers_value, i);
    if (fl_value_get_type(name) == FL_VALUE_TYPE_STRING) {
      modifiers |= hotkey_modifier(fl_value_get_string(name));
    }
  }
  if (modifiers == 0) return false;

  Display* xdisplay = GDK_DISPLAY_XDISPLAY(display);
  KeyCode keycode = hotkey_place_keycode(key);
  if (keycode == 0) {
    const KeySym keysym = hotkey_keysym(key);
    if (keysym == NoSymbol) return false;
    keycode = XKeysymToKeycode(xdisplay, keysym);
  }
  if (keycode == 0) return false;

  const Grab grab = {id, keycode, modifiers, false};
  // A grab another client holds fails with BadAccess, reported asynchronously: the trap syncs
  // with the server and catches it, instead of Xlib's default handler, which exits.
  gdk_x11_display_error_trap_push(display);
  for (unsigned int variant : kLockVariants) {
    XGrabKey(xdisplay, keycode, modifiers | variant, root_window(), False, GrabModeAsync,
             GrabModeAsync);
  }
  if (gdk_x11_display_error_trap_pop(display) != 0) {
    // release the variants this client did get
    gdk_x11_display_error_trap_push(display);
    ungrab(xdisplay, grab);
    gdk_x11_display_error_trap_pop_ignored(display);
    return false;
  }
  self->grabs.push_back(grab);
  return true;
}

// The grabbed keys come to the root window, whichever window has the focus.
static GdkFilterReturn hotkeys_filter(GdkXEvent* gdk_xevent, GdkEvent* event, gpointer data) {
  auto* self = static_cast<GlobalHotkeys*>(data);
  auto* xevent = static_cast<XEvent*>(gdk_xevent);
  if (xevent->type != KeyPress && xevent->type != KeyRelease) return GDK_FILTER_CONTINUE;
  const unsigned int state = xevent->xkey.state & kHotkeyModifiers;
  for (Grab& grab : self->grabs) {
    if (grab.keycode != xevent->xkey.keycode) continue;
    if (xevent->type == KeyRelease) {
      // the modifiers may be released first: the key alone ends the press
      if (!grab.down) continue;
      grab.down = false;
      return GDK_FILTER_REMOVE;
    }
    if (grab.modifiers != state) continue;
    if (!grab.down) {
      grab.down = true;
      g_autoptr(FlValue) id = fl_value_new_int(grab.id);
      fl_method_channel_invoke_method(self->channel, "pressed", id, nullptr, nullptr, nullptr);
    }
    return GDK_FILTER_REMOVE;
  }
  return GDK_FILTER_CONTINUE;
}

#endif  // GDK_WINDOWING_X11

// Grabs |args| (a list of {id, key, modifiers}), replacing the previous grabs; returns the ids
// that failed.
static FlValue* set_hotkeys(GlobalHotkeys* self, FlValue* args) {
#ifdef GDK_WINDOWING_X11
  ungrab_all(self);
#endif
  FlValue* failed = fl_value_new_list();
  if (args == nullptr || fl_value_get_type(args) != FL_VALUE_TYPE_LIST) return failed;
  for (size_t i = 0; i < fl_value_get_length(args); i++) {
    FlValue* hotkey = fl_value_get_list_value(args, i);
    if (fl_value_get_type(hotkey) != FL_VALUE_TYPE_MAP) continue;
    FlValue* id_value = fl_value_lookup_string(hotkey, "id");
    if (id_value == nullptr || fl_value_get_type(id_value) != FL_VALUE_TYPE_INT) continue;
    const int64_t id = fl_value_get_int(id_value);
#ifdef GDK_WINDOWING_X11
    if (grab_hotkey(self, id, hotkey)) continue;
#endif
    // not X11 (Wayland), not a valid hotkey, or taken
    fl_value_append_take(failed, fl_value_new_int(id));
  }
  return failed;
}

static void hotkeys_method_call_cb(FlMethodChannel* channel, FlMethodCall* method_call,
                                   gpointer user_data) {
  auto* self = static_cast<GlobalHotkeys*>(user_data);
  if (strcmp(fl_method_call_get_name(method_call), "setHotkeys") != 0) {
    fl_method_call_respond_not_implemented(method_call, nullptr);
    return;
  }
  g_autoptr(FlValue) failed = set_hotkeys(self, fl_method_call_get_args(method_call));
  fl_method_call_respond_success(method_call, failed, nullptr);
}

GlobalHotkeys* global_hotkeys_new(FlBinaryMessenger* messenger) {
  auto* self = new GlobalHotkeys();
  self->filter_added = false;
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  self->channel =
      fl_method_channel_new(messenger, "com.hiddify.app/hotkeys", FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(self->channel, hotkeys_method_call_cb, self, nullptr);
#ifdef GDK_WINDOWING_X11
  if (is_x11(gdk_display_get_default())) {
    gdk_window_add_filter(gdk_get_default_root_window(), hotkeys_filter, self);
    self->filter_added = true;
  }
#endif
  return self;
}

void global_hotkeys_free(GlobalHotkeys* self) {
  if (self == nullptr) return;
  fl_method_channel_set_method_call_handler(self->channel, nullptr, nullptr, nullptr);
#ifdef GDK_WINDOWING_X11
  ungrab_all(self);
  if (self->filter_added) {
    gdk_window_remove_filter(gdk_get_default_root_window(), hotkeys_filter, self);
  }
#endif
  g_object_unref(self->channel);
  delete self;
}

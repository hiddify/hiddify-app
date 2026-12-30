#include "my_application.h"

#include <cstring>

#include <epoxy/egl.h>
#include <flutter_linux/flutter_linux.h>
#ifdef GDK_WINDOWING_X11
#include <gdk/gdkx.h>
#endif

#include "flutter/generated_plugin_registrant.h"
#include "global_hotkeys.h"

struct _MyApplication
{
  GtkApplication parent_instance;
  char **dart_entrypoint_arguments;
  // the global hotkeys the user set in Settings (global_hotkeys.cc)
  GlobalHotkeys *global_hotkeys;
  FlMethodChannel *clipboard_channel;
};

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)
// The icon the .deb, the .rpm and the AppImage (AppRun) install in the hicolor theme. A file
// path would be read from the working directory, where it is not.
#define ICON_NAME "hiddify"

// True when the session is GNOME, where a client-side header bar is the native
// style. XDG_CURRENT_DESKTOP is a colon-separated list such as "ubuntu:GNOME".
static gboolean is_gnome_desktop()
{
  const gchar *desktop = g_getenv("XDG_CURRENT_DESKTOP");
  if (desktop == nullptr)
    return FALSE;
  g_auto(GStrv) names = g_strsplit(desktop, ":", -1);
  for (gchar **name = names; *name != nullptr; name++)
  {
    if (g_ascii_strcasecmp(*name, "GNOME") == 0)
      return TRUE;
  }
  return FALSE;
}

// Chooses Flutter's software renderer when GTK cannot give the window an OpenGL
// context. Flutter's view makes the same call when it is realized, and when it
// fails the view has no compositor and stays black: it does not fall back by
// itself. On Wayland with Mesa 26.3.1, GTK 3 fails with "No available
// configurations for the given pixel format", for hardware and software GL.
// The engine reads FLUTTER_LINUX_RENDERER when fl_view_new creates it, so this
// must run before that, on a realized window. A value the user set is kept.
// The check leaves OpenGL ES as this thread's EGL API, which the engine relies on.
// Returns whether the software renderer is used.
static gboolean use_software_renderer_without_opengl(GtkWindow *window)
{
  const gchar *renderer = g_getenv("FLUTTER_LINUX_RENDERER");
  if (renderer != nullptr)
    return g_strcmp0(renderer, "software") == 0;

  g_autoptr(GError) error = nullptr;
  g_autoptr(GdkGLContext) context = gdk_window_create_gl_context(
      gtk_widget_get_window(GTK_WIDGET(window)), &error);
  if (context != nullptr && gdk_gl_context_realize(context, &error))
  {
    // GTK bound desktop OpenGL to this thread for its context. The engine makes its contexts on
    // this thread without binding an API: it counts on EGL's default, OpenGL ES. With desktop
    // OpenGL left bound, the OpenGL ES context of its Wayland subsurface had to share with a
    // desktop one, which EGL lets a driver refuse (EGL_BAD_CONTEXT). Mesa accepts it; elsewhere
    // the app aborted at its first frame ("Failed to create EGL context for subsurface",
    // hiddify-app#3170).
    eglBindAPI(EGL_OPENGL_ES_API);
    return FALSE;
  }

  g_warning("OpenGL is not available (%s), so Flutter's software renderer is used",
            error != nullptr ? error->message : "unknown error");
  g_setenv("FLUTTER_LINUX_RENDERER", "software", TRUE);
  return TRUE;
}

static void queue_resize_all(GtkWidget *widget, gpointer data)
{
  gtk_widget_queue_resize(widget);
  if (GTK_IS_CONTAINER(widget))
    gtk_container_forall(GTK_CONTAINER(widget), queue_resize_all, nullptr);
}

// On Wayland, Flutter 3.50 draws into a subsurface that it moves to the window's new wl_surface
// only on realize, map and size-allocate. GTK replaces that surface on every hide and show, and
// GtkWindow maps the view before it has the new surface, so after a hide and show the window
// stayed black until it was resized. A resize once the window is on screen moves it.
static gboolean on_window_map_event(GtkWidget *window, GdkEvent *event, gpointer view)
{
  queue_resize_all(GTK_WIDGET(view), nullptr);
  return FALSE;
}

// image as PNG for the channel, or null when there is no image or it does not encode.
static FlValue *png_value(GdkPixbuf *image)
{
  gchar *buffer = nullptr;
  gsize size = 0;
  if (image == nullptr || !gdk_pixbuf_save_to_buffer(image, &buffer, &size, "png", nullptr, nullptr))
    return fl_value_new_null();
  FlValue *png = fl_value_new_uint8_list(reinterpret_cast<const uint8_t *>(buffer), size);
  g_free(buffer);
  return png;
}

// The whole screen, read from the X11 root window; null elsewhere. Where the desktop has no
// Screenshot portal (Xfce, MATE, a bare window manager) this is how the app reads a QR code on
// the screen. Wayland gives an app the screen only through the portal.
static GdkPixbuf *x11_screenshot()
{
#ifdef GDK_WINDOWING_X11
  GdkDisplay *display = gdk_display_get_default();
  if (display == nullptr || !GDK_IS_X11_DISPLAY(display))
    return nullptr;
  GdkWindow *root = gdk_get_default_root_window();
  if (root == nullptr)
    return nullptr;
  return gdk_pixbuf_get_from_window(root, 0, 0, gdk_window_get_width(root), gdk_window_get_height(root));
#else
  return nullptr;
#endif
}

// On the hiddify/clipboard channel:
//  - "image": the image on the clipboard as PNG, or null. Flutter's Clipboard reads text only.
//  - "screen": the whole screen as PNG on X11, or null where the app cannot read it.
static void on_clipboard_call(FlMethodChannel *channel, FlMethodCall *call, gpointer user_data)
{
  g_autoptr(FlMethodResponse) response = nullptr;
  const gchar *method = fl_method_call_get_name(call);
  if (strcmp(method, "image") == 0)
  {
    g_autoptr(GdkPixbuf) image = gtk_clipboard_wait_for_image(gtk_clipboard_get(GDK_SELECTION_CLIPBOARD));
    g_autoptr(FlValue) png = png_value(image);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(png));
  }
  else if (strcmp(method, "screen") == 0)
  {
    g_autoptr(GdkPixbuf) image = x11_screenshot();
    g_autoptr(FlValue) png = png_value(image);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(png));
  }
  else
  {
    response = FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
  }
  fl_method_call_respond(call, response, nullptr);
}

// Implements GApplication::activate.
static void my_application_activate(GApplication *application)
{
  MyApplication *self = MY_APPLICATION(application);

  GList *windows = gtk_application_get_windows(GTK_APPLICATION(application));
  if (windows)
  {
    gtk_window_present(GTK_WINDOW(windows->data));
    return;
  }

  GtkWindow *window =
      GTK_WINDOW(gtk_application_window_new(GTK_APPLICATION(application)));
  gtk_window_set_icon_name(window, ICON_NAME);

  // Use a header bar only in GNOME, where it is the native style. Everywhere
  // else use a plain title, so the window manager draws its own frame: on X11
  // the WM decorates the window, and on Wayland GTK asks the compositor for
  // server-side decorations (KWin and others draw their native title bar), and
  // falls back to its own title bar when the compositor has none.
  // A header bar on KDE Wayland showed an Adwaita bar with no window buttons.
  gboolean use_header_bar = is_gnome_desktop();
#ifdef GDK_WINDOWING_X11
  GdkScreen *screen = gtk_window_get_screen(window);
  if (GDK_IS_X11_SCREEN(screen))
  {
    const gchar *wm_name = gdk_x11_screen_get_window_manager_name(screen);
    use_header_bar = g_strcmp0(wm_name, "GNOME Shell") == 0;
  }
#endif
  if (use_header_bar)
  {
    GtkHeaderBar *header_bar = GTK_HEADER_BAR(gtk_header_bar_new());
    gtk_widget_show(GTK_WIDGET(header_bar));
    gtk_header_bar_set_title(header_bar, "Hiddify");
    gtk_header_bar_set_show_close_button(header_bar, TRUE);
    gtk_window_set_titlebar(window, GTK_WIDGET(header_bar));
  }
  else
  {
    gtk_window_set_title(window, "Hiddify");
  }

  gtk_window_set_default_size(window, 1280, 720);
  gtk_widget_show(GTK_WIDGET(window));
  gboolean software_renderer = use_software_renderer_without_opengl(window);

  g_autoptr(FlDartProject) project = fl_dart_project_new();
  // Flutter 3.50 turns Impeller on for every renderer, but the software renderer draws with
  // Skia, which cannot draw Impeller's text: the first frame with text aborted the app ("Impeller
  // DlText cannot be drawn to a Skia canvas"; a segfault in the release build), as on unkernel's
  // Wayland, which has no GL. FLUTTER_ENGINE_SWITCHES can still turn it on again.
  if (software_renderer)
    fl_dart_project_set_enable_impeller(project, FALSE);
  fl_dart_project_set_dart_entrypoint_arguments(project, self->dart_entrypoint_arguments);

  FlView *view = fl_view_new(project);
  gtk_widget_show(GTK_WIDGET(view));
  gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(view));

  fl_register_plugins(FL_PLUGIN_REGISTRY(view));
  self->global_hotkeys = global_hotkeys_new(fl_engine_get_binary_messenger(fl_view_get_engine(view)));
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  self->clipboard_channel = fl_method_channel_new(fl_engine_get_binary_messenger(fl_view_get_engine(view)),
                                                  "hiddify/clipboard", FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(self->clipboard_channel, on_clipboard_call, nullptr, nullptr);
  // Flutter 3.24 breaks the gtk_widget_realize solution: https://github.com/leanflutter/window_manager/issues/179#issuecomment-2299534856
  gtk_widget_hide(GTK_WIDGET(window));

  g_signal_connect(window, "map-event", G_CALLBACK(on_window_map_event), view);
  gtk_widget_grab_focus(GTK_WIDGET(view));
}

// Implements GApplication::local_command_line.
static gboolean my_application_local_command_line(GApplication *application, gchar ***arguments, int *exit_status)
{
  MyApplication *self = MY_APPLICATION(application);
  // Strip out the first argument as it is the binary name.
  self->dart_entrypoint_arguments = g_strdupv(*arguments + 1);

  g_autoptr(GError) error = nullptr;
  if (!g_application_register(application, nullptr, &error))
  {
    g_warning("Failed to register: %s", error->message);
    *exit_status = 1;
    return TRUE;
  }

  g_application_activate(application);
  *exit_status = 0;

  return FALSE;
}

// Implements GApplication::startup.
static void my_application_startup(GApplication *application)
{
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application startup.

  G_APPLICATION_CLASS(my_application_parent_class)->startup(application);
}

// Implements GApplication::shutdown.
static void my_application_shutdown(GApplication *application)
{
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application shutdown.

  G_APPLICATION_CLASS(my_application_parent_class)->shutdown(application);
}

// Implements GObject::dispose.
static void my_application_dispose(GObject *object)
{
  MyApplication *self = MY_APPLICATION(object);
  g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
  g_clear_pointer(&self->global_hotkeys, global_hotkeys_free);
  g_clear_object(&self->clipboard_channel);
  G_OBJECT_CLASS(my_application_parent_class)->dispose(object);
}

static void my_application_class_init(MyApplicationClass *klass)
{
  G_APPLICATION_CLASS(klass)->activate = my_application_activate;
  G_APPLICATION_CLASS(klass)->local_command_line = my_application_local_command_line;
  G_APPLICATION_CLASS(klass)->startup = my_application_startup;
  G_APPLICATION_CLASS(klass)->shutdown = my_application_shutdown;
  G_OBJECT_CLASS(klass)->dispose = my_application_dispose;
}

static void my_application_init(MyApplication *self) {}

MyApplication *my_application_new()
{
  g_set_prgname(APPLICATION_ID);

  return MY_APPLICATION(g_object_new(my_application_get_type(),
                                     "application-id", APPLICATION_ID,
                                     "flags", G_APPLICATION_HANDLES_COMMAND_LINE | G_APPLICATION_HANDLES_OPEN,
                                     nullptr));
}

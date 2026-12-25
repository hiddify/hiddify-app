#include "my_application.h"

#include <unistd.h>

#include <cstdio>
#include <cstring>

// The tray (tray_manager) uses libayatana-appindicator3, which warns on every start that it is
// deprecated in favour of libayatana-appindicator-glib. That library is not on Ubuntu 22.04 or
// Debian 12, so the tray stays on the old one and only this line is dropped; the library's other
// warnings (no session bus, no tray host) still show.
static void drop_appindicator_deprecation(const gchar *domain, GLogLevelFlags level, const gchar *message,
                                          gpointer data)
{
  if (message != nullptr && strstr(message, "libayatana-appindicator is deprecated") != nullptr)
    return;
  g_log_default_handler(domain, level, message, data);
}

int main(int argc, char** argv) {
  g_log_set_handler("libayatana-appindicator", G_LOG_LEVEL_WARNING, drop_appindicator_deprecation, nullptr);
  g_autoptr(MyApplication) app = my_application_new();
  const int status = g_application_run(G_APPLICATION(app), argc, argv);
  g_clear_object(&app);

  // Threads outlive the main loop: the Go core's always, and Flutter's raster thread when something
  // still holds the engine. exit() would run the destructors of the libraries they use: NVIDIA's EGL
  // freed its state under a frame being drawn, and every quit could end in a segfault
  // (hiddify-app#3083). By now the app has stopped the core and saved its state
  // (WindowNotifier.exit), so only the buffered output is left to write.
  fflush(nullptr);
  _exit(status);
}

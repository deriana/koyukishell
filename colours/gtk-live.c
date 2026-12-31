// Koyuki Shell: lets running GTK 4 programs follow the shell's colours. GTK reads the user's
// gtk.css once, when a program starts; this reads it again whenever it changes. GTK loads it as
// an input method module, through GTK_PATH, though it offers no input method.
#include <gio/gio.h>
#include <gtk/gtk.h>

static GtkCssProvider *provider;
static GFileMonitor *monitor;
static guint waiting;

static gboolean apply(gpointer data) {
    waiting = 0;
    char *path = g_build_filename(g_get_user_config_dir(), "gtk-4.0", "gtk.css", NULL);
    if (g_file_test(path, G_FILE_TEST_IS_REGULAR))
        gtk_css_provider_load_from_path(provider, path);
    g_free(path);
    return G_SOURCE_REMOVE;
}

// A little later, since a file can change in several steps.
static void changed(GFileMonitor *m, GFile *file, GFile *other, GFileMonitorEvent event, gpointer data) {
    if (!waiting)
        waiting = g_timeout_add(120, apply, NULL);
}

static gboolean start(gpointer data) {
    GdkDisplay *display = gdk_display_get_default();
    if (!display || provider)
        return G_SOURCE_REMOVE;
    // Above the copy that GTK read itself. Empty until the first change.
    provider = gtk_css_provider_new();
    gtk_style_context_add_provider_for_display(display, GTK_STYLE_PROVIDER(provider), GTK_STYLE_PROVIDER_PRIORITY_USER + 1);
    char *path = g_build_filename(g_get_user_config_dir(), "gtk-4.0", "gtk.css", NULL);
    GFile *file = g_file_new_for_path(path);
    monitor = g_file_monitor_file(file, G_FILE_MONITOR_WATCH_MOVES, NULL, NULL);
    if (monitor)
        g_signal_connect(monitor, "changed", G_CALLBACK(changed), NULL);
    g_object_unref(file);
    g_free(path);
    return G_SOURCE_REMOVE;
}

G_MODULE_EXPORT void g_io_module_load(GIOModule *module) {
    static gboolean once;
    g_type_module_use(G_TYPE_MODULE(module)); // stays
    if (!once) {
        once = TRUE;
        g_idle_add(start, NULL);
    }
}
G_MODULE_EXPORT void g_io_module_unload(GIOModule *module) {}
G_MODULE_EXPORT char **g_io_module_query(void) {
    char *none[] = { NULL };
    return g_strdupv(none);
}

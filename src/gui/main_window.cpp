#include "gui/main_window.hpp"

#include <gtk/gtk.h>
#include <iostream>

static void activate(GtkApplication *app, gpointer user_data) {
  (void)user_data;
  GtkWidget *window = gtk_application_window_new(app);
  gtk_window_set_title(GTK_WINDOW(window), "PaperGoose_Code");
  gtk_window_set_default_size(GTK_WINDOW(window), 1920, 1080);
  gtk_window_present(GTK_WINDOW(window));
}

main_window_t::main_window_t() {
#ifdef DEBUG
  std::cout << "ПРОВЕРКА КОНСТРУКТОРА ЭКЗЕМПЛЯРА КЛАССА В РЕЖИМЕ ДЕБАГА"
            << std::endl;
#endif
}

int main_window_t::run_application(int argc, char *argv[]) {
  GtkApplication *app =
      gtk_application_new("org.gtk.example", G_APPLICATION_DEFAULT_FLAGS);
  g_signal_connect(app, "activate", reinterpret_cast<GCallback>(activate),
                   nullptr);
  int status = g_application_run(G_APPLICATION(app), argc, argv);
  g_object_unref(app);
  return status;
}

main_window_t::~main_window_t() {
#ifdef DEBUG
  std::cout << "ПРОВЕРКА ДЕКОНСТРУКТОРА ЭКЗЕМПЛЯРА КЛАССА В РЕЖИМЕ ДЕБАГА"
            << std::endl;
#endif
}

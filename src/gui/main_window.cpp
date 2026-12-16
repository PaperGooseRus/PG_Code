#include "gui/main_window.hpp"

#include <gtk/gtk.h>
#include <iostream>

#include "gui/sector_layout.hpp"

static void activate(GtkApplication *app, gpointer user_data) {
  (void)user_data;
  GtkWidget *window = gtk_application_window_new(app);
  gtk_window_set_title(GTK_WINDOW(window), "PaperGoose_Code");
  gtk_window_set_default_size(GTK_WINDOW(window), 1920, 1080);

  sector_layout_t layout;

  GtkWidget *btn_top_left = gtk_button_new_with_label("Top Left");
  GtkWidget *btn_top_right = gtk_button_new_with_label("Top Right");
  GtkWidget *btn_bottom = gtk_button_new_with_label("Down (both bottom)");

  if (!layout.attach(btn_top_left, layout_region_t::top_left)) {
    g_warning("failed to attach top_left");
  }
  if (!layout.attach(btn_top_right, layout_region_t::top_right)) {
    g_warning("failed to attach top_right");
  }
  if (!layout.attach(btn_bottom, layout_region_t::down)) {
    g_warning("failed to attach down");
  }

  gtk_window_set_child(GTK_WINDOW(window), layout.widget());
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

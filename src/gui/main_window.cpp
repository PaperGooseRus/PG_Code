#include "gui/main_window.hpp"

#include <gtk/gtk.h>
#include <iostream>

#include "gui/sector_layout.hpp"

// «Джеймс Мориарти» — не просто окно, а инструмент для тех, кто
// понимает каждый шаг: от препроцессора до линковщика, от байта до
// исходника. Здесь мы не спрашиваем разрешения — мы строим карту.
static void activate(GtkApplication *app, gpointer user_data) {
  (void)user_data;
  GtkWidget *window = gtk_application_window_new(app);
  gtk_window_set_title(GTK_WINDOW(window), "James Moriarty");
  gtk_window_set_default_size(GTK_WINDOW(window), 1920, 1080);

  sector_layout_t layout;
  layout.set_spacing(8, 8);
  layout.set_margins(12, 12, 12, 12);

  GtkWidget *btn_top_left = gtk_button_new_with_label("Top Left");
  GtkWidget *btn_top_right = gtk_button_new_with_label("Top Right");
  GtkWidget *btn_bottom = gtk_button_new_with_label("Down (both bottom)");

  // top_left: минимум 200x100, растягивается.
  if (!layout.attach(btn_top_left, layout_region_t::top_left,
                     region_limits_t{200, 100, 0, 0})) {
    g_warning("Moriarty: failed to attach top_left");
  }
  // top_right: без лимитов.
  if (!layout.attach(btn_top_right, layout_region_t::top_right)) {
    g_warning("Moriarty: failed to attach top_right");
  }
  // down: минимум 400x100, максимум по высоте 300 (не растягивается вверх).
  if (!layout.attach(btn_bottom, layout_region_t::down,
                     region_limits_t{400, 100, 0, 300})) {
    g_warning("Moriarty: failed to attach down");
  }

  gtk_window_set_child(GTK_WINDOW(window), layout.widget());
  gtk_window_present(GTK_WINDOW(window));
}

main_window_t::main_window_t() {
#ifdef DEBUG
  std::cout << "Moriarty: конструктор экземпляра класса (DEBUG)" << std::endl;
#endif
}

int main_window_t::run_application(int argc, char *argv[]) {
  GtkApplication *app =
      gtk_application_new("com.jamesmoriarty.app", G_APPLICATION_DEFAULT_FLAGS);
  g_signal_connect(app, "activate", reinterpret_cast<GCallback>(activate),
                   nullptr);
  int status = g_application_run(G_APPLICATION(app), argc, argv);
  g_object_unref(app);
  return status;
}

main_window_t::~main_window_t() {
#ifdef DEBUG
  std::cout << "Moriarty: деструктор экземпляра класса (DEBUG)" << std::endl;
#endif
}

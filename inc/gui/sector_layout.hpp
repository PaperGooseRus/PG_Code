#ifndef INC_GUI_SECTOR_LAYOUT_HPP
#define INC_GUI_SECTOR_LAYOUT_HPP

#include <cstddef>
#include <gtk/gtk.h>

#include "gui/layout_region.hpp"

// Лимиты размера региона. 0 означает «не ограничено».
struct region_limits_t {
  int min_width = 0;
  int min_height = 0;
  int max_width = 0;
  int max_height = 0;
};

// Контейнер, раскладывающий дочерние виджеты по 4 секторам (2x2 grid).
// Регионы не должны пересекаться: каждый виджет занимает свой набор четвертей.
class sector_layout_t {
public:
  sector_layout_t();
  ~sector_layout_t();

  sector_layout_t(const sector_layout_t &) = delete;
  sector_layout_t &operator=(const sector_layout_t &) = delete;

  // Прикрепить виджет к региону с опциональными лимитами размера.
  // Возвращает false, если регион уже занят, region == none, регион не
  // является прямоугольником в 2x2, либо виджет уже имеет родителя.
  bool attach(GtkWidget *widget, layout_region_t region,
              region_limits_t limits = {});

  // Открепить виджет (если он был прикреплён). Не освобождает виджет.
  bool detach(GtkWidget *widget);

  // Изменить лимиты уже прикреплённого виджета.
  bool set_limits(GtkWidget *widget, region_limits_t limits);

  // Управление растяжением региона. По умолчанию hexpand=vexpand=true.
  bool set_region_expand(GtkWidget *widget, bool hexpand, bool vexpand);

  // Промежутки между столбцами и строками.
  void set_spacing(int column_spacing, int row_spacing);

  // Внешние отступы контейнера.
  void set_margins(int top, int bottom, int left, int right);

  // GtkWidget* контейнера для вставки в окно.
  GtkWidget *widget() const noexcept;

private:
  struct entry_t {
    GtkWidget *widget;
    layout_region_t region;
    region_limits_t limits;
  };

  GtkWidget *grid_ = nullptr;
  entry_t entries_[8]{};
  std::size_t count_ = 0;
};

#endif // INC_GUI_SECTOR_LAYOUT_HPP

#ifndef INC_GUI_SECTOR_LAYOUT_HPP
#define INC_GUI_SECTOR_LAYOUT_HPP

#include <cstddef>
#include <gtk/gtk.h>

#include "gui/layout_region.hpp"

// Контейнер, раскладывающий дочерние виджеты по 4 секторам (2x2 grid).
// Регионы не должны пересекаться: каждый виджет занимает свой набор четвертей.
class sector_layout_t {
public:
  sector_layout_t();
  ~sector_layout_t();

  sector_layout_t(const sector_layout_t &) = delete;
  sector_layout_t &operator=(const sector_layout_t &) = delete;

  // Прикрепить виджет к региону. Возвращает false, если регион уже занят,
  // region == none, регион не является прямоугольником в 2x2, либо
  // виджет уже имеет родителя. Владение виджетом переходит к контейнеру.
  bool attach(GtkWidget *widget, layout_region_t region);

  // Открепить виджет (если он был прикреплён). Не освобождает виджет.
  bool detach(GtkWidget *widget);

  // GtkWidget* контейнера для вставки в окно.
  GtkWidget *widget() const noexcept;

private:
  struct entry_t {
    GtkWidget *widget;
    layout_region_t region;
  };

  GtkWidget *grid_ = nullptr;
  entry_t entries_[8]{};
  std::size_t count_ = 0;
};

#endif // INC_GUI_SECTOR_LAYOUT_HPP

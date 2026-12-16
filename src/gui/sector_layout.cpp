#include "gui/sector_layout.hpp"

#include <algorithm>

namespace {

// Преобразовать регион в (col, row, width, height) для GtkGrid.
// Возвращает false, если регион не является прямоугольником в 2x2
// (например, диагональ TL|BR).
bool region_to_rect(layout_region_t region, int &col, int &row, int &width,
                    int &height) noexcept {
  using r = layout_region_t;
  const auto raw = static_cast<std::uint8_t>(region);
  switch (raw) {
  case static_cast<std::uint8_t>(r::top_left):
    col = 0;
    row = 0;
    width = 1;
    height = 1;
    return true;
  case static_cast<std::uint8_t>(r::top_right):
    col = 1;
    row = 0;
    width = 1;
    height = 1;
    return true;
  case static_cast<std::uint8_t>(r::bot_left):
    col = 0;
    row = 1;
    width = 1;
    height = 1;
    return true;
  case static_cast<std::uint8_t>(r::bot_right):
    col = 1;
    row = 1;
    width = 1;
    height = 1;
    return true;
  case static_cast<std::uint8_t>(r::top):
    col = 0;
    row = 0;
    width = 2;
    height = 1;
    return true;
  case static_cast<std::uint8_t>(r::down):
    col = 0;
    row = 1;
    width = 2;
    height = 1;
    return true;
  case static_cast<std::uint8_t>(r::left):
    col = 0;
    row = 0;
    width = 1;
    height = 2;
    return true;
  case static_cast<std::uint8_t>(r::right):
    col = 1;
    row = 0;
    width = 1;
    height = 2;
    return true;
  case static_cast<std::uint8_t>(r::all):
    col = 0;
    row = 0;
    width = 2;
    height = 2;
    return true;
  default:
    return false;
  }
}

// Применить лимиты к виджету: min — через size_request, max — через
// hexpand/vexpand (если max > 0, запрещаем растягивание за пределы max
// средствами GTK нельзя, поэтому max используется только как «не растягивать»).
// Возвращает false, если min > max (противоречивые лимиты).
bool apply_limits(GtkWidget *widget, region_limits_t limits) noexcept {
  if (limits.min_width < 0 || limits.min_height < 0 || limits.max_width < 0 ||
      limits.max_height < 0) {
    return false;
  }
  if (limits.max_width > 0 && limits.min_width > limits.max_width) {
    return false;
  }
  if (limits.max_height > 0 && limits.min_height > limits.max_height) {
    return false;
  }
  gtk_widget_set_size_request(widget, limits.min_width, limits.min_height);
  if (limits.max_width > 0) {
    gtk_widget_set_hexpand(widget, FALSE);
  }
  if (limits.max_height > 0) {
    gtk_widget_set_vexpand(widget, FALSE);
  }
  return true;
}

} // namespace

sector_layout_t::sector_layout_t() {
  grid_ = gtk_grid_new();
  gtk_grid_set_row_homogeneous(GTK_GRID(grid_), TRUE);
  gtk_grid_set_column_homogeneous(GTK_GRID(grid_), TRUE);
  gtk_widget_set_hexpand(grid_, TRUE);
  gtk_widget_set_vexpand(grid_, TRUE);
}

sector_layout_t::~sector_layout_t() {
  if (grid_ != nullptr && gtk_widget_get_parent(grid_) == nullptr) {
    g_object_unref(grid_);
  }
}

GtkWidget *sector_layout_t::widget() const noexcept { return grid_; }

bool sector_layout_t::attach(GtkWidget *widget, layout_region_t region,
                             region_limits_t limits) {
  if (widget == nullptr || region_is_empty(region)) {
    return false;
  }
  if (gtk_widget_get_parent(widget) != nullptr) {
    return false;
  }
  int col = 0;
  int row = 0;
  int width = 0;
  int height = 0;
  if (!region_to_rect(region, col, row, width, height)) {
    return false;
  }
  for (std::size_t i = 0; i < count_; ++i) {
    const auto existing = static_cast<std::uint8_t>(entries_[i].region);
    const auto incoming = static_cast<std::uint8_t>(region);
    if ((existing & incoming) != 0U) {
      return false;
    }
  }
  if (count_ >= 8) {
    return false;
  }
  if (!apply_limits(widget, limits)) {
    return false;
  }
  if (limits.max_width == 0) {
    gtk_widget_set_hexpand(widget, TRUE);
  }
  if (limits.max_height == 0) {
    gtk_widget_set_vexpand(widget, TRUE);
  }
  gtk_grid_attach(GTK_GRID(grid_), widget, col, row, width, height);
  entries_[count_++] = entry_t{widget, region, limits};
  return true;
}

bool sector_layout_t::detach(GtkWidget *widget) {
  if (widget == nullptr) {
    return false;
  }
  for (std::size_t i = 0; i < count_; ++i) {
    if (entries_[i].widget == widget) {
      gtk_grid_remove(GTK_GRID(grid_), widget);
      entries_[i] = entries_[--count_];
      return true;
    }
  }
  return false;
}

bool sector_layout_t::set_limits(GtkWidget *widget, region_limits_t limits) {
  if (widget == nullptr) {
    return false;
  }
  for (std::size_t i = 0; i < count_; ++i) {
    if (entries_[i].widget == widget) {
      if (!apply_limits(widget, limits)) {
        return false;
      }
      entries_[i].limits = limits;
      return true;
    }
  }
  return false;
}

bool sector_layout_t::set_region_expand(GtkWidget *widget, bool hexpand,
                                        bool vexpand) {
  if (widget == nullptr) {
    return false;
  }
  for (std::size_t i = 0; i < count_; ++i) {
    if (entries_[i].widget == widget) {
      gtk_widget_set_hexpand(widget, hexpand ? TRUE : FALSE);
      gtk_widget_set_vexpand(widget, vexpand ? TRUE : FALSE);
      return true;
    }
  }
  return false;
}

void sector_layout_t::set_spacing(int column_spacing, int row_spacing) {
  // guint — беззнаковый; отрицательные значения бессмысленны и опасны.
  const guint col = static_cast<guint>(std::max(0, column_spacing));
  const guint row = static_cast<guint>(std::max(0, row_spacing));
  gtk_grid_set_column_spacing(GTK_GRID(grid_), col);
  gtk_grid_set_row_spacing(GTK_GRID(grid_), row);
}

void sector_layout_t::set_margins(int top, int bottom, int left, int right) {
  gtk_widget_set_margin_top(grid_, top);
  gtk_widget_set_margin_bottom(grid_, bottom);
  gtk_widget_set_margin_start(grid_, left);
  gtk_widget_set_margin_end(grid_, right);
}

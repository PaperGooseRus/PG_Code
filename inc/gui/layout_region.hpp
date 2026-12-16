#ifndef INC_GUI_LAYOUT_REGION_HPP
#define INC_GUI_LAYOUT_REGION_HPP

#include <cstdint>

// Регион окна. Значения — битовая маска из четырёх четвертей (2x2 grid).
// top / down / left / right / all — композиции четвертей.
enum class layout_region_t : std::uint8_t {
  none = 0,
  top_left = 1U << 0,
  top_right = 1U << 1,
  bot_left = 1U << 2,
  bot_right = 1U << 3,
  top = top_left | top_right,
  down = bot_left | bot_right,
  left = top_left | bot_left,
  right = top_right | bot_right,
  all = top_left | top_right | bot_left | bot_right,
};

constexpr layout_region_t operator|(layout_region_t lhs,
                                    layout_region_t rhs) noexcept {
  return static_cast<layout_region_t>(static_cast<std::uint8_t>(lhs) |
                                      static_cast<std::uint8_t>(rhs));
}

constexpr layout_region_t operator&(layout_region_t lhs,
                                    layout_region_t rhs) noexcept {
  return static_cast<layout_region_t>(static_cast<std::uint8_t>(lhs) &
                                      static_cast<std::uint8_t>(rhs));
}

constexpr bool region_is_empty(layout_region_t region) noexcept {
  return static_cast<std::uint8_t>(region) == 0U;
}

#endif // INC_GUI_LAYOUT_REGION_HPP

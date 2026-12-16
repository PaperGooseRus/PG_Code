#include "gui/main_window.hpp"

#include <iostream>

main_window_t::main_window_t() {
#ifdef DEBUG
  std::cout << "ПРОВЕРКА КОНСТРУКТОРА ЭКЗЕМПЛЯРА КЛАССА В РЕЖИМЕ ДЕБАГА"
            << std::endl;
#endif
}

main_window_t::~main_window_t() {
#ifdef DEBUG
  std::cout << "ПРОВЕРКА ДЕКОНСТРУКТОРА ЭКЗЕМПЛЯРА КЛАССА В РЕЖИМЕ ДЕБАГА"
            << std::endl;
#endif
}

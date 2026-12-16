#include <iostream>
#include <string_view>

#include "gui/main_window.hpp"

int main(int argc, char *argv[]) {
  // Smoke-test режим: не открывать окно, сразу завершиться с кодом 0.
  // Используется CTest'ом, чтобы не ждать закрытия GUI.
  if (argc > 1 && std::string_view(argv[1]) == "--smoke-test") {
    std::cout << "SMOKE TEST OK" << std::endl;
    return 0;
  }

  std::cout << "START PaperGoose_Code" << std::endl;

  main_window_t main_window;
  int status = main_window_t::run_application(argc, argv);

  std::cout << "EXIT PaperGoose_Code: " << status << std::endl;
  return status;
}

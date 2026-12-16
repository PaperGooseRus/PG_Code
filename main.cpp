#include <iostream>

#include "gui/main_window.hpp"

int main(int argc, char *argv[]) {
  std::cout << "START PaperGoose_Code" << std::endl;

  main_window_t main_window;
  int status = main_window_t::run_application(argc, argv);

  std::cout << "EXIT PaperGoose_Code: " << status << std::endl;
  return status;
}

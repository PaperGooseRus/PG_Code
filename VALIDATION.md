# Отчёт проверки поставки

## Фактически выполнено в доступной Linux-среде

| Проверка | Результат |
| --- | --- |
| GCC 14.2: Debug с исходными CXX_FLAGS/LINK_FLAGS, -std=c++17, -DDEBUG | PASS, сборка/линковка 0 |
| Запуск Debug | PASS, код 0; конструктор и деструктор отработали |
| GCC 14.2: Release с исходными CXX_FLAGS/LINK_FLAGS, -std=c++17, -O2 -DNDEBUG | PASS, сборка/линковка 0 |
| Запуск Release | PASS, код 0 |
| Git 2.56.1: status с исключениями config и служебных папок | PASS, включены только нужные изменения вне config |
| Git 2.56.1: git add с исключениями build/logs/.cache/.vs | PASS, staged только config/RC.txt и исходные тестовые файлы |
| Статический контроль BAT | PASS: 9 BAT, уникальные метки и целевые goto/call, 13 этапов, все модули найдены, UTF-8 без BOM + CRLF |
| JSON VS Code, YAML CI | PASS: прочитаны парсерами |
| C/C++ исходники, config, docs | PASS: совпадают с оригиналом побайтно |
| PowerShell | PASS: .ps1 отсутствуют, BAT не вызывают PowerShell |

## Не выполнено в данной среде
Windows CMD/Wine, CMake, Ninja, clang-format, clang-tidy, Doxygen, GDB, Dr. Memory недоступны. Установка недоступных инструментов здесь не выполнена (нет прав на системный пакетный менеджер). Поэтому не заявляется успешный прогон BAT, обновлённого CMake/CTest, инструментов Windows или GitHub Actions. Проверка меток и структуры не эквивалентна запуску Windows CMD.

## Контрольные сценарии на Windows
- tests/git_version_test.bat: 6 тестов (RC 08→9, config-only, коммит с версией, rollback принудительно неуспешного hook, -NoCommit, неверный RC).
- tests/pipeline_test.bat: пропуск проверок не увеличивает RC; ошибка компиляции не допускает версионирование/коммит. Оба используют изолированный TEMP-репозиторий.
- build.bat -NoPause -NoGit: полный проход обязательных этапов без изменения локального RC; затем с -DrMemory -Gdb при установленных инструментах.
- build.bat -NoPause: после подтверждения работоспособности и проверки git status проверить увеличение RC и автоматический коммит (при изменениях вне config). 

Проверка фактического запуска в целевой среде всё ещё необходима.
Debug: GCC compile/link=0; application exit=0
START PaperGoose_Code
ПРОВЕРКА КОНСТРУКТОРА ЭКЗЕМПЛЯРА КЛАССА В РЕЖИМЕ ДЕБАГА
ПРОВЕРКА ДЕКОНСТРУКТОРА ЭКЗЕМПЛЯРА КЛАССА В РЕЖИМЕ ДЕБАГА

Release: GCC compile/link=0; application exit=0
START PaperGoose_Code

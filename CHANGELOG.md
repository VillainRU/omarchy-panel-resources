# Changelog

## 0.7.0 — Redesigned bar and sensor panel

### English

- Added fixed-width bar readings with icons, theme-aware highlights and a
  full-width underline while settings are open. Click the gauge to configure.
- Added CPU, RAM and GPU usage gauges, compact sensor rows with hover details,
  and a redesigned Dependencies tab.

### Русский

- На панели появились значки и поля фиксированной ширины. Пока настройки
  открыты, значения подсвечены цветом темы, а виджет подчёркнут по всей ширине.
  Настройки открываются по нажатию на спидометр.
- Добавлены шкалы загрузки CPU, RAM и GPU, компактные строки датчиков
  с подсказками при наведении. Обновлена вкладка «Зависимости».

## 0.6.0 — Lower CPU usage and reliable VRAM temperature selection

### English

- Fixed a bug where selecting AMD VRAM temperature could leave all sensors
  polling after the popup closed. Changes now apply without a restart.
- Full polling runs only while **System** is visible on at least one monitor.
  **Dependencies** uses the same selected-only polling as the closed popup.
  Startup and hardware rescans still refresh the full inventory.
- Reduced collector CPU time by stopping memory reads once the requested
  fields are found, caching unchanged descriptions and speeding up text checks.
- Unchanged samples no longer trigger full JSON comparisons or model updates.
  Existing settings, refresh intervals and dependencies stay the same.

### Русский

- Исправлена ошибка: при выборе температуры видеопамяти AMD после закрытия
  окна мог продолжаться опрос всех датчиков. Перезапуск не нужен.
- Полный опрос идёт, пока «Система» видна хотя бы на одном мониторе.
  На вкладке «Зависимости» и при закрытом окне опрашиваются только выбранные
  показатели. При запуске и повторном поиске проверяются все датчики.
- Сборщик прекращает чтение данных о памяти, как только находит нужные поля,
  кеширует описания и быстрее обрабатывает текст.
- Одинаковые показания больше не требуют сравнения полных JSON-строк
  и обновления моделей. Настройки, интервалы и зависимости не изменились.

### Collector benchmark / Замер сборщика

| Mode / Режим | 0.5.0 | 0.6.0 |
| --- | ---: | ---: |
| Default / По умолчанию | 2.934 ms | 1.884 ms |
| RAM instead of CPU temperature / RAM вместо температуры CPU | 3.606 ms | 2.143 ms |
| System, 15 sensors / Система, 15 датчиков | 9.570 ms | 5.014 ms |

Mean collector CPU time per sample on one AMD system, six samples per mode
at 2-second intervals, excluding startup, child processes and the UI.
Results vary by hardware and load. Run `make bench` for a local measurement.

Среднее время CPU сборщика на одно обновление на одном ПК с AMD: шесть
замеров на режим с интервалом 2 с, без запуска, дочерних процессов и отрисовки.
Результат зависит от оборудования и нагрузки. Локальная проверка: `make bench`.

## 0.5.0

- Update collector settings over stdin without restarting hardware discovery.
- Poll all sensors while any popup is open; otherwise poll selected metrics.
- Keep shared QML model rows and delegates stable, and load popups on first use.
- Cache metric labels, send compact samples, and refresh disk usage every 30 seconds.
- Skip disabled NVIDIA polling; bound automatic rescans and drain old NVIDIA samples.
- Reject malformed snapshots, mark unavailable values, and back off failed restarts.
- Suppress the host indicator when drawing the plugin's full-width underline.
- Test control messages, disabled NVIDIA, sensor failures, EOF shutdown, QML model
  stability across two views, unchanged collector PID, and recovery from invalid JSON.

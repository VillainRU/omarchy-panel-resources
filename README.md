# Panel Resources

Live CPU, memory, disk, AMD, and NVIDIA telemetry for the Omarchy bar — compact, configurable, and private.

[Omarchy Marketplace](https://plugins.omarchy.org/plugin.html?id=io.github.villainru.panel-resources) · [English](#english) · [Русский](#русский)

![Panel Resources panel](preview.png)

**Version:** Omarchy plugin `0.6.0`

## English

### Highlights

- Select only the metrics you want on the bar.
- Monitor CPU load, temperature, power, and frequency; RAM, swap, and root disk usage.
- Read AMD and NVIDIA load, temperatures, VRAM, power, fan, and clock data when supported by the hardware.
- Open `btop`, `amdgpu_top`, or `nvtop` by clicking a metric.
- One persistent collector serves every monitor without network access or elevated privileges.

### Install

```bash
omarchy plugin add https://github.com/VillainRU/omarchy-panel-resources.git --enable
```

If the widget is not placed automatically, add it to the right section:

```bash
omarchy plugin enable io.github.villainru.panel-resources right
```

### Use and configure

Click the gauge icon to open the panel or right-click it to rescan hardware. While the panel is open, the bar highlights the readings and underlines the entire widget.

The **System** tab shows CPU, RAM and GPU usage when available. Hover over a row for sensor details and use its switch to show the reading on the bar. **Dependencies** lists drivers and optional monitors. The refresh interval ranges from 1 to 30 seconds and defaults to 2 seconds.

Only sensors exposed by the current machine are shown. The interface uses Russian for `ru_*` locales and English otherwise.

All sensors refresh while the **System** tab is visible on any monitor. Closing the last System tab or switching it to **Dependencies** resumes polling only the metrics selected for the bar. Disk usage updates every 30 seconds. Settings take effect without restarting the collector, and unavailable readings display **—**.

### Update and diagnose

```bash
omarchy plugin update io.github.villainru.panel-resources --yes
```

If a sensor is missing, check the **Dependencies** tab and right-click the widget to refresh detection. Detailed views require `btop` for system metrics, `amdgpu_top` for AMD, or `nvtop` for NVIDIA.

### Remove

```bash
omarchy plugin remove io.github.villainru.panel-resources
```

## Русский

Показывает телеметрию процессора, памяти, диска и видеокарты прямо в панели Omarchy — компактно, настраиваемо и без отправки данных в сеть.

### Возможности

- Выбор только нужных показателей для панели.
- Загрузка, температура, мощность и частота процессора; использование RAM, swap и корневого диска.
- Загрузка, температуры, VRAM, мощность, вентилятор и частота AMD и NVIDIA, если оборудование предоставляет эти данные.
- Запуск `btop`, `amdgpu_top` или `nvtop` нажатием на показатель.
- Один постоянный сборщик для всех мониторов без root-прав и сетевых запросов.

### Установка

```bash
omarchy plugin add https://github.com/VillainRU/omarchy-panel-resources.git --enable
```

Если виджет не появился автоматически, добавьте его в правую секцию:

```bash
omarchy plugin enable io.github.villainru.panel-resources right
```

### Использование и настройка

Нажмите на значок спидометра, чтобы открыть окно, или щёлкните по нему правой кнопкой для повторного поиска оборудования. Пока окно открыто, значения на панели подсвечены, а подчёркивание занимает всю ширину виджета.

На вкладке **Система** видна загрузка CPU, RAM и GPU при наличии соответствующих датчиков. Наведите курсор на строку для подробностей и включите переключатель, чтобы вывести показатель на панель. Вкладка **Зависимости** показывает драйверы и дополнительные мониторы. Интервал обновления настраивается от 1 до 30 секунд, по умолчанию — 2 секунды.

Отображаются только датчики, доступные на текущем компьютере. Для локали `ru_*` используется русский интерфейс, для остальных — английский.

Все датчики обновляются, пока вкладка **Система** видна хотя бы на одном мониторе. Если закрыть последнюю такую вкладку или переключиться на **Зависимости**, останутся только выбранные для панели показатели. Заполнение диска обновляется раз в 30 секунд. Настройки применяются без перезапуска сборщика; недоступные значения обозначаются **—**.

### Обновление и диагностика

```bash
omarchy plugin update io.github.villainru.panel-resources --yes
```

Если датчик не появился, проверьте вкладку **Зависимости** и обновите обнаружение правой кнопкой мыши. Для подробного просмотра нужны `btop` для системных показателей, `amdgpu_top` для AMD или `nvtop` для NVIDIA.

### Удаление

```bash
omarchy plugin remove io.github.villainru.panel-resources
```

## Architecture and privacy / Архитектура и приватность

One shared QML service supervises a persistent collector. Hardware is detected at startup and rescanned after read failures, a manual refresh, or ten minutes. Outside the System tab, routine samples read only enabled metrics. Telemetry stays local; network access is used only to install or update the plugin and to open fixed dependency links.

Один общий QML-сервис управляет постоянным сборщиком. Оборудование определяется при запуске и повторно проверяется после ошибок чтения, ручного обновления или через десять минут. Когда вкладка «Система» скрыта, при обычном опросе читаются только выбранные показатели. Телеметрия остаётся локальной; сеть нужна только для установки, обновления и открытия фиксированных ссылок на зависимости.

The popup loads on first use. Shared models update rows in place; automatic rescans are limited to once per 30 seconds, and failed collectors retry after 1, 2, 5, then 15 seconds.

Окно загружается при первом открытии. Общие модели обновляют строки на месте; автоматическое обнаружение ограничено одним разом в 30 секунд, повторные запуски после сбоя происходят через 1, 2, 5 и затем 15 секунд.

## Development / Разработка

```bash
make check   # JSON, Bash, model, security, locale, QML, and Omarchy validation
make bench   # Optional Linux collector benchmark, three modes, about 36 seconds
```

See [AGENTS.md](AGENTS.md) for contributor guidelines.

Release notes: [CHANGELOG.md](CHANGELOG.md).

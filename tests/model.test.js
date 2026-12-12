const assert = require("node:assert/strict")
const Model = require("../Model.js")

const fallback = Model.safeSnapshot("not-json")
assert.deepEqual(fallback.metrics, [])
assert.deepEqual(fallback.dependencies, [])
assert.equal(fallback.gpuVendor, "none")
assert.equal(fallback.language, "en")

assert.equal(Model.normalizeLanguage("ru_RU.UTF-8"), "ru")
assert.equal(Model.normalizeLanguage("en_US.UTF-8"), "en")
assert.equal(Model.normalizeLanguage("de_DE.UTF-8"), "en")
assert.equal(Model.textFor("ru", "showOnBar"), "Показать на панели")
assert.equal(Model.textFor("en", "showOnBar"), "Show on bar")
assert.equal(Model.textFor("ru", "dependencies"), "Зависимости")
assert.equal(Model.metricValueTemplate("cpu.load"), "100%")
assert.equal(Model.metricValueTemplate("gpu.hotspot"), "100°C")
assert.equal(Model.metricValueTemplate("gpu.fan"), "9999RPM")
assert.equal(Model.metricValueTemplate("cpu.power"), "999W")
assert.equal(Model.normalizeRefreshIntervalMs(undefined), 2000)
assert.equal(Model.normalizeRefreshIntervalMs(0), 2000)
assert.equal(Model.normalizeRefreshIntervalMs("10"), 10000)
assert.equal(Model.normalizeRefreshIntervalMs(60), 30000)
assert.equal(
  Model.enabledMetricCsv({}),
  "cpu.load,cpu.temp,gpu.load,gpu.temp,gpu.hotspot"
)
assert.equal(Model.enabledMetricCsv({ "cpu.load": false, "gpu.power": true }), "cpu.temp,gpu.load,gpu.temp,gpu.hotspot,gpu.power")

const snapshot = Model.safeSnapshot(JSON.stringify({
  language: "ru_RU",
  gpuVendor: "amd",
  gpuTool: "amdgpu_top",
  dependencies: [
    { id: "linux.hwmon", installed: true },
    { id: "btop", installed: false },
    { id: "amdgpu", installed: true },
    { id: "amdgpu_top", installed: true }
  ],
  metrics: [
    { id: "cpu.load", kind: "system", label: "CPU load", shortLabel: "CPU", value: "8%", detail: "All cores" },
    { id: "cpu.power", kind: "system", label: "CPU power", shortLabel: "CPU W", value: "40W", detail: "zenpower" },
    { id: "gpu.hotspot", kind: "gpu", label: "GPU Hotspot", shortLabel: "HOT", value: "36°C", detail: "junction" },
    { id: "gpu.power", kind: "gpu", label: "GPU power", shortLabel: "GPU W", value: "41W", detail: "PPT" }
  ]
}))

assert.equal(snapshot.gpuVendor, "amd")
assert.equal(snapshot.language, "ru")
assert.equal(snapshot.dependencies.length, 4)
assert.equal(snapshot.dependencies[1].id, "btop")
assert.equal(snapshot.dependencies[1].installed, false)
assert.equal(Model.dependencyInfo("btop").name, "btop")
assert.match(Model.dependencyInfo("btop").url, /^https:\/\/github\.com\//)
assert.equal(Model.dependencyInfo("unknown"), null)
assert.equal(Model.metricsForKind(snapshot.metrics, "gpu").length, 2)
assert.equal(Model.isEnabled({}, "cpu.load"), true)
assert.equal(Model.isEnabled({}, "gpu.hotspot"), true)
assert.equal(Model.isEnabled({}, "gpu.power"), false)
assert.equal(Model.isEnabled({ "gpu.power": true }, "gpu.power"), true)
assert.equal(Model.isEnabled({ "cpu.load": false }, "cpu.load"), false)
assert.equal(Model.visibleMetrics(snapshot.metrics, {}).length, 2)
assert.equal(Model.metricById(snapshot.metrics, "gpu.hotspot").kind, "gpu")
assert.equal(Model.metricById(snapshot.metrics, "cpu.power").kind, "system")

const partial = Model.safeSnapshot(JSON.stringify({
  complete: false,
  language: "ru",
  gpuVendor: "amd",
  dependencies: [{ id: "btop", installed: true }],
  metrics: [
    { id: "cpu.load", kind: "system", label: "CPU load", shortLabel: "CPU", value: "42%", detail: "All cores" }
  ]
}))
const merged = Model.mergeSnapshot(snapshot, partial)
assert.equal(merged.metrics.length, snapshot.metrics.length)
assert.equal(Model.metricById(merged.metrics, "cpu.load").value, "42%")
assert.equal(Model.metricById(merged.metrics, "gpu.hotspot").value, "36°C")
assert.equal(merged.complete, false)

const hostileMetrics = []
for (let i = 0; i < 4; i++) {
  hostileMetrics.push({
    id: i === 0 ? "cpu.load" : (i % 2 ? "gpu.load" : "unknown." + i),
    kind: "attacker",
    label: "<b>Load</b>\u0000" + "x".repeat(100),
    shortLabel: "<CPU>&" + "x".repeat(20),
    value: "<img src=x>99%\n",
    detail: "\u001b[31m<script>alert(1)</script>" + "d".repeat(200)
  })
}
const hostile = Model.safeSnapshot(JSON.stringify({
  language: "en",
  gpuVendor: "nvidia<script>",
  gpuTool: "sh",
  gpuName: "<b>GPU</b>\u0007",
  dependencies: [
    { id: "btop", installed: "yes", url: "file:///etc/passwd", name: "attacker" },
    { id: "unknown", installed: true, url: "https://evil.example" },
    { id: "btop", installed: true }
  ],
  metrics: hostileMetrics
}))
assert.equal(hostile.gpuVendor, "none")
assert.equal(hostile.gpuTool, "")
assert.equal(hostile.metrics.length, 2)
assert.deepEqual(hostile.dependencies, [{ id: "btop", installed: false }])
for (const metric of hostile.metrics) {
  assert.equal(Model.expectedMetricKind(metric.id), metric.kind)
  assert.ok(metric.label.length <= 64)
  assert.ok(metric.shortLabel.length <= 12)
  assert.ok(metric.value.length <= 16)
  assert.ok(metric.detail.length <= 96)
  assert.doesNotMatch(metric.label + metric.shortLabel + metric.value + metric.detail, /[<>&\u0000-\u001f\u007f-\u009f]/)
}
assert.deepEqual(Model.safeSnapshot("x".repeat(8193)).metrics, [])
assert.deepEqual(Model.normalizeEnabled({ "cpu.load": true, "evil.metric": true }), { "cpu.load": true })


for (const raw of ['not-json', '[]', '{}', '{"version":2,"metrics":[]}']) {
  assert.equal(Model.safeSnapshot(raw).valid, false)
  assert.equal(Model.mergeSnapshot(snapshot, Model.safeSnapshot(raw)), snapshot)
}
const delta = Model.safeSnapshot(JSON.stringify({
  version: 1, complete: false, sampled: 'cpu.load,gpu.hotspot',
  metrics: [{id: 'cpu.load', value: '55%', detail: 'current'}]
}), snapshot)
const updated = Model.mergeSnapshot(snapshot, delta)
assert.equal(Model.metricById(updated.metrics, 'cpu.load').label, 'CPU load')
assert.equal(Model.metricById(updated.metrics, 'gpu.hotspot').value, '—')
assert.deepEqual(updated.dependencies, snapshot.dependencies)
assert.deepEqual([1,2,3,4,5].map(Model.retryDelay), [1000,2000,5000,15000,15000])

const rows = []
let inserts = 0, writes = 0
const list = {
  get count() { return rows.length },
  get: i => rows[i],
  insert: (i, row) => { inserts++; rows.splice(i, 0, row) },
  remove: (i, n) => rows.splice(i, n),
  move: (from, to) => rows.splice(to, 0, rows.splice(from, 1)[0]),
  setProperty: (i, key, value) => { writes++; rows[i][key] = value }
}
Model.syncMetricModel(list, snapshot.metrics)
Model.syncMetricModel(list, JSON.parse(JSON.stringify(snapshot.metrics)))
assert.equal(inserts, snapshot.metrics.length)
assert.equal(writes, 0)
Model.syncMetricModel(list, updated.metrics)
assert.equal(inserts, snapshot.metrics.length)
assert.equal(writes, 2)

// A missing reading stays unavailable without a new row on every sample.
assert.equal(Model.mergeSnapshot(updated, delta), updated)
assert.equal(updated.metrics[1], snapshot.metrics[1])
assert.equal(snapshot.metrics[0].value, '8%')
const detailOnly = { ...delta, metrics: [{ ...delta.metrics[0], detail: 'new detail' }] }
const detailChanged = Model.mergeSnapshot(updated, detailOnly)
assert.notEqual(detailChanged, updated)
assert.equal(detailChanged.metrics[0].detail, 'new detail')
assert.equal(updated.metrics[0].detail, 'current')
const extra = { ...delta, metrics: [{ id: 'memory.ram', kind: 'system', label: 'RAM',
  shortLabel: 'RAM', value: '38%', detail: 'RAM in use' }], sampled: ['memory.ram'] }
const extended = Model.mergeSnapshot(updated, extra)
assert.equal(extended.metrics.length, updated.metrics.length + 1)
assert.equal(Model.mergeSnapshot(extended, extra), extended)
const languageChanged = Model.mergeSnapshot(updated, { ...delta, language: 'en' })
assert.equal(languageChanged.language, 'en')
assert.equal(languageChanged.metrics, updated.metrics)
assert.deepEqual(Model.mergeSnapshot(updated, { ...delta, dependencies: [] }).dependencies, [])
assert.equal(Model.mergeSnapshot(extended, snapshot), snapshot)
console.log('Model tests passed')

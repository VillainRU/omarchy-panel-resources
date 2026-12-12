// Optional Linux benchmark: scheduler CPU time, excluding startup, UI and child processes.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const { spawn } = require('node:child_process')
const { createInterface } = require('node:readline')
const Model = require('../Model.js')

async function benchmark() {
  const proc = spawn('bin/panel-resources-collect', ['--watch', '--control'], {
    stdio: ['pipe', 'pipe', 'inherit']
  })
  const lines = createInterface({ input: proc.stdout })[Symbol.asyncIterator]()
  const next = async () => JSON.parse((await lines.next()).value)
  const cpu = () => Number(fs.readFileSync(`/proc/${proc.pid}/schedstat`, 'utf8').split(' ')[0])
  const timeout = setTimeout(() => proc.kill(), 60000)
  const modes = [
    ['default', Model.enabledMetricCsv({}), 0],
    ['with RAM', Model.enabledMetricCsv({ 'cpu.temp': false, 'memory.ram': true }), 0],
    ['System tab', Model.enabledMetricCsv({}), 1]
  ]
  try {
    assert.equal((await next()).complete, true)
    for (const [label, metrics, open] of modes) {
      proc.stdin.write(`CONFIG 2000 ${metrics} ${open}\n`)
      await next() // Exclude the configuration change from the measurement.
      const start = cpu()
      let count
      for (let i = 0; i < 6; i++) count = (await next()).metrics.length
      const ms = (cpu() - start) / 6e6
      console.log(`${label}: ${count} readings, ${ms.toFixed(3)} ms CPU/sample (6 × 2 s)`)
    }
  } finally {
    clearTimeout(timeout)
    proc.stdin.end()
  }
}
benchmark().catch(error => { console.error(error); process.exitCode = 1 })

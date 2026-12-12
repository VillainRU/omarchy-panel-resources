#!/usr/bin/env bash
# Use the collector functions without starting hardware discovery or the watch loop.
set -euo pipefail
source <(sed '/^previous_cpu_total=""; previous_cpu_idle=""/,$d' bin/panel-resources-collect)

sanitize_text_into result '  46°C  ' 16
[[ $result == '46°C' ]]
sanitize_text_into result $'a<b>\r&c\t\x7f' 16
[[ $result == 'abc' ]]
sanitize_text_into result '123456789' 4
[[ $result == '1234' ]]

# Details must be escaped both on first use and after the cache changes.
for reading in '1.0 GiB' '1.0 GiB' '2.0 GiB' '"3"\4'; do
  metrics=(); metric_ids=()
  add_metric memory.ram system Memory RAM '42%' "<$reading>&"
  jq -e --arg expected "$reading" '.detail == $expected' <<< "${metrics[0]}" >/dev/null
  emit_complete=false
done
reset_detection
[[ ${#detail_json[@]} == 0 && ${#detail_source[@]} == 0 ]]
printf 'Collector text and detail cache tests passed\n'

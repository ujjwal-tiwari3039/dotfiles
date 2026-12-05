#!/usr/bin/env bash
# Waybar custom/gpu: " // GPU 38% 47°C" for the NVIDIA dGPU (nvidia-smi).
# class: warning / critical from the higher of usage and temp, same colors as CPU.
IFS=', ' read -r util temp vused vtotal power pstate < <(
    nvidia-smi --query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total,power.draw,pstate \
               --format=csv,noheader,nounits 2>/dev/null)
if [[ -z $util ]]; then
    echo '{"text": " // GPU --", "class": "off", "tooltip": "nvidia-smi unavailable"}'
    exit 0
fi
temp=${temp%.*}; power=${power%.*}
cls=""
(( util >= 70 || temp >= 75 )) && cls="warning"
(( util >= 90 || temp >= 87 )) && cls="critical"
printf '{"text": " // GPU %2d%% %d°C", "class": "%s", "tooltip": "RTX 4050 // %s\\nVRAM %d / %d MiB\\nPower %d W"}\n' \
    "$util" "$temp" "$cls" "$pstate" "$vused" "$vtotal" "$power"

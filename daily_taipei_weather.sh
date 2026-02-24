#!/usr/bin/env bash
# 每日台北天氣摘要（早上 / 中午 / 晚上 + 高低溫）+ WhatsApp 推送

set -euo pipefail

LOCATION="Taipei"

# 從 wttr.in 抓 JSON
curl -s "https://wttr.in/${LOCATION}?format=j1" > /tmp/taipei_weather.json

# 用內嵌 Python 解析 JSON，比較好處理
text=$(python3 - << 'PY'
import json

with open('/tmp/taipei_weather.json', 'r', encoding='utf-8') as f:
    data = json.load(f)

# 今天的資料在 weather[0]
today = data["weather"][0]
hourly = today["hourly"]

# 取 3 個代表時段：早上(9點附近, index 3), 中午(12點, index 4), 晚上(18點, index 6)

def pick(idx):
    h = hourly[idx]
    temp = h["tempC"]
    chance = h.get("chanceofrain", "0")
    weather_desc = h["weatherDesc"][0]["value"]
    return temp, chance, weather_desc

morning = pick(3)
noon = pick(4)
evening = pick(6)

# 今日高低溫
max_temp = today["maxtempC"]
min_temp = today["mintempC"]


def line(label, data):
    temp, chance_rain, desc = data
    # 根據描述簡單選個 emoji
    w = desc
    if "雨" in w:
        icon = "🌧"
    elif "雷" in w:
        icon = "⛈"
    elif "雪" in w:
        icon = "🌨"
    elif "雲" in w or "阴" in w or "陰" in w:
        icon = "⛅"
    else:
        icon = "☀️"
    return f"{label}：{icon} {desc}，約 {temp}°C，降雨機率 {chance_rain}%"

lines = []
lines.append("【今天台北天氣】")
lines.append("")
lines.append(line("早上", morning))
lines.append(line("中午", noon))
lines.append(line("晚上", evening))
lines.append("")
lines.append(f"今日溫度範圍：最低 {min_temp}°C / 最高 {max_temp}°C")
lines.append("資料來源：wttr.in")

print("\n".join(lines))
PY
)

# 印到 stdout（方便在終端機 / log 看）
echo "$text"

# 傳到你的 WhatsApp
openclaw message send \
  --channel whatsapp \
  --target "+13016615335" \
  --message "$text"

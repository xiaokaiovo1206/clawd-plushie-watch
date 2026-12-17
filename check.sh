#!/usr/bin/env bash
# 查 claude.dev 的 Clawd 玩偶补货有没有开（单次请求防误报版）
# 输出: OPEN <formUrl> | CLOSED <formUrl> | ERROR <原因>
set -uo pipefail

UA="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/120 Safari/537.36"

page=$(curl -sS -L --max-time 25 -A "$UA" https://claude.dev/terminal/ 2>/dev/null)
if [ -z "$page" ]; then
  echo "ERROR 拉不到 claude.dev/terminal/"
  exit 2
fi

form=$(printf '%s' "$page" \
  | grep -oE 'id\\":\\"plushie\\".{0,200}' \
  | grep -oE 'https://[^\\"]+' | head -1)
if [ -z "$form" ]; then
  echo "ERROR 页面里没找到 plushie 的 formUrl（活动可能改版了）"
  exit 2
fi

resp=$(curl -sS --max-time 25 --retry 2 -A "$UA" -o /dev/null \
       -w '%{http_code}|%{redirect_url}' "$form" 2>/dev/null)
code="${resp%%|*}"
loc="${resp#*|}"

case "$code" in
  200)
    echo "OPEN $form"
    ;;
  301|302|303|307|308)
    case "$loc" in
      */sorry*)
        echo "CLOSED $form"
        ;;
      "")
        echo "ERROR $code 但没给跳转地址"
        ;;
      *)
        echo "OPEN $loc"
        ;;
    esac
    ;;
  *)
    echo "ERROR 状态码 ${code:-空}"
    ;;
esac

#!/usr/bin/env bash
#
# imgdrop 每日流量報告
#
# 由 imgdrop-report.timer 每天呼叫一次：
#   1. 產生流量與異常偵測報告
#   2. 存到 /var/log/imgdrop-reports/YYYY-MM-DD.txt
#   3. 把關鍵數字寫進 journal（journalctl -u imgdrop-report 就看得到）
#   4. 刪掉超過 KEEP_DAYS 天的舊報告
#
# 也可以手動執行：sudo bash /opt/imgdrop/deploy/daily-report.sh

set -uo pipefail

REPORT_DIR="${IMG_DROP_REPORT_DIR:-/var/log/imgdrop-reports}"
KEEP_DAYS="${IMG_DROP_REPORT_KEEP_DAYS:-30}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%F)"
OUT="$REPORT_DIR/$STAMP.txt"

mkdir -p "$REPORT_DIR" 2>/dev/null || {
  echo "[imgdrop] 無法建立 $REPORT_DIR" >&2
  exit 1
}

bash "$SCRIPT_DIR/traffic-report.sh" > "$OUT" 2>&1
STATUS=$?

echo "imgdrop 每日流量報告：$OUT"
echo "--- 關鍵數字 ---"
grep -E '總封鎖次數|偵測到 .* 筆典型漏洞掃描|沒有發現典型掃描|上傳總數|刪除總數|被清理的過期圖片|圖片數|佔用' "$OUT" 2>/dev/null \
  | sed 's/^[[:space:]]*//' | head -10

# 清掉舊報告
if [ -d "$REPORT_DIR" ]; then
  find "$REPORT_DIR" -maxdepth 1 -name '*.txt' -mtime "+$KEEP_DAYS" -delete 2>/dev/null || true
fi

exit "$STATUS"

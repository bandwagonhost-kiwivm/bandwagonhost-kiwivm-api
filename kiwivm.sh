#!/usr/bin/env bash
# KiwiVM API 只读示例：一条命令查搬瓦工 VPS 的状态、流量、近 24 小时用量、可重装的系统、可迁移的机房、快照和 API 额度。
# 只调用只读接口，不会开关机、重装或迁移。输出里不显示 IP、主机名和邮箱，截图发给别人也不会泄露。
#
# 用法：
#   export KIWIVM_VEID=你的VEID
#   export KIWIVM_API_KEY=你的API_KEY
#   bash kiwivm.sh info        状态、套餐、系统、机房、本月流量
#   bash kiwivm.sh usage       近 24 小时的 CPU、网络、硬盘读写
#   bash kiwivm.sh os          现在的系统和可以重装的系统
#   bash kiwivm.sh dc          现在的机房和可以迁移去的机房
#   bash kiwivm.sh snapshots   快照列表
#   bash kiwivm.sh limit       API 剩余调用额度
#   bash kiwivm.sh all         以上全部
#
# VEID 和 API Key 在 KiwiVM 左侧 API 页面。API Key 能完全控制这台 VPS，不要发给别人，也不要提交到任何仓库。
# 需要 bash、curl、python3（Linux、macOS 自带；Windows 用 WSL）。

set -euo pipefail
API="https://api.64clouds.com/v1"
: "${KIWIVM_VEID:?先执行 export KIWIVM_VEID=你的VEID}"
: "${KIWIVM_API_KEY:?先执行 export KIWIVM_API_KEY=你的API_KEY}"

call() {   # 用 POST 发送，密钥不会出现在网址里
  curl -s -m 30 -X POST "$API/$1" --data-urlencode "veid=$KIWIVM_VEID" --data-urlencode "api_key=$KIWIVM_API_KEY"
}

# 整理输出的 Python 代码（接口返回的 JSON 从标准输入读，第一个参数是显示哪一部分）
FMT=$(cat <<'PY'
import json, sys, datetime
mode = sys.argv[1]
d = json.load(sys.stdin)
if d.get("error"):
    sys.exit("出错：%s（%s）" % (d.get("message", "接口返回错误"), d.get("error")))
GB = 2 ** 30
def row(k, v): print("%s：%s" % (k, v))
if mode == "info":
    status = d.get("ve_status", "?")
    row("运行状态", "%s（%s）" % (status, {"running": "开机", "stopped": "关机"}.get(status.lower(), "看面板")))
    row("套餐", "%s，内存 %.0f GB，硬盘 %.0f GB（已用 %.1f GB）" % (d["plan"], d["plan_ram"] / GB, d["plan_disk"] / GB, d.get("ve_used_disk_space_b", 0) / GB))
    row("系统", d["os"])
    row("机房", "%s · %s" % (d["node_location_id"], d["node_datacenter"]))
    reset = datetime.datetime.fromtimestamp(d["data_next_reset"]).strftime("%Y-%m-%d")
    row("本月流量", "已用 %.2f GB / 共 %.0f GB（下次重置 %s）" % (d["data_counter"] / GB, d["plan_monthly_data"] / GB, reset))
    row("负载", " ".join(d.get("load_average", "").split()[:3]))
    row("可用内存", "%.0f MB" % (d.get("mem_available_kb", 0) / 1024))
    ips = d.get("ip_addresses", [])
    row("IP 数量", "IPv4 %d 个，IPv6 %d 个（地址不显示）" % (sum(":" not in i for i in ips), sum(":" in i for i in ips)))
    row("暂停/违规", "%s / %s" % ("是" if d.get("suspended") else "否", "是" if d.get("policy_violation") else "否"))
elif mode == "usage":
    pts = d.get("data", [])
    end = max(p["timestamp"] for p in pts); day = [p for p in pts if p["timestamp"] > end - 86400]
    s = lambda k: sum(p[k] for p in day)
    row("统计范围", "最近 24 小时，%d 个点（每 5 分钟一个）" % len(day))
    row("CPU", "平均 %.1f%%，最高 %d%%" % (s("cpu_usage") / len(day), max(p["cpu_usage"] for p in day)))
    row("网络", "进 %.1f MB，出 %.1f MB" % (s("network_in_bytes") / 2 ** 20, s("network_out_bytes") / 2 ** 20))
    row("硬盘", "读 %.1f MB，写 %.1f MB" % (s("disk_read_bytes") / 2 ** 20, s("disk_write_bytes") / 2 ** 20))
elif mode == "os":
    row("现在的系统", d["installed"])
    row("可以重装", "%d 个：" % len(d["templates"]))
    for t in d["templates"]:
        print("    " + t)
elif mode == "dc":
    cur = d["currentLocation"]
    row("现在的机房", "%s · %s" % (cur, d["descriptions"].get(cur, "")))
    row("可以迁移去", "%d 个（迁移后 IPv4 会变，迁移计入当月流量）：" % (len(d["locations"]) - 1))
    for loc in d["locations"]:
        if loc != cur:
            print("    %-9s %s（流量倍数 %s）" % (loc, d["descriptions"].get(loc, ""), d["dataTransferMultipliers"].get(loc, "?")))
elif mode == "snapshots":
    snaps = d.get("snapshots", [])
    if not snaps:
        print("没有快照。大改之前在 KiwiVM 左侧 Snapshots 里点 Create new snapshot 拍一个（会重启 VPS）。")
    for s in snaps:
        print("%s  %.2f GB  %s" % (s.get("description") or "（无备注）", int(s.get("size", 0)) / GB, "永久保留" if s.get("sticky") else "%s 天后自动删除" % s.get("purgesIn", "?")))
elif mode == "limit":
    row("15 分钟内", "还能调用 %s 次" % d["remaining_points_15min"])
    row("24 小时内", "还能调用 %s 次" % d["remaining_points_24h"])
PY
)
show() { python3 -c "$FMT" "$1"; }

cmd="${1:-info}"
case "$cmd" in
  info)      call getLiveServiceInfo | show info ;;
  usage)     call getRawUsageStats | show usage ;;
  os)        call getAvailableOS | show os ;;
  dc)        call migrate/getLocations | show dc ;;
  snapshots) call snapshot/list | show snapshots ;;
  limit)     call getRateLimitStatus | show limit ;;
  all)       for c in info usage os dc snapshots limit; do echo "== $c"; bash "$0" "$c"; echo; done ;;
  *)         sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac

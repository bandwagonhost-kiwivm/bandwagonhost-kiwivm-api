# KiwiVM API 示例：一条命令查搬瓦工 VPS 的状态、流量和可迁移机房

**不用登录 KiwiVM 面板，一条命令就能查搬瓦工（BandwagonHost）VPS 的运行状态、本月流量、能重装的系统和能迁移去的机房。** 脚本只调用只读接口，不会开关机、重装或迁移；输出里不显示 IP、主机名和邮箱。还没买的，[40G CN2 GIA-E](https://www.bwg-cn88.com/9.html?f=gh-kiwivm-api)（$89.99/季）买完就带 KiwiVM 和 API。

- 只用 bash、curl、python3，不装任何东西；Linux、macOS 直接跑，Windows 用 WSL
- 密钥用 POST 传，不写进网址
- 下面的输出都是在一台 20G KVM 测试机上实际运行的结果

## 怎么用

**先在 KiwiVM 左侧 API 页面拿到 VEID 和 API Key（点 Show API Key 显示），再放进环境变量运行。**

```bash
git clone https://github.com/bandwagonhost-kiwivm/bandwagonhost-kiwivm-api.git
cd bandwagonhost-kiwivm-api
export KIWIVM_VEID=你的VEID
export KIWIVM_API_KEY=你的API_KEY
bash kiwivm.sh info     # 状态、套餐、系统、机房、本月流量
bash kiwivm.sh all      # 下面六项全部
```

下载不了时：在仓库页面点 Code → Download ZIP，解压后进目录运行同样的命令。

<table>
<thead>
<tr><th width="100" align="left">命令</th><th width="400" align="left">查什么</th><th width="214" align="left">调用的接口</th><th width="141" align="left">真实输出</th></tr>
</thead>
<tbody>
<tr><td align="left"><code>info</code></td><td align="left">状态、套餐、系统、机房、本月流量</td><td align="left">getLiveServiceInfo</td><td align="left"><a href="examples/info.txt">info.txt</a></td></tr>
<tr><td align="left"><code>usage</code></td><td align="left">近 24 小时的 CPU、网络、硬盘读写</td><td align="left">getRawUsageStats</td><td align="left"><a href="examples/usage.txt">usage.txt</a></td></tr>
<tr><td align="left"><code>os</code></td><td align="left">现在的系统和能重装的系统</td><td align="left">getAvailableOS</td><td align="left"><a href="examples/os.txt">os.txt</a></td></tr>
<tr><td align="left"><code>dc</code></td><td align="left">现在的机房和能迁移去的机房</td><td align="left">migrate/getLocations</td><td align="left"><a href="examples/dc.txt">dc.txt</a></td></tr>
<tr><td align="left"><code>snapshots</code></td><td align="left">快照列表</td><td align="left">snapshot/list</td><td align="left"><a href="examples/snapshots.txt">snapshots.txt</a></td></tr>
<tr><td align="left"><code>limit</code></td><td align="left">API 剩余调用额度</td><td align="left">getRateLimitStatus</td><td align="left"><a href="examples/limit.txt">limit.txt</a></td></tr>
</tbody>
</table>

## 真实输出

**测试机是一台 20G KVM，在洛杉矶 DC2，系统 AlmaLinux 9；流量重置日已隐去，别的都是原样。**

`bash kiwivm.sh info`：

```text
运行状态：running（开机）
套餐：kvmv2-20g，内存 1 GB，硬盘 20 GB（已用 1.7 GB）
系统：almalinux-9-x86_64
机房：USCA_2 · US: Los Angeles, California (DC2 AO)
本月流量：已用 1.45 GB / 共 1000 GB（下次重置 XXXX-XX-XX，示例里隐去）
负载：0.00 0.00 0.00
可用内存：898 MB
IP 数量：IPv4 1 个，IPv6 1 个（地址不显示）
暂停/违规：否 / 否
```

`bash kiwivm.sh usage`：

```text
统计范围：最近 24 小时，288 个点（每 5 分钟一个）
CPU：平均 0.8%，最高 10%
网络：进 27.4 MB，出 6.4 MB
硬盘：读 255.1 MB，写 161.4 MB
```

<details>
<summary><code>os</code>、<code>snapshots</code>、<code>limit</code> 的输出（点开看）</summary>

```text
现在的系统：almalinux-9-x86_64
可以重装：16 个：
    almalinux-10-x86_64
    almalinux-8-x86_64
    almalinux-9-x86_64
    centos-7-x86_64
    centos-7-x86_64-bbr
    debian-11-x86_64
    debian-12-x86_64
    debian-13-x86_64
    rocky-8-x86_64
    rocky-9-x86_64
    ubuntu-16.04-x86_64
    ubuntu-18.04-x86_64
    ubuntu-20.04-x86_64
    ubuntu-22.04-x86_64
    ubuntu-24.04-x86_64
    ubuntu-26.04-x86_64
```

```text
没有快照。大改之前在 KiwiVM 左侧 Snapshots 里点 Create new snapshot 拍一个（会重启 VPS）。
```

```text
15 分钟内：还能调用 965 次
24 小时内：还能调用 19953 次
```

</details>

## 出错了怎么看

**调用成功时接口返回的 error 是 0；不是 0，脚本会把原因打出来。** VEID 或 API Key 填错时是这样（用错误的密钥实测）：

```text
出错：Authentication failure（700005）
```

回 KiwiVM 的 API 页核对；点过 Reset API Key 的，换成新密钥。

## 保管好 API Key

**API Key 能关机、重装这台 VPS，和 root 密码一样重要。**

- 不要把密钥写进脚本再上传到 GitHub、网盘，也不要截图发到群里；这个仓库的 `.gitignore` 已经忽略 `.env` 文件。
- 给别人看过，就在 KiwiVM 的 API 页面点 Reset API Key 换一个。
- 开机、重启、重装、做快照这类会改动服务器的接口，这个脚本故意没有放；要用的话先拍快照，接口名和参数以 KiwiVM 的 API 页面为准。

## 在售套餐

> [!TIP]
> **拿不准就选线路优先的 40G CN2 GIA-E：CN2 GIA 线路，晚高峰也稳，多个机房能免费换。** 价格优先选 40G KVM PROMO（年付 $99.99）；配置优先选 80G KVM PROMO（4 GB 内存，月付 $19.99）。

<!-- 推荐套餐三张卡：由 businesses/bwg/github/cards.py 生成，改内容改 cards.json -->
<table>
<thead>
<tr><th width="400" align="center">价格优先</th><th width="400" align="center">⭐ 线路优先 · 推荐</th><th width="400" align="center">配置优先</th></tr>
</thead>
<tbody>
<tr><td align="center">40G KVM PROMO</td><td align="center"><b>40G CN2 GIA-E</b></td><td align="center">80G KVM PROMO</td></tr>
<tr><td align="center">$52.99&nbsp;/&nbsp;半年</td><td align="center"><b>$89.99&nbsp;/&nbsp;季</b></td><td align="center">$19.99&nbsp;/&nbsp;月</td></tr>
<tr><td align="center">2 GB 内存 · 40 GB 硬盘</td><td align="center"><b>2 GB 内存 · 40 GB 硬盘</b></td><td align="center">4 GB 内存 · 80 GB 硬盘</td></tr>
<tr><td align="center">普通线路 · 2 TB/月</td><td align="center"><b>CN2 GIA 线路 · 2000 GB/月</b></td><td align="center">普通线路 · 3 TB/月</td></tr>
<tr><td align="center">年付 $99.99，月均 8.3 美元</td><td align="center"><b>晚高峰也稳，可免费换机房</b></td><td align="center">月付 $19.99，不续即停</td></tr>
<tr><td align="center"><a href="https://www.bwg-cn88.com/24.html?f=gh-kiwivm-api">查看购买页</a></td><td align="center"><b><a href="https://www.bwg-cn88.com/9.html?f=gh-kiwivm-api">👉 查看购买页</a></b></td><td align="center"><a href="https://www.bwg-cn88.com/25.html?f=gh-kiwivm-api">查看购买页</a></td></tr>
</tbody>
</table>

价格和库存以购买页为准。要更大的配置，看[全部在售方案](https://www.bwg-cn88.com/all.html?f=gh-kiwivm-api)。

## 许可

脚本按 [MIT](LICENSE) 许可发布，可以自由使用和修改。

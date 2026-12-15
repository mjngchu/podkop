# Podkop

面向 OpenWrt 的流量路由工具。

将需要代理的资源导入隧道，其余流量直接连接。Podkop 是基于 [sing-box](https://github.com/SagerNet/sing-box) 的开源软件。

> [!WARNING]
> 本项目目前处于 Beta 测试阶段，可能存在错误、运行不稳定或功能发生重大变化的情况。

# 安装前须知

### 更新与配置
- 更新后**务必**[清理 LuCI 浏览器缓存](https://podkop.net/docs/clear-browser-cache/)。
- 更新后请检查配置，因为不同版本之间的配置可能发生变化。
- Podkop 启动时会修改 Dnsmasq 配置。
- Podkop 会修改 sing-box 配置。如果你使用自定义配置，请提前备份。

### 系统要求
- 需要 OpenWrt 24.10 或更高版本。
- 设备至少需要 25 MB 可用存储空间。不支持闪存容量为 16 MB 的设备。

### 重要限制与特性
- 如果已安装 Getdomains，**必须先将其卸载**。请参阅[卸载脚本说明](https://github.com/itdoginfo/domain-routing-openwrt?tab=readme-ov-file#скрипт-для-удаления)。
- Dashboard（仪表盘）仅支持通过 HTTP 连接访问（这是 Clash API 的特性限制）。使用 HTTPS 或域名访问时，仪表盘可能无法正常工作。

### 支持与故障诊断
- [故障诊断指南](https://podkop.net/docs/diagnostics/)
- 最新动态会发布在 [Telegram 聊天群](https://t.me/itdogchat/81758/420321)中，请先阅读置顶消息。
- 遇到问题时，请在 GitHub Issues 或 Telegram 群中提交清晰、包含技术细节的反馈。

# 文档

https://podkop.net/

# 安装 Podkop

完整安装指南请参阅[项目文档](https://podkop.net/docs/install/)。

安装或更新只需执行以下脚本：

```sh
sh <(wget -O - https://raw.githubusercontent.com/itdoginfo/podkop/refs/heads/main/install.sh)
```

Podkop 的部分功能（例如使用 xhttp 传输方式的节点链接，以及 URLTest 中的备用链接）仅支持替代版 sing-box 构建版本 [podkop-engine](https://github.com/FiyeroT/podkop-engine) r11 或更高版本。使用标准 sing-box 时，这些功能不可用，其他功能不受影响。

可以从 [podkop-engine 发布页面](https://github.com/FiyeroT/podkop-engine/releases)安装 podkop-engine；也可以使用下面的替代脚本，一次性安装最新版 Podkop 和 podkop-engine：

```sh
wget -O - https://mirror.podkop.net/urjw/scripts/bootstrap.sh | sh
```

请注意：替代安装脚本会向服务器发送遥测信息，包括路由器型号、已安装软件包列表、闪存分区信息、内存容量以及各安装步骤的状态。这些数据用于改进脚本并排查安装问题。

## 项目后续计划

目前，项目尚未以公开路线图（roadmap）的形式发布未来开发计划。项目作者和贡献者会共同讨论开发方向与任务。

> [!IMPORTANT]
> 提交 Pull Request（PR）前，必须先在 Telegram 群中与项目作者沟通并获得同意。未经事先讨论的 PR 暂不受理。

> [!WARNING]
> 本软件按“现状”提供，不附带任何明示或默示保证，包括但不限于适销性保证或特定用途适用性保证。
>
> 对于因使用本软件而产生的任何直接、间接、附带、特殊或其他损失（包括数据丢失、利润损失或业务中断），即使权利人或项目参与者已被告知可能发生此类损失，也不承担责任。

[![Ask DeepWiki](https://deepwiki.com/badge.svg)](https://deepwiki.com/itdoginfo/podkop)

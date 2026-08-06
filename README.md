# 3x-ui 节点订阅系统一键部署

本项目将定制版 3x-ui 节点订阅系统封装为 AI 可以直接读取和执行的 Codex Skill，可在新的 Linux 服务器上完成全自动部署。订阅中心、转换链接和后台入口均来自本仓库源码内置功能，部署脚本只负责启用、初始化和连通它们，不会另行搭建一套替代系统。

本仓库已完整纳入官方 3x-ui `v3.6.0` 源码快照，并固定在上游提交 `c377dca27c23549cdf84e0ffd2d287a16bee577c`。部署过程不会再读取官方 `master` 最新代码，因此官方后续更新不会自动改变本项目的安装结果。

## 主要功能

- 自动安装并配置 3x-ui 面板
- 启用并初始化源码内置的 VLESS Reality 节点功能
- 启用并初始化源码内置的 Shadowsocks 通用节点功能
- 启用源码内置的订阅中心，并部署其所需的 Subconverter 转换服务
- 支持 Stash、Clash、Quantumult X 和 Shadowrocket
- 提供一键导入及复制订阅链接
- 启用 3x-ui 源码内置的“订阅中心”入口并完成菜单注入
- 支持暂停新增订阅、密码解锁及修改管理密码
- 支持所有订阅用户的每月总流量统计
- 自动生成 UUID、Reality 密钥、订阅 ID、访问路径和登录密码
- 部署完成后自动检查服务、端口和订阅接口
- 固定使用仓库内的 3x-ui v3.6.0 源码，不跟随官方版本自动变化
- 固定 Subconverter Docker 镜像摘要，不使用会变化的 `latest` 标签

## AI Skill

Skill 文件位于：

```text
skills/3xui-oneclick-deployer/SKILL.md
```

将仓库交给支持 Skill 的 AI 后，可直接要求：

```text
使用 3xui-oneclick-deployer 在这台服务器上部署完整的 3x-ui 节点订阅系统。
```

## 手动执行

在服务器上以 root 权限运行：

```bash
sudo bash skills/3xui-oneclick-deployer/scripts/deploy.sh
```

部署完成后，面板地址、订阅中心地址、登录账号、节点信息及密码会保存到：

```text
/root/3xui-deployment.txt
```

每次全新安装都会生成独立的节点凭据和密钥。本仓库不包含任何线上服务器的真实密码、UUID 或 Reality 私钥。

## 固定源码信息

- 基础项目：[MHSanaei/3x-ui](https://github.com/MHSanaei/3x-ui)
- 固定版本：`v3.6.0`
- 固定提交：`c377dca27c23549cdf84e0ffd2d287a16bee577c`
- 源码目录：`upstream/3x-ui-v3.6.0`

以后只有主动修改本仓库、完成测试并发布新版本时，系统代码才会发生变化。

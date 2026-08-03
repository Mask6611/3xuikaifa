# 3x-ui 节点订阅系统一键部署

本项目将定制版 3x-ui 节点订阅系统封装为 AI 可以直接读取和执行的 Codex Skill，可在新的 Linux 服务器上完成全自动部署，无需进入后台手动创建节点或配置订阅。

## 主要功能

- 自动安装并配置 3x-ui 面板
- 自动创建 VLESS Reality 节点
- 自动创建 Shadowsocks 通用节点
- 自动部署 Subconverter 订阅转换服务
- 支持 Stash、Clash、Quantumult X 和 Shadowrocket
- 提供一键导入及复制订阅链接
- 在 3x-ui 左侧菜单增加“订阅中心”入口
- 支持暂停新增订阅、密码解锁及修改管理密码
- 支持所有订阅用户的每月总流量统计
- 自动生成 UUID、Reality 密钥、订阅 ID、访问路径和登录密码
- 部署完成后自动检查服务、端口和订阅接口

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

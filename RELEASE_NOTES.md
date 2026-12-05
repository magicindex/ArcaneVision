# 玄览 0.11.2 发布说明

> 发布：2026-12-05 · 适用于飞牛 fnOS（amd64）· 商店合规 + 端口服务入口

0.11.2 是商店上架版：应用以独立包用户运行，不再使用 root；商店入口改用端口服务，
避免包名中的点号在统一网关 `/app/` 路径下 404。

## 商店版（STORE=1）

- `config/privilege` 改为 `run-as: package`，包用户 `xuanlan` / `com-cyberzero-xuanlan`；
- 不再创建 root systemd 单元，由应用中心托管启停；
- 桌面入口使用端口服务：`type=iframe`、`port=8972`、`url=/`（不再注册 `/app/<包名>` 网关路径）；
- 商店版服务监听 `0.0.0.0:<端口>`，API 仍通过飞牛登录 Cookie 鉴权；
- 启动时通过 `trim.file.getSharedAccessibleFolders` 查询管理员授权目录，只索引授权目录；
- 关闭 raw ext4、fanotify、USB、远程挂载等 root 功能；
- 未授权目录时前端显示提示；
- 网关 socket 保留，并以 `SO_PEERCRED` 只允许 root/www-data 连接。

> 为什么改端口入口：飞牛文档要求统一网关公开路径“避免使用点号”。开发者中心包名为
> `com.cyberzero.xuanlan` 时，`/app/com.cyberzero.xuanlan` 会被网关 404；端口入口不受此限制。

## 授权步骤

安装并启动后，管理员进入「应用中心 → 玄览 → 设置 → 授权目录」，添加要索引的目录，
然后重启玄览。应用以包用户读取授权目录并建立索引；未授权目录不会被读取或展示。

## 安装包

商店版（包名 `com.cyberzero.xuanlan`，端口 8972）：

`com.cyberzero.xuanlan_0.11.2_amd64.fpk`（2,242,550 字节）
SHA-256：`9e7f3047c3094057ba65f074b97d2f795ffdb0b7d5c451c67648f96394815adf`

商店版（包名 `xuanlan`，端口 8971）：

`xuanlan_0.11.2_amd64.fpk`（2,242,486 字节）
SHA-256：`6fe76b992ba7253cafc4b3af90f52697f7c5f623882ef838a92a29978a05f88a`

上传时使用裸包名文件：`com.cyberzero.xuanlan.fpk` / `xuanlan.fpk`（内容与上面一致）。

## 本地 root 版

`STORE=0` 构建仍保留全盘/root 能力与统一网关入口，用于本机与手动分发，不上架应用中心：

```
APPNAME=xuanlan PORT=8971 STORE=0 VERSION=0.11.2 bash scripts/build-fpk.sh
```

## 验证

- 0.11.2 商店包实测：进程用户 `com-cyberzero-xuanlan`，监听 `0.0.0.0:8972`；
- 桌面入口 `port=8972 / url=/`，页面 `http://NAS:8972/` 返回 200（title 玄览），
  `/api/status` 无登录 Cookie 返回 401，带 NAS Cookie 正常；
- `/api/status`：`version 0.11.2`、`authMode:true`、`needAuth:true`、`volumes:[]`；
- 日志确认授权接口调用成功（0 个授权目录），等待管理员授权后重启索引。

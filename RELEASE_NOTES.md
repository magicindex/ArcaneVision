# 玄览 0.11.1 发布说明

> 发布：2026-12-05 · 适用于飞牛 fnOS（amd64）· 商店合规改造 + 修复应用中心 Not Found

0.11.1 是商店上架合规改造版（含 Not Found 修复）：**不再以 root 运行 Web 服务或后台监听进程**，改为独立包用户 + 管理员授权目录。

## 商店版（STORE=1）

- 启动 URL 使用 `/app/<包名>/`（带尾斜杠），修复应用中心打开只显示 Not Found；

- `config/privilege` 改为 `run-as: package`，包用户 `xuanlan` / `com-cyberzero-xuanlan`；
- 不再创建 root 的 systemd 单元，由应用中心托管启停；
- 启动时通过飞牛开放接口 `trim.file.getSharedAccessibleFolders`
  （`config/resource` 声明 `trim.file.sharedAccess`）查询管理员授权目录；
- 只读取、只索引授权目录，索引改为目录遍历；
- 关闭 raw ext4 设备扫描、fanotify 实时增量、USB 外接存储、远程挂载等 root 功能；
- 授权前不索引任何文件，前端显示「尚未授权索引目录」提示；
- 检索结果仍按当前飞牛账号与目录 ACL 过滤；
- 网关 socket 以 `SO_PEERCRED` 只允许 root / `www-data`（nginx worker）连接，其余本地用户拒绝。

## 授权步骤

安装并启动后，管理员进入「应用中心 → 玄览 → 设置 → 授权目录」，添加要索引的目录，
然后重启玄览。应用以包用户读取授权目录并建立索引；未授权目录不会被读取或展示。

## 安装包

商店版（包名 `com.cyberzero.xuanlan`，端口 8972）：

`com.cyberzero.xuanlan_0.11.0_amd64.fpk`（2,242,421 字节）
SHA-256：`b20dbb8755393f060b8c1f7653d93ad289ebf6b3779d4e60262ccadfc1bb9f40`

商店版（包名 `xuanlan`，端口 8971）：

`xuanlan_0.11.1_amd64.fpk`（2,242,472 字节）
SHA-256：`22e8081f2725ca5f0a4d4aee16434cee1b39df7475e45de752e464cf39ac7731`

上传时使用裸包名文件：`com.cyberzero.xuanlan.fpk` / `xuanlan.fpk`（内容与上面一致）。

## 本地 root 版

`STORE=0` 构建仍保留原全盘/root 能力（raw ext4、fanotify、USB、远程挂载），用于本机与手动分发，
不上架应用中心：

```
APPNAME=xuanlan PORT=8971 STORE=0 VERSION=0.11.1 bash scripts/build-fpk.sh
```

## 验证

- 应用中心安装 `com.cyberzero.xuanlan` 0.11.1：进程用户 `com-cyberzero-xuanlan`，无 root systemd 单元；
- 网关接口以 www-data 连接 socket 返回 200，普通本地 uid 连接被重置；
- `/api/status` 返回 `authMode:true`、`needAuth:true`、`volumes:[]`；
- 日志确认 `共享授权目录 0 个`（接口调用成功），等待管理员授权后重启索引；
- 应用启动 URL 使用 `/app/<包名>/`（带尾斜杠），与照片/钢琴等可正常打开的应用一致；
- `tests/ui_behavior_test.py` 通过。

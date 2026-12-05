# 玄览 0.11.23 发布说明（商店版）

> 发布：2026-12-05 · 适用于飞牛 fnOS（amd64）· 原版 + 商店版双包

0.11.7 是商店上架版：应用以独立包用户运行，不再使用 root；商店入口改用端口服务，
避免包名中的点号在统一网关 `/app/` 路径下 404。

## 商店版（STORE=1）

- `config/privilege` 改为 `run-as: package`，包用户 `xuanlan` / `com-cyberzero-xuanlan`；
- 不再创建 root systemd 单元，由应用中心托管启停；
- 桌面入口使用端口服务：`type=iframe`、`port=8972`、`url=/`（不再注册 `/app/<包名>` 网关路径）；
- 商店版服务监听 `0.0.0.0:<端口>`，API 仍通过飞牛登录 Cookie 鉴权；
- 启动时通过 `trim.file.getSharedAccessibleFolders` 查询管理员授权目录，只索引授权目录；
- 关闭 raw ext4、fanotify、USB、远程挂载等 root 功能；
- 商店版增加去点号的统一网关入口（applaunchname 路径），同时保留端口入口作为回退；
- 端口入口登录 Cookie 依次按裸 Host、:5666、:5667 校验；
- 前端在 401 时显示「未登录/认证失败」，不再误显示「就绪 · 0 条」；
- 设置页新增「授权目录」卡片，显示管理员授权的目录与索引条数；
- 网关 socket 保留，并以 `SO_PEERCRED` 只允许 root/www-data 连接。

> 为什么改端口入口：飞牛文档要求统一网关公开路径“避免使用点号”。开发者中心包名为
> `com.cyberzero.xuanlan` 时，`/app/com.cyberzero.xuanlan` 会被网关 404；端口入口不受此限制。

## 授权步骤

安装并启动后，管理员进入「应用中心 → 玄览 → 设置 → 授权目录」，添加要索引的目录，
然后重启玄览。应用以包用户读取授权目录并建立索引；未授权目录不会被读取或展示。

## 安装包

商店版（包名 `com.cyberzero.xuanlan`，端口 8972）：

`com.cyberzero.xuanlan_0.11.23_amd64.fpk`（2,251,687 字节）
SHA-256：`c603094d85d88d8ea7ad15baaff916fab6a8924f5c1c003630aca2e217416323`

商店版（包名 `xuanlan`，端口 8971）：

`xuanlan_0.10.75_amd64.fpk`（2,235,539 字节，原版固定 0.10.75）
SHA-256：`c1d45896d9a05ce7e0ff04d54c5f8af02fc73defe19beeebdfc6be7f12602ae3`

上传时使用裸包名文件：`com.cyberzero.xuanlan.fpk` / `xuanlan.fpk`（内容与上面一致）。

## 本地 root 版

`STORE=0` 构建仍保留全盘/root 能力与统一网关入口，用于本机与手动分发，不上架应用中心：

```
APPNAME=xuanlan PORT=8971 STORE=0 VERSION=0.11.23 bash scripts/build-fpk.sh
```

## 验证

- 0.11.7 商店包实测：进程用户 `com-cyberzero-xuanlan`，监听 `0.0.0.0:8972`；
- 桌面入口 `port=8972 / url=/`，页面 `http://NAS:8972/` 返回 200（title 玄览），
  `/api/status` 无登录 Cookie 返回 401，带 NAS Cookie 正常；
- `/api/status`：`version 0.11.7`、`authMode:true`、`needAuth:false`、16 个授权目录、612,740 条；
- 网关入口无登录态返回 302（登录跳转）；端口入口页面返回 200；
- 端口入口无 Cookie 访问 `/api/status` 返回 401；带 NAS 登录 Cookie 时按裸 Host/:5666/:5667 换取 uid；
- 设置页「授权目录」卡片可查看 16 个目录与条数。
- 置顶“未检测到文档服务/在线预览”是可选系统应用（文档/预览）未安装的提示，不影响自带图片/PDF/视频预览。

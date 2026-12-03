# 玄览 0.10.75 发布说明

> 发布：2026-12-03 · 适用于飞牛 fnOS（amd64）· 正式版（已签名）

0.10.75 把播放器画质按钮从「逐档轮询」改为「点击弹出菜单直接选择」。

安装包（本地调试，包名 `xuanlan`）：`xuanlan_0.10.75_amd64.fpk`（2,235,539 字节）。
SHA-256：`c1d45896d9a05ce7e0ff04d54c5f8af02fc73defe19beeebdfc6be7f12602ae3`。

安装包（应用中心上架，包名 `com.cyberzero.xuanlan`）：`com.cyberzero.xuanlan_0.10.75_amd64.fpk`（2,235,602 字节）。
SHA-256：`28064f368d43f49cbf00fe5e917840ba1fa1c4fad109e3e66e3c44f8a7b35366`。

## 交互

- 点击控制条画质按钮，弹出档位菜单：**自动 / 1080p / 720p / 480p / 360p**；
- 当前档位带勾选；自动档在已解析时显示「自动（当前 1080p）」；
- 菜单锚定在按钮正上方，靠近播放器边缘时自动向内收，不会被裁掉；
- 点击菜单外部或按 Esc 关闭；菜单打开时控制条不会自动收起，触屏也能安心选择；
- 选中后立即从当前播放位置切档，与旧行为一致。

## 签名

- 使用飞牛开发者证书签名（`CN=fnOS Development: dev_61e67b1c42`，由 `fnOS App Center CA` 签发）；
- 包内含 `META-INF/signature.json`、`META-INF/checksums.json`、`META-INF/developer.crt`；
- 可直接在应用中心「上传新版本」提交审核，不再提示「安装文件缺少可信签名信息」。

## 包名与身份

- 开发者中心登记的应用包名是 **`com.cyberzero.xuanlan`**，上传的包必须使用同名 `appname`；
- 商店包网关前缀为 `/app/com.cyberzero.xuanlan`，systemd 单元、数据目录、代理用户都跟随包名；
- 商店包默认端口 **8972**（本机调试版 `xuanlan` 用 8971，两者可并存，互不覆盖）；
- 本机继续用 `xuanlan` 包名开发；商店用户安装的是 `com.cyberzero.xuanlan` 这个身份。

## 兼容

- 手动选择仍保存在浏览器本地，下次播放沿用；
- 「原画直出」时点击按钮仍提示需要转码播放，不会弹出无效菜单；
- 自动卡顿降档逻辑不变，降档后菜单勾选会跟随当前档位。

## 验证

- `tests/ui_behavior_test.py` 通过；
- 浏览器实测：打开 4K 转码视频 → 点击画质按钮菜单弹出 → 选 720p → 标签变为 `720p HLS`、请求 `q=720`；
- 点击菜单外部与 Esc 均可关闭；菜单打开期间控制条保持可见。

## 安装包

本地调试（`xuanlan`）：

`xuanlan_0.10.75_amd64.fpk`（2,235,539 字节）
SHA-256：`c1d45896d9a05ce7e0ff04d54c5f8af02fc73defe19beeebdfc6be7f12602ae3`

应用中心上架（`com.cyberzero.xuanlan`）：

`com.cyberzero.xuanlan_0.10.75_amd64.fpk`（2,235,602 字节）
SHA-256：`28064f368d43f49cbf00fe5e917840ba1fa1c4fad109e3e66e3c44f8a7b35366`

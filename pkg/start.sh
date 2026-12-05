#!/bin/bash
# 玄览服务启动器：systemd 开机自启与应用中心启动共用同一套参数。
#
# 原先 xuanlan.service 的 ExecStart 把 --port 8971 和 --roots /vol1,/vol2,/vol3,/vol4
# 写死，安装向导改了端口、或管理员改了索引卷后，重启仍按旧参数启动。这里统一从
#   ${TRIM_PKGETC}/service_port   端口（单行数字）
#   ${TRIM_PKGETC}/xuanlan.conf   可选，shell 片段，可覆盖 ROOTS
# 读取配置后再 exec 主程序。
# 未配置 ROOTS 时自动探测 /vol1–/vol8 中实际存在的目录（GitHub #2）。
set -u

SELF_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
APP_DIR="${TRIM_APPDEST:-${SELF_DIR}}"
PKG_NAME="$(basename "${APP_DIR}")"
DATA_DIR="${TRIM_PKGVAR:-/vol1/@appdata/${PKG_NAME}}"
ETC_DIR="${TRIM_PKGETC:-/vol1/@appconf/${PKG_NAME}}"

PORT="${TRIM_SERVICE_PORT:-8971}"
if [ -r "${ETC_DIR}/service_port" ]; then
    P="$(head -n 1 "${ETC_DIR}/service_port" | tr -d '[:space:]')"
    case "$P" in
        ''|*[!0-9]*) ;;
        *)
            if [ "$P" -ge 1024 ] 2>/dev/null && [ "$P" -le 65535 ] 2>/dev/null; then
                PORT="$P"
            fi
            ;;
    esac
fi

# 自动探测 /vol1–/vol8，避免只认前四个卷；xuanlan.conf 里的 ROOTS 优先级更高
ROOTS=""
# 启动时卷可能比 local-fs.target 晚挂载；对已存在的卷短暂等待，避免只索引到 /vol1、/vol3。
for i in 1 2 3 4 5 6 7 8; do
    [ -d "/vol${i}" ] || continue
    tries=0
    # 只对传统的 /vol1–/vol4 等待，避免 /vol6、/vol7 这类残留空目录拖慢启动。
    if [ "$i" -le 4 ]; then
        while [ "$tries" -lt 30 ] && ! grep -q " /vol${i} " /proc/self/mounts; do
            sleep 1
            tries=$((tries + 1))
        done
    fi
    if grep -q " /vol${i} " /proc/self/mounts; then
        ROOTS="${ROOTS:+${ROOTS},}/vol${i}"
    fi
done
[ -n "${ROOTS}" ] || ROOTS="/vol1,/vol2,/vol3,/vol4,/vol5,/vol6,/vol7,/vol8"

if [ -r "${ETC_DIR}/xuanlan.conf" ]; then
    # shellcheck disable=SC1090
    . "${ETC_DIR}/xuanlan.conf"
fi

mkdir -p "${DATA_DIR}/idx" "${DATA_DIR}/logs" || true
# 飞牛系统启动时会注入 TRIM_API_TOKEN；持久化后内部重启/CLI 启动也能查询授权目录
if [ -n "${TRIM_API_TOKEN:-}" ]; then
    ( umask 077; printf '%s' "${TRIM_API_TOKEN}" > "${DATA_DIR}/api_token" ) || true
fi
echo "xuanlan: launching port=${PORT} roots=${ROOTS}" >&2

# 统一网关前缀：包名里的点号在 /app/ 路径里会 404，商店版改用去点号的名字
PKG_NAME="$(basename "${APP_DIR}")"
if [ "$(id -u)" = "0" ]; then
    export XL_GW_PREFIX="/app/${PKG_NAME}"
else
    export XL_GW_PREFIX="/app/${PKG_NAME//./-}-main"
fi
BIND="127.0.0.1"
[ "$(id -u)" != "0" ] && BIND="0.0.0.0"
exec "${APP_DIR}/bin/xuanlan" serve \
    --port "${PORT}" --bind "${BIND}" \
    --socket "${APP_DIR}/app.sock" \
    --ui "${APP_DIR}/ui" \
    --index-dir "${DATA_DIR}/idx" \
    --roots "${ROOTS}"

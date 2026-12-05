#!/bin/bash
# 打包 fnOS 应用：dist/<appname>_<version>_amd64.fpk
# 本地调试默认 APPNAME=xuanlan；上架商店用 APPNAME=com.cyberzero.xuanlan（与开发者中心包名一致）。
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${VERSION:-0.11.16}"
PORT="${PORT:-8971}"
APPNAME="${APPNAME:-xuanlan}"
STORE="${STORE:-0}"   # 1=应用中心商店包（包用户 + 授权目录）；0=本地 root 全盘版
# fnOS 包用户：点号换成连字符，避免 useradd 不接受点号
PKG_USER="${PKG_USER:-$(printf '%s' "$APPNAME" | tr '.' '-')}"
STAGE="$ROOT/build/fpk"
PAYLOAD="$STAGE/payload"
FPKROOT="$STAGE/fpkroot"
DIST="$ROOT/dist"

# 应用中心「更新说明」取自 manifest 的 changelog 字段，不是仓库里的 CHANGELOG.md。
# 这里做一道闸：changelog 没写当前版本就拒绝打包，避免商店继续显示旧版本说明。
if ! grep -q "^changelog.*${VERSION}" "$ROOT/pkg/manifest.in"; then
    if [ "${ALLOW_STALE_CHANGELOG:-0}" = "1" ]; then
        echo "警告：pkg/manifest.in 的 changelog 不含 ${VERSION}，商店会显示旧更新说明（已允许）" >&2
    else
        echo "错误：pkg/manifest.in 的 changelog 还没有 ${VERSION} 的更新说明。" >&2
        echo "      应用中心会显示旧版本说明；请先更新 changelog，或 ALLOW_STALE_CHANGELOG=1 跳过。" >&2
        exit 1
    fi
fi

printf '#ifndef XL_APP_VERSION\n#define XL_APP_VERSION "%s"\n#endif\n' "$VERSION" > "$ROOT/src/version.h"
make -C "$ROOT" >/dev/null

rm -rf "$STAGE"
mkdir -p "$PAYLOAD/bin" "$PAYLOAD/ui/images" "$PAYLOAD/ui/vendor" "$PAYLOAD/ui/assets" "$PAYLOAD/config" \
         "$FPKROOT/cmd" "$FPKROOT/config" "$DIST"

render_manifest() {
    local src="$ROOT/pkg/manifest.in"
    [ "$STORE" = "1" ] && src="$ROOT/pkg/manifest.store.in"
    sed -e "s/@VERSION@/$VERSION/g" -e "s/@PORT@/$PORT/g" \
        -e "s/^appname[[:space:]]*=.*/appname                      = ${APPNAME}/" \
        -e "s/^desktop_applaunchname[[:space:]]*=.*/desktop_applaunchname        = ${APPNAME}.main/" \
        "$src"
}

render_privilege() {
    if [ "$STORE" = "1" ]; then
        cat <<EOF
{
    "defaults": {
        "run-as": "package"
    },
    "username": "${PKG_USER}",
    "groupname": "${PKG_USER}",
    "join-groups": ["video", "render"]
}
EOF
    else
        sed -e "s/\"username\": \"xuanlan\"/\"username\": \"${PKG_USER}\"/" \
            -e "s/\"groupname\": \"xuanlan\"/\"groupname\": \"${PKG_USER}\"/" \
            "$ROOT/pkg/config/privilege"
    fi
}

render_resource() {
    if [ "$STORE" = "1" ]; then
        cat <<'EOF'
{
    "api-scope": ["trim.file.sharedAccess"],
    "data-share": { "shares": [] }
}
EOF
    else
        cat "$ROOT/pkg/config/resource"
    fi
}

# ---- payload（解到安装目录） ----
install -m 0755 "$ROOT/bin/xuanlan" "$PAYLOAD/bin/xuanlan"
install -m 0644 "$ROOT/ui/index.html" "$PAYLOAD/ui/index.html"
if [ "$STORE" = "1" ]; then
    sed -i -e 's/<title>玄览 · Arcane Vision/<title>玄览（商店版） · Arcane Vision/' \
           -e 's/class="brandName">玄览</class="brandName">玄览（商店版）</' "$PAYLOAD/ui/index.html" || true
fi
gzip -9 -c "$ROOT/ui/index.html" > "$PAYLOAD/ui/index.html.gz"
chmod 0644 "$PAYLOAD/ui/index.html.gz"
# 桌面入口：商店版用端口服务（包名可能带点号，统一网关 /app/ 路径会 404）；
# 本地 root 版继续用统一网关。
if [ "$STORE" = "1" ]; then
    GWNAME="${APPNAME//./-}-main"
    cat > "$PAYLOAD/ui/config" <<EOF
{
    ".url": {
        "${APPNAME}.main": {
            "title": "玄览（商店版）",
            "icon": "images/icon_{0}.png",
            "type": "iframe",
            "protocol": "",
            "gatewayPrefix": "/app/${GWNAME}",
            "gatewaySocket": "app.sock",
            "url": "/app/${GWNAME}/",
            "allUsers": true
        },
        "${APPNAME}.port": {
            "title": "玄览（端口）",
            "icon": "images/icon_{0}.png",
            "type": "iframe",
            "protocol": "http",
            "port": "${PORT}",
            "url": "/",
            "allUsers": true
        }
    }
}
EOF
else
    sed -e "s/xuanlan\.main/${APPNAME}.main/g" -e "s#/app/xuanlan#/app/${APPNAME}#g" \
        "$ROOT/pkg/ui/config" > "$PAYLOAD/ui/config"
fi
chmod 0644 "$PAYLOAD/ui/config"
install -m 0644 "$ROOT/pkg/ui/images/icon_64.png" "$PAYLOAD/ui/images/icon_64.png"
install -m 0644 "$ROOT/pkg/ui/images/icon_256.png" "$PAYLOAD/ui/images/icon_256.png"
install -m 0644 "$ROOT/ui/vendor/pdf.min.mjs" "$PAYLOAD/ui/vendor/pdf.min.mjs"
install -m 0644 "$ROOT/ui/vendor/pdf.worker.min.mjs" "$PAYLOAD/ui/vendor/pdf.worker.min.mjs"
install -m 0644 "$ROOT/ui/vendor/fflate.min.js" "$PAYLOAD/ui/vendor/fflate.min.js"
install -m 0644 "$ROOT/ui/vendor/hls.min.js" "$PAYLOAD/ui/vendor/hls.min.js"
for f in pdf.min.mjs pdf.worker.min.mjs fflate.min.js hls.min.js; do
    gzip -9 -c "$ROOT/ui/vendor/$f" > "$PAYLOAD/ui/vendor/$f.gz"
    chmod 0644 "$PAYLOAD/ui/vendor/$f.gz"
done
install -m 0644 "$ROOT/ui/vendor/LICENSE.pdfjs" "$PAYLOAD/ui/vendor/LICENSE.pdfjs"
install -m 0644 "$ROOT/ui/vendor/LICENSE.fflate.txt" "$PAYLOAD/ui/vendor/LICENSE.fflate.txt"
install -m 0644 "$ROOT/ui/vendor/LICENSE.hls.js" "$PAYLOAD/ui/vendor/LICENSE.hls.js"
install -m 0644 "$ROOT/ui/vendor/LICENSE.feather-icons.txt" "$PAYLOAD/ui/vendor/LICENSE.feather-icons.txt"
install -m 0644 "$ROOT/ui/assets/donation-wechat.jpg" "$PAYLOAD/ui/assets/donation-wechat.jpg"
install -m 0644 "$ROOT/ui/assets/donation-alipay.jpg" "$PAYLOAD/ui/assets/donation-alipay.jpg"
install -m 0644 "$ROOT/LICENSE" "$PAYLOAD/ui/LICENSE.txt"
install -m 0644 "$ROOT/THIRD_PARTY.md" "$PAYLOAD/ui/THIRD_PARTY.md"
install -m 0644 "$ROOT/NOTICE.md" "$PAYLOAD/ui/NOTICE.md"
render_privilege > "$PAYLOAD/config/privilege"
chmod 0644 "$PAYLOAD/config/privilege"
render_resource > "$PAYLOAD/config/resource"
install -m 0755 "$ROOT/pkg/start.sh" "$PAYLOAD/start.sh"

OUT="$DIST/${APPNAME}_${VERSION}_amd64.fpk"
rm -f "$OUT"

# 优先用飞牛官方 fnpack 打包：只有它能在包内生成 META-INF 签名，
# 应用中心上架要求包带「当前开发者证书」的签名。没有 fnpack 时回退旧的手工 tar。
FNPACK_BIN="$(command -v fnpack || true)"
FNPROJ="$STAGE/fnpack"
if [ -n "$FNPACK_BIN" ]; then
    rm -rf "$FNPROJ"
    mkdir -p "$FNPROJ/app"
    cp -r "$ROOT/pkg/cmd" "$ROOT/pkg/config" "$ROOT/pkg/wizard" "$FNPROJ/"
    render_resource > "$FNPROJ/config/resource"
    if [ "$STORE" = "1" ] && [ -f "$ROOT/pkg/wizard/install.store" ]; then
        cp "$ROOT/pkg/wizard/install.store" "$FNPROJ/wizard/install"
        rm -f "$FNPROJ/wizard/install.store"
    fi
    render_privilege > "$FNPROJ/config/privilege"
    # 安装向导里的默认端口跟随本次打包的 PORT（商店包用 8972，避免和本机调试版 8971 冲突）
    if [ -f "$FNPROJ/wizard/install" ]; then
        sed -i "s/\"initValue\": \"8971\"/\"initValue\": \"${PORT}\"/" "$FNPROJ/wizard/install"
    fi
    install -m 0644 "$ROOT/pkg/ICON.PNG" "$FNPROJ/ICON.PNG"
    install -m 0644 "$ROOT/pkg/ICON_256.PNG" "$FNPROJ/ICON_256.PNG"
    # fnpack 自己计算并写入 checksum，清单里不能带占位符
    render_manifest | sed '/^checksum/d' > "$FNPROJ/manifest"
    cp -a "$PAYLOAD/." "$FNPROJ/app/"
    SIGN_ARGS=()
    SIGNED=0
    if [ -n "${FNPACK_KEY:-}" ] && [ -n "${FNPACK_CERT:-}" ]; then
        SIGN_ARGS=(--key "$FNPACK_KEY" --cert "$FNPACK_CERT")
        SIGNED=1
    elif "$FNPACK_BIN" cert status 2>/dev/null | grep -q 'certificate is ready'; then
        SIGNED=1
    else
        SIGN_ARGS=(--nosign)
        echo "警告：未配置 fnOS 开发者证书，输出未签名包，只能本地安装，不能上传应用中心。" >&2
        echo "      先申请证书并执行：fnpack cert import -key developer.key -crt developer.crt" >&2
    fi
    ( cd "$FNPROJ" && "$FNPACK_BIN" build "${SIGN_ARGS[@]}" >/dev/null )
    FN_OUT="$(ls -t "$FNPROJ"/*.fpk 2>/dev/null | head -n 1 || true)"
    if [ -z "$FN_OUT" ]; then
        echo "fnpack 未生成 fpk" >&2
        exit 1
    fi
    cp "$FN_OUT" "$OUT"
    if [ "$SIGNED" = 1 ]; then
        echo "appname: $APPNAME"
        echo "signed: yes"
    else
        echo "signed: no (local only)"
    fi
else
    tar -czf "$STAGE/app.tgz" -C "$PAYLOAD" bin ui config start.sh
    CHECKSUM="$(md5sum "$STAGE/app.tgz" | cut -d' ' -f1)"
    # ---- 包根（fnpack 不可用时的旧路径） ----
    cp "$STAGE/app.tgz" "$FPKROOT/app.tgz"
    install -m 0644 "$ROOT/pkg/ICON.PNG" "$FPKROOT/ICON.PNG"
    install -m 0644 "$ROOT/pkg/ICON_256.PNG" "$FPKROOT/ICON_256.PNG"
    render_privilege > "$FPKROOT/config/privilege"
    chmod 0644 "$FPKROOT/config/privilege"
    render_resource > "$FPKROOT/config/resource"
    for f in main port_config install_init install_callback upgrade_init upgrade_callback \
             uninstall_init uninstall_callback config_init config_callback; do
        install -m 0755 "$ROOT/pkg/cmd/$f" "$FPKROOT/cmd/$f"
    done
    render_manifest | sed "s/@CHECKSUM@/$CHECKSUM/" > "$FPKROOT/manifest"
    tar -czf "$OUT" -C "$FPKROOT" .
    echo "警告：未找到 fnpack，输出未签名包，不能上传应用中心。" >&2
    echo "appname: $APPNAME"
    echo "signed: no (local only)"
fi

# 应用中心上传用裸包名文件（官方 fnpack 的默认命名）；带版本的副本用于分发/归档
cp "$OUT" "$DIST/${APPNAME}.fpk"
echo "built: $OUT"
echo "upload: $DIST/${APPNAME}.fpk"
tar -tzf "$OUT" | sed 's/^/  /'

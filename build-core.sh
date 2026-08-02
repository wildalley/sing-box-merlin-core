#!/bin/sh
# 用梅林固件所需的参数重新编译 sing-box ARM64 静态核心。
#
# 与官方 Release 的差别只有构建参数:官方通用 ARM64 二进制是动态链接的,
# 依赖 /lib/ld-linux-aarch64.so.1,而梅林固件没有这个解释器,拷上路由器
# 直接 "not found"。这里用 CGO_ENABLED=0 静态构建,并带上 sing-box 在
# 梅林上实际要用到的功能标签。
#
# 源码直接从 Go module proxy 取官方发布的 tag,不做任何代码修改。
set -e

PROJECT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
VERSION=${SBM_CORE_VERSION:-${1:-}}
[ -n "$VERSION" ] || { echo "用法: SBM_CORE_VERSION=1.14.0-beta.4 ./build-core.sh" >&2; exit 1; }
VERSION=${VERSION#v}

TAGS=with_gvisor,with_grpc,with_clash_api,with_quic,with_utls,badlinkname,tfogo_checklinkname0
MOD_CACHE=${SBM_CORE_MOD_CACHE:-/tmp/singbox-core-mod}
BUILD_CACHE=${SBM_CORE_BUILD_CACHE:-/tmp/singbox-core-cache}
SOURCE_DIR="$MOD_CACHE/github.com/sagernet/sing-box@v$VERSION"
OUTPUT="$PROJECT_DIR/dist/sing-box-$VERSION-merlin-arm64/sing-box"

mkdir -p "$MOD_CACHE" "$BUILD_CACHE" "$(dirname "$OUTPUT")"
if [ ! -d "$SOURCE_DIR" ]; then
	(cd "$PROJECT_DIR" && GOMODCACHE="$MOD_CACHE" go mod download "github.com/sagernet/sing-box@v$VERSION")
fi

cd "$SOURCE_DIR"
env GOMODCACHE="$MOD_CACHE" GOCACHE="$BUILD_CACHE" GOOS=linux GOARCH=arm64 CGO_ENABLED=0 \
	go build -buildvcs=false -trimpath \
	-ldflags="-X github.com/sagernet/sing-box/constant.Version=$VERSION -X runtime.godebugDefault=multipathtcp=0,tlssha1=1,tlsunsafeekm=1 -checklinkname=0 -s -w -buildid=" \
	-tags="$TAGS" -o "$OUTPUT" ./cmd/sing-box

echo "静态核心：$OUTPUT"
ls -lh "$OUTPUT"

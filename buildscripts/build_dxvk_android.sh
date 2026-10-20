#!/bin/bash
# DXVK (Direct3D 9 on Vulkan) built as a native Android library for the XRenderD3D9 renderer:
# libdxvk_d3d9.so in <prefix>/lib, its Windows/Direct3D headers left in the source tree
# (<src>/include/native). The Android changes (Vulkan driver from VULKAN_PTR, the surface made from
# the SDL window's ANativeWindow, no versioned soname) are in patches/dxvk_android.patch.
#
# Usage: build_dxvk_android.sh <ndk> <abi> <prefix> <source cache>
set -e

NDK_PATH="$1"
ABI="$2"
PREFIX="$3"
SRC_CACHE="$4"
DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

DXVK_VERSION="v2.7.1"
DXVK_SRC="$SRC_CACHE/dxvk-$DXVK_VERSION"
BUILD_DIR="$(dirname "$PREFIX")/../build-dxvk-$ABI"

case "$ABI" in
    arm64-v8a) TRIPLE="aarch64-linux-android"; CPU_FAMILY="aarch64"; CPU="armv8" ;;
    x86_64)    TRIPLE="x86_64-linux-android";  CPU_FAMILY="x86_64";  CPU="x86_64" ;;
    *) echo "DXVK: unsupported ABI $ABI"; exit 1 ;;
esac
API=26
HOST_TAG="linux-x86_64"
TOOLCHAIN="$NDK_PATH/toolchains/llvm/prebuilt/$HOST_TAG"

if ! command -v meson >/dev/null; then
    echo "DXVK: meson is needed (pip install meson)"; exit 1
fi
if ! command -v glslangValidator >/dev/null && ! command -v glslang >/dev/null; then
    echo "DXVK: glslang is needed (glslangValidator)"; exit 1
fi

if [ ! -d "$DXVK_SRC" ]; then
    git clone --branch "$DXVK_VERSION" --depth 1 --recurse-submodules --shallow-submodules \
        https://github.com/doitsujin/dxvk.git "$DXVK_SRC"
    (cd "$DXVK_SRC" && git apply "$DIR/patches/dxvk_android.patch")
fi

mkdir -p "$BUILD_DIR"
CROSS="$BUILD_DIR/android-cross.txt"
cat > "$CROSS" <<EOF
[binaries]
c = '$TOOLCHAIN/bin/$TRIPLE$API-clang'
cpp = '$TOOLCHAIN/bin/$TRIPLE$API-clang++'
ar = '$TOOLCHAIN/bin/llvm-ar'
strip = '$TOOLCHAIN/bin/llvm-strip'
pkg-config = 'pkg-config'

[properties]
pkg_config_libdir = '$PREFIX/lib/pkgconfig'
needs_exe_wrapper = true

[built-in options]
cpp_link_args = ['-static-libstdc++']

[host_machine]
system = 'android'
cpu_family = '$CPU_FAMILY'
cpu = '$CPU'
endian = 'little'
EOF

if [ ! -f "$BUILD_DIR/build.ninja" ]; then
    meson setup "$BUILD_DIR" "$DXVK_SRC" --cross-file "$CROSS" \
        --buildtype release --prefix "$PREFIX" --libdir lib \
        -Denable_d3d8=false -Denable_d3d10=false -Denable_d3d11=false -Denable_dxgi=false \
        -Dnative_sdl3=enabled -Dnative_sdl2=disabled -Dnative_glfw=disabled
fi
ninja -C "$BUILD_DIR"
mkdir -p "$PREFIX/lib"
cp -f "$BUILD_DIR/src/d3d9/libdxvk_d3d9.so" "$PREFIX/lib/libdxvk_d3d9.so"
echo "DXVK: $PREFIX/lib/libdxvk_d3d9.so, headers in $DXVK_SRC/include/native"

#!/usr/bin/env bash
# 在 archlinux:base-devel 容器内执行：装依赖 → 拉 AUR 最新快照 → makepkg 出包
set -euxo pipefail

# 与 PKGBUILD 的 ": "${var:=default}"" 约定一致，可用环境变量覆盖
CPUSCHED="${CPUSCHED:-bore}"    # bore / cachyos / eevdf / bmq / hardened
LLVM_LTO="${LLVM_LTO:-thin}"    # thin / thin-dist / full / none

# 关键：目标机器不支持 x86-64-v3，必须 GENERIC_V1，否则装上会 illegal instruction
PROCESSOR_OPT="GENERIC_V1"

pacman -Syu --needed --noconfirm \
  base-devel git bc binutils cpio gettext glibc libelf libgcc openssl \
  pahole perl python rust rust-bindgen rust-src tar xxhash xz zlib zstd \
  clang llvm lld

mkdir -p /build/out
useradd -m builder
chown -R builder:builder /build

sudo -u builder bash -c '
  curl -L --retry 3 -fsS \
    https://aur.archlinux.org/cgit/aur.git/snapshot/linux-cachyos.tar.gz -o s.tgz
  tar -xzf s.tgz
'

cd /build/linux-cachyos
# Arch 稳定仓库的 pahole pkgrel 可能滞后于 AUR 约束（如要求 1.32-2 而仓库只有 -1），去掉版本限制
sed -i -E "s/pahole>=1:[0-9.]+-[0-9]+/pahole/g" PKGBUILD
# AUR 快照的 b2sums 按 cachyos 调度器写死, 切 bore 等调度器时 source/b2sums 数量不匹配, 跳过校验
sudo -u builder env \
  MAKEFLAGS="-j$(nproc)" \
  _cpusched="$CPUSCHED" \
  _processor_opt="$PROCESSOR_OPT" \
  _use_llvm_lto="$LLVM_LTO" \
  _build_zfs=no _build_nvidia_open=no _build_nvidia_580xx=no \
  _build_r8125=no _build_debug=no \
  makepkg -f --noconfirm --skipinteg

mv -v ./*.pkg.tar.zst /build/out/

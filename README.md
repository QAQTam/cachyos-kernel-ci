# cachyos-kernel-ci

在 GitHub Actions 上编译 [linux-cachyos](https://github.com/CachyOS/linux-cachyos) 内核（AUR 最新版），
产出可直接 `pacman -U` 安装的 `.pkg.tar.zst`，给 8 GB 内存、CPU 不支持 x86-64-v3 的本地机器免编译使用。

## 固定配置（写死在 build-in-container.sh）

| 变量 | 值 | 原因 |
|---|---|---|
| `_processor_opt` | `GENERIC_V1` | 本机 CPU 无 AVX2，默认 native 会 illegal instruction |
| `_cpusched` | `bore`（可 dispatch 时改） | 后台游戏高负载下桌面交互更稳 |
| `_use_llvm_lto` | `thin`（可 dispatch 时改） | 16 GB runner 刚好够；OOM 就改 `none` |
| `_HZ_ticks` / `_preempt` | `1000` / `full` | PKGBUILD 默认即此，不额外覆盖 |

## 使用

```bash
git init -b main && git add -A && git commit -m "ci: build linux-cachyos"
gh repo create cachyos-kernel-ci --private --source . --push
# 无 gh 则手动: git remote add origin git@github.com:<user>/cachyos-kernel-ci.git && git push -u origin main
```

然后到 **Actions → build-linux-cachyos → Run workflow**（可选调度器与 LTO 模式）。
跑完在该次运行页面的 **Artifacts** 下载 `linux-cachyos-pkg`。

## 本机安装

```bash
sudo pacman -U ./linux-cachyos-*.pkg.tar.zst
sudo grub-mkconfig -o /boot/grub/grub.cfg   # 按你实际引导器调整
```

与现有 `linux-mainline` 并存，GRUB 菜单可随时切换对比。

## 注意

- 单次构建约 2.5~4 小时；私有仓库免费额度 2000 分钟/月（约够 6~8 次），公开仓库不限
- `schedule` 每周五自动跟上游最新版，不需要可删掉 `.github/workflows/build.yml` 里 `schedule:` 段
- 打 tag（`git tag v7.4.0-cy1 && git push --tags`）会自动发 Release

# CI-сборка ядра для Honor 7A Pro (AUM-L29 / msm8937)

Готовый GitHub Actions набор. Собирает `Image.gz-dtb` за ~5–10 минут на раннере,
без телефона и swap.

## Что внутри

- `ci/.github/workflows/build.yml` — workflow (клонирует ядро, применяет патч, собирает, отдаёт артефакт).
- `ci/patches/0001-gcc12-fixes.patch` — наши правки под GCC 12:
  - `Makefile` — CFI-плагин только если он реально есть;
  - `arch/arm64/mm/proc.S` — `.section ".text.init","ax"`, `.type crval,%object`;
  - `wlan_nv_template_builtin.c` — статические смещения через `offsetof`-совместимый вид.
- `ci/cmdline.txt` — cmdline, который вшивается через `CONFIG_CMDLINE` + `CONFIG_CMDLINE_FORCE=y`.
- `ci/build.sh` — сам скрипт сборки (defconfig → вшить cmdline → olddefconfig → Image.gz-dtb).

## Как запустить

1. Запушь **эту папку** (содержимое `ci/` + `.github/`) в свой GitHub-репозиторий.
   Важно: `.github/workflows/build.yml` должен лежать в корне репозитория, а `ci/` — рядом.
2. Ветку назови `ci-build` (workflow триггерится на push в неё) или запусти вручную
   через **Actions → build-kernel → Run workflow**.
3. По окончании скачай артефакт `Image.gz-dtb`.

## Прошивка

У Honor 7A Pro **нет раздела `boot`**, поэтому шьётся раздел `kernel`:

```
python3 repack-boot.py kernel_bfm_off.img Image.gz-dtb kernel_baked.img
fastboot flash kernel kernel_baked.img
```

`ramdisk` не трогаем — он отдельный и остаётся рабочим.

## Замечания

- `CONFIG_HUAWEI_CFI` должен оставаться выключенным (плагин `cfi.so` под GCC 4.9,
  с современным GCC несовместим). Патч `Makefile` это гарантирует.
- Если меняешь cmdline — правь `ci/cmdline.txt` и перезапускай workflow.
- Для отладки GSI иногда нужен `androidboot.selinux=permissive` — сделай отдельную
  ветку/файл cmdline и отдельный прогон.

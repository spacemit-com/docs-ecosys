#!/bin/bash
#
# genzip.sh — 把编译产物打成刷机包（zip + 两级 SHA256SUMS）
#
# 用法：
#   ./genzip.sh          # 产品名默认 pico
#   ./genzip.sh <产品名>
#
# 产物：
#   ../packages/spacemit-k3-android17-<产品名>.zip
#   ../packages/SHA256SUMS              外层，校验 zip
#
# 包内结构（解压后）：
#   spacemit-k3-android17-<产品名>/
#     ├── 交付文件
#     └── SHA256SUMS                    内层，校验包内文件
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}"

OUT="out/target/product/k3"
PRODUCT="${1:-pico}"
PKG="spacemit-k3-android17-${PRODUCT}"
PKGDIR="${PKGDIR:-${SCRIPT_DIR}/../packages}"
STAGE="$(mktemp -d)"
DEST="${STAGE}/${PKG}"

trap 'rm -rf "${STAGE}"' EXIT

TOTAL_STEPS=6
STEP_N=0
T0=${SECONDS}
S0=${SECONDS}

# 打印步骤标题，并重置本步计时
step() {
    STEP_N=$((STEP_N + 1))
    S0=${SECONDS}
    echo
    echo "==> [${STEP_N}/${TOTAL_STEPS}] $*"
}

# 本步成功的简短回执，附带本步耗时
ok() {
    echo "    ✓ $*  ($((SECONDS - S0))s)"
}

info() {
    echo "    $*"
}

elapsed_total() {
    local d=$((SECONDS - T0))
    printf '%dm%02ds' $((d / 60)) $((d % 60))
}

IMAGES="boot.img init_boot.img vendor_boot.img super.img
        system.img vendor.img system_dlkm.img vendor_dlkm.img
        vbmeta.img vbmeta_system_dlkm.img vbmeta_vendor_dlkm.img
        userdata.img dtb.img
        u-boot.itb fw_dynamic.itb env.bin flash_pico_itx.sh
        partition_nor.json
        factory/FSBL.bin factory/bootinfo_spinor.bin
        factory/bootinfo_spinand.bin factory/bootinfo_block.bin
        factory/ec.bin"

N_IMAGES=$(echo ${IMAGES} | wc -w)

# ---------------------------------------------------------------- 1. 校验产物
step "校验编译产物"
info "目录: ${OUT}"
info "产品: ${PRODUCT}"
[ -d "${OUT}" ] || { echo "错误: 找不到 ${OUT}，请先完成编译" >&2; exit 1; }

missing=0
for f in ${IMAGES}; do
    if [ ! -f "${OUT}/${f}" ]; then
        echo "    缺失: ${f}" >&2
        missing=1
    fi
done
[ "${missing}" -eq 0 ] || { echo "产物不齐，请先完成编译" >&2; exit 1; }
ok "${N_IMAGES} 个产物齐全"

# ---------------------------------------------------------------- 2. 复制
step "复制到临时目录"
info "目标: ${DEST}"
mkdir -p "${DEST}/factory"
i=0
for f in ${IMAGES}; do
    i=$((i + 1))
    printf '    (%2d/%d) %s\n' "${i}" "${N_IMAGES}" "${f}"
    cp "${OUT}/${f}" "${DEST}/${f}"
done
chmod +x "${DEST}/flash_pico_itx.sh"
ok "已复制 ${N_IMAGES} 个文件，共 $(du -sh "${DEST}" | cut -f1)"

# ---------------------------------------------------------------- 3. 内层校验和
step "生成包内 SHA256SUMS"
( cd "${DEST}" && find . -type f ! -name SHA256SUMS -printf '%P\n' \
    | sort | xargs -d '\n' sha256sum > SHA256SUMS )
ok "$(wc -l < "${DEST}/SHA256SUMS") 条记录 → ${PKG}/SHA256SUMS"

# ---------------------------------------------------------------- 4. 打 zip
step "打包 zip"
mkdir -p "${PKGDIR}"
rm -f "${PKGDIR}/${PKG}.zip"
info "目标: ${PKGDIR}/${PKG}.zip"
info "待压缩: $(du -sh "${DEST}" | cut -f1)（zip 期间无输出，super.img 较大时会等一会）"
( cd "${STAGE}" && zip -q -r "${PKGDIR}/${PKG}.zip" "${PKG}" )
ok "zip 大小 $(du -h "${PKGDIR}/${PKG}.zip" | cut -f1)"

# ---------------------------------------------------------------- 5. 外层校验和
step "生成外层 SHA256SUMS"
( cd "${PKGDIR}" && sha256sum "${PKG}.zip" > SHA256SUMS )
ok "${PKGDIR}/SHA256SUMS"
info "$(cat "${PKGDIR}/SHA256SUMS")"

# ---------------------------------------------------------------- 6. 汇总
step "完成"
info "zip  : ${PKGDIR}/${PKG}.zip"
info "sums : ${PKGDIR}/SHA256SUMS"
info "总用时 $(elapsed_total)"
echo
echo "${PKGDIR}/${PKG}.zip"

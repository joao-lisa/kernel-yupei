#!/bin/bash

# Xiaomi Pad 8 (yupei) Kernel (Android 15 - GKI 6.6)
# Kernel + KSU Next + SusFS + Performance Optimizations Patches

set -e

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$BASE_DIR"

# Criar pasta base se não existir
mkdir -p kernel/xiaomi
mkdir -p extras/ksu

echo "==> Clonando repositório do Kernel Xiaomi Pad 8 (yupei)..."
if [ ! -d "kernel/xiaomi/yupei" ]; then
    git clone --depth=1 https://github.com/xiaomi-pad-8-development/android_kernel_xiaomi_yupei.git -b seventeen kernel/xiaomi/yupei
else
    echo "Repositório do kernel já existe em kernel/xiaomi/yupei"
fi

echo "==> Clonando Wild Kernel Patches..."
if [ ! -d "extras/ksu/wild-kernel-patches" ]; then
    git clone --depth=1 https://github.com/WildKernels/kernel_patches.git extras/ksu/wild-kernel-patches
else
    echo "Repositório de patches já existe"
fi

cd kernel/xiaomi/yupei

echo "==> Adicionando KernelSU-Next (dev-susfs)..."
curl -LSs "https://raw.githubusercontent.com/pershoot/KernelSU-Next/dev-susfs/kernel/setup.sh" | bash -s dev-susfs

echo "==> Aplicando patches do SusFS v1.5.x para GKI 6.6 (gki-android15-6.6)..."
if [ ! -d "../../../extras/ksu/susfs" ]; then
    git clone https://gitlab.com/simonpunk/susfs4ksu.git -b gki-android15-6.6 ../../../extras/ksu/susfs
fi

cp -f ../../../extras/ksu/susfs/kernel_patches/fs/* fs/ 2>/dev/null || true
cp -f ../../../extras/ksu/susfs/kernel_patches/include/linux/* include/linux/ 2>/dev/null || true
patch -p1 -ui ../../../extras/ksu/susfs/kernel_patches/50_add_susfs_in_gki-android15-6.6.patch || true

echo "==> Aplicando Module Check Bypass (Kernel 6.6 - kernel/module/version.c)..."
if [ -f "kernel/module/version.c" ]; then
    sed -i '/bad_version:/{:a;n;/return 0;/{s/return 0;/return 1;/;b};ba}' kernel/module/version.c
elif [ -f "kernel/module.c" ]; then
    sed -i '/bad_version:/{:a;n;/return 0;/{s/return 0;/return 1;/;b};ba}' kernel/module.c
fi

echo "==> Aplicando Baseband-guard (BBG)..."
curl -LSs https://github.com/vc-teahouse/Baseband-guard/raw/main/setup.sh | bash || true
sed -i '/^config LSM$/,/^help$/{ /^[[:space:]]*default/ { /baseband_guard/! s/selinux/selinux,baseband_guard/ } }' security/Kconfig

echo "==> Aplicando LRNG v59..."
if [ ! -d "drivers/char/lrng" ]; then
    git clone --depth=1 https://github.com/smuellerDD/lrng.git drivers/char/lrng/
fi

echo "==> Aplicando Droidspaces SYSVIPC patch..."
if [ ! -d "droidspaces" ]; then
    git clone --depth=1 https://github.com/ravindu644/Droidspaces-OSS.git droidspaces
fi
patch -p1 < droidspaces/Documentation/resources/kernel-patches/GKI/below-kernel-6.12/001.GKI-below-6.12-fix_sysvipc_kabi_6_7_8.patch || true

echo "==> Aplicando Otimizações e Patches de Performance..."
patch -p1 --forward < ../../../extras/ksu/wild-kernel-patches/common/optimized_mem_operations.patch || true
patch -p1 --forward < ../../../extras/ksu/wild-kernel-patches/common/file_struct_8bytes_align.patch || true
patch -p1 --forward < ../../../extras/ksu/wild-kernel-patches/common/add_timeout_wakelocks_globally.patch || true
patch -p1 --forward < ../../../extras/ksu/wild-kernel-patches/common/f2fs_reduce_congestion.patch || true
patch -p1 --forward < ../../../extras/ksu/wild-kernel-patches/common/force_tcp_nodelay.patch || true
patch -p1 --forward < ../../../extras/ksu/wild-kernel-patches/common/mem_opt_prefetch.patch || true
patch -p1 --forward < ../../../extras/ksu/wild-kernel-patches/common/reduce_gc_thread_sleep_time.patch || true
patch -p1 --forward < ../../../extras/ksu/wild-kernel-patches/common/add_limitation_scaling_min_freq.patch || true
patch -p1 --forward < ../../../extras/ksu/wild-kernel-patches/common/adjust_cpu_scan_order.patch || true
patch -p1 --forward < ../../../extras/ksu/wild-kernel-patches/common/f2fs_enlarge_min_fsync_blocks.patch || true
patch -p1 --forward < ../../../extras/ksu/wild-kernel-patches/common/increase_ext4_default_commit_age.patch || true
patch -p1 --forward < ../../../extras/ksu/wild-kernel-patches/common/increase_sk_mem_packets.patch || true
patch -p1 --forward < ../../../extras/ksu/wild-kernel-patches/common/re_write_limitation_scaling_min_freq.patch || true
patch -p1 --forward < ../../../extras/ksu/wild-kernel-patches/common/reduce_pci_pme_wakeups.patch || true
patch -p1 --forward < ../../../extras/ksu/wild-kernel-patches/common/silence_irq_cpu_logspam.patch || true
patch -p1 --forward < ../../../extras/ksu/wild-kernel-patches/common/silence_system_logspam.patch || true
patch -p1 --forward < ../../../extras/ksu/wild-kernel-patches/common/use_unlikely_wrap_cpufreq.patch || true

# Patch Unicode bypass adequado para Linux 6.1+
patch -p1 --forward < ../../../extras/ksu/wild-kernel-patches/common/unicode_bypass_fix_6.1+.patch || true

# NTSync para GKI Android 15 (Kernel 6.6)
patch -p1 --forward < ../../../extras/ksu/wild-kernel-patches/common/ntsync/ntsync_base.patch || true
patch -p1 --forward < ../../../extras/ksu/wild-kernel-patches/common/ntsync/ntsync_compat_android15-6.6.patch || true

# Defconfig do Xiaomi Pad 8 (yupei)
defconfig="./arch/arm64/configs/yupei_defconfig"
if [ ! -f "$defconfig" ]; then
    defconfig="./arch/arm64/configs/gki_defconfig"
fi

echo "==> Configurando flags no defconfig ($defconfig)..."

# KernelSU Core Configuration
echo "CONFIG_KSU=y" >> "$defconfig"
echo "CONFIG_KSU_KPROBES_HOOK=n" >> "$defconfig"

# SUSFS Configuration
echo "CONFIG_KSU_SUSFS=y" >> "$defconfig"
echo "#CONFIG_KSU_SUSFS_HAS_MAGIC_MOUNT=y" >> "$defconfig"
echo "CONFIG_KSU_SUSFS_SUS_PATH=y" >> "$defconfig"
echo "CONFIG_KSU_SUSFS_SUS_MOUNT=y" >> "$defconfig"
echo "CONFIG_KSU_SUSFS_TRY_UMOUNT=y" >> "$defconfig"

# SUSFS Auto Mount Features
echo "CONFIG_KSU_SUSFS_AUTO_ADD_SUS_KSU_DEFAULT_MOUNT=y" >> "$defconfig"
echo "CONFIG_KSU_SUSFS_AUTO_ADD_SUS_BIND_MOUNT=y" >> "$defconfig"
echo "CONFIG_KSU_SUSFS_AUTO_ADD_TRY_UMOUNT_FOR_BIND_MOUNT=y" >> "$defconfig"

# SUSFS Advanced Features
echo "CONFIG_KSU_SUSFS_SUS_KSTAT=y" >> "$defconfig"
echo "CONFIG_KSU_SUSFS_SUS_OVERLAYFS=n" >> "$defconfig"
echo "CONFIG_KSU_SUSFS_SPOOF_UNAME=y" >> "$defconfig"
echo "CONFIG_KSU_SUSFS_SPOOF_CMDLINE_OR_BOOTCONFIG=y" >> "$defconfig"
echo "CONFIG_KSU_SUSFS_OPEN_REDIRECT=y" >> "$defconfig"
echo "CONFIG_KSU_SUSFS_SUS_MAP=y" >> "$defconfig"

# SUSFS Debugging and Security
echo "CONFIG_KSU_SUSFS_ENABLE_LOG=y" >> "$defconfig"
echo "CONFIG_KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS=y" >> "$defconfig"

# KPatch Next Support
echo "CONFIG_KALLSYMS=y" >> "$defconfig"
echo "CONFIG_KALLSYMS_ALL=y" >> "$defconfig"

# Mountify Support
echo "CONFIG_TMPFS_XATTR=y" >> "$defconfig"
echo "CONFIG_TMPFS_POSIX_ACL=y" >> "$defconfig"

# Enable OverlayFS Support
echo "CONFIG_OVERLAY_FS=y" >> "$defconfig"

# BBG
echo "CONFIG_BBG=y" >> "$defconfig"

# LRNG v59
echo "CONFIG_LRNG=y" >> "$defconfig"
echo "CONFIG_LRNG_SHA256=y" >> "$defconfig"
echo "CONFIG_LRNG_COLLECTION_SIZE=1024" >> "$defconfig"
echo "CONFIG_LRNG_HEALTH_TESTS=y" >> "$defconfig"
echo "CONFIG_LRNG_RCT_CUTOFF=31" >> "$defconfig"
echo "CONFIG_LRNG_APT_CUTOFF=325" >> "$defconfig"
echo "CONFIG_LRNG_IRQ=y" >> "$defconfig"
echo "CONFIG_LRNG_CONTINUOUS_COMPRESSION_ENABLED=y" >> "$defconfig"

# Networking Configuration
echo "CONFIG_IP_NF_TARGET_TTL=y" >> "$defconfig"
echo "CONFIG_IP6_NF_TARGET_HL=y" >> "$defconfig"
echo "CONFIG_IP6_NF_MATCH_HL=y" >> "$defconfig"

# Add more TCP Congestion Control
echo "CONFIG_TCP_CONG_ADVANCED=y" >> "$defconfig"
echo "CONFIG_NET_SCH_FQ=y" >> "$defconfig"
echo "CONFIG_TCP_CONG_BIC=y" >> "$defconfig"
echo "CONFIG_TCP_CONG_WESTWOOD=y" >> "$defconfig"
echo "CONFIG_TCP_CONG_HTCP=y" >> "$defconfig"
echo "CONFIG_TCP_CONG_CUBIC=y" >> "$defconfig"

# Enable Traffic Shaping (Qdisc) Configs
echo "CONFIG_NET_SCH_FQ=y" >> "$defconfig"
echo "CONFIG_NET_SCH_FQ_CODEL=y" >> "$defconfig"
echo "CONFIG_NET_SCH_CAKE=y" >> "$defconfig"

# Enable Connection Marking Configs
echo "CONFIG_NET_ACT_CONNMARK=y" >> "$defconfig"

# Enable TTL/Hop Limit Target Configs
echo "CONFIG_IP_NF_TARGET_TTL=y" >> "$defconfig"
echo "CONFIG_IP6_NF_TARGET_HL=y" >> "$defconfig"
echo "CONFIG_IP6_NF_MATCH_HL=y" >> "$defconfig"

# Enable Wireguard VPN Configs
echo "CONFIG_WIREGUARD=y" >> "$defconfig"

# IPSet Support
echo "CONFIG_IP_SET=y" >> "$defconfig"
echo "CONFIG_IP_SET_MAX=65534" >> "$defconfig"
echo "CONFIG_IP_SET_BITMAP_IP=y" >> "$defconfig"
echo "CONFIG_IP_SET_BITMAP_IPMAC=y" >> "$defconfig"
echo "CONFIG_IP_SET_BITMAP_PORT=y" >> "$defconfig"
echo "CONFIG_IP_SET_HASH_IP=y" >> "$defconfig"
echo "CONFIG_IP_SET_HASH_IPMARK=y" >> "$defconfig"
echo "CONFIG_IP_SET_HASH_IPPORT=y" >> "$defconfig"
echo "CONFIG_IP_SET_HASH_IPPORTIP=y" >> "$defconfig"
echo "CONFIG_IP_SET_HASH_IPPORTNET=y" >> "$defconfig"
echo "CONFIG_IP_SET_HASH_IPMAC=y" >> "$defconfig"
echo "CONFIG_IP_SET_HASH_MAC=y" >> "$defconfig"
echo "CONFIG_IP_SET_HASH_NETPORTNET=y" >> "$defconfig"
echo "CONFIG_IP_SET_HASH_NET=y" >> "$defconfig"
echo "CONFIG_IP_SET_HASH_NETNET=y" >> "$defconfig"
echo "CONFIG_IP_SET_HASH_NETPORT=y" >> "$defconfig"
echo "CONFIG_IP_SET_HASH_NETIFACE=y" >> "$defconfig"
echo "CONFIG_IP_SET_LIST_SET=y" >> "$defconfig"
echo "CONFIG_NETFILTER_XT_MATCH_ADDRTYPE=y" >> "$defconfig"
echo "CONFIG_NETFILTER_XT_SET=y" >> "$defconfig"
echo "CONFIG_NETFILTER_XT_TARGET_LOG=y" >> "$defconfig" 
echo "CONFIG_NETFILTER_XT_MATCH_RECENT=y" >> "$defconfig"
echo "CONFIG_IP6_NF_TARGET_MASQUERADE=y" >> "$defconfig"

# NTSync Support
echo "CONFIG_NTSYNC=y" >> "$defconfig"

# Configure ZRAM Writeback - Better memory management
echo "CONFIG_ZRAM_WRITEBACK=y" >> "$defconfig"
echo "CONFIG_ZRAM_MEMORY_TRACKING=y" >> "$defconfig"

# Droidspaces support
echo "CONFIG_IPC_NS=y" >> "$defconfig"
echo "CONFIG_PID_NS=y" >> "$defconfig"
echo "CONFIG_POSIX_MQUEUE=y" >> "$defconfig"
echo "CONFIG_DEVTMPFS=y" >> "$defconfig"
echo "CONFIG_BINFMT_MISC=y" >> "$defconfig"
echo "CONFIG_BINFMT_SCRIPT=y" >> "$defconfig"
echo "CONFIG_BINFMT_ELF=y" >> "$defconfig"

# Build Optimization Configuration
echo "CONFIG_CC_OPTIMIZE_FOR_PERFORMANCE=n" >> "$defconfig"
echo "CONFIG_CC_OPTIMIZE_FOR_PERFORMANCE_O3=y" >> "$defconfig"

echo "==> Ajustando Versionamento e Localversion..."
echo 'CONFIG_LOCALVERSION="-android15-8-syd"' >> "$defconfig"
echo "CONFIG_LOCALVERSION_AUTO=n" >> "$defconfig"

echo "==> Ajustes de compatibilidade do compilador..."
echo 'KBUILD_CFLAGS += -Wuninitialized' >> Makefile
echo 'KBUILD_CFLAGS += -Wno-sometimes-uninitialized' >> Makefile

if [ -f "arch/arm64/kvm/sys_regs.c" ]; then
    sed -i '/^[[:space:]]*struct sys_reg_desc clidr[[:space:]]*;/s/;$/ = { 0 };/' arch/arm64/kvm/sys_regs.c || true
fi

if [ -f "drivers/i3c/master.c" ]; then
    sed -i 's/struct i2c_dev_desc \*i2cdev;/struct i2c_dev_desc *i2cdev = NULL;/' drivers/i3c/master.c || true
fi

if [ -f "drivers/rpmsg/rpmsg_core.c" ]; then
    sed -i 's/&rpdev->driver_override/(const char **)\&rpdev->driver_override/' drivers/rpmsg/rpmsg_core.c || true
fi

# Voltar para a raiz do workspace
cd "$BASE_DIR"

echo "==> Criando script de compilação e empacotamento com AnyKernel3 (build.sh)..."

cat << 'EOF' > build.sh
#!/bin/bash

# Script de compilação e empacotamento do Kernel para Xiaomi Pad 8 (yupei)
# Empacota em formato flashable via AnyKernel3

set -e

WORK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KERNEL_DIR="$WORK_DIR/kernel/xiaomi/yupei"
OUT_DIR="$KERNEL_DIR/out"
ANYKERNEL_DIR="$WORK_DIR/AnyKernel3"
CLANG_DIR="$WORK_DIR/yuri-clang"
ZIP_DIR="$WORK_DIR/build_output"
DEVICE="yupei"
DEFCONFIG="yupei_defconfig"
ARCH=arm64
SUBARCH=arm64

# Configuração de Toolchain (yuri-clang local no projeto ou download automático da Release)
RELEASE_REPO="joao-lisa/kernel-yupei"
RELEASE_TAG="toolchain-yuri-clang"

if [ ! -d "$CLANG_DIR/bin" ] && [ -z "$CLANG_PATH" ]; then
    echo "==> Toolchain não encontrada localmente em $CLANG_DIR. Verificando GitHub Release ($RELEASE_TAG)..."
    mkdir -p "$WORK_DIR/.tmp_clang_dl"
    API_URL="https://api.github.com/repos/$RELEASE_REPO/releases/tags/$RELEASE_TAG"
    PARTS=$(curl -fsSL "$API_URL" 2>/dev/null | grep -oE 'https://github.com/[^"]+/yuri-clang\.tar\.zst\.part-[a-z]+' | sort || true)
    if [ -n "$PARTS" ]; then
        for url in $PARTS; do
            fname="$(basename "$url")"
            echo "    Baixando $fname..."
            curl -fL --retry 3 -o "$WORK_DIR/.tmp_clang_dl/$fname" "$url"
        done
        echo "==> Extraindo yuri-clang..."
        cat "$WORK_DIR/.tmp_clang_dl"/yuri-clang.tar.zst.part-* | tar --zstd -xf - -C "$WORK_DIR"
        rm -rf "$WORK_DIR/.tmp_clang_dl"
    else
        rm -rf "$WORK_DIR/.tmp_clang_dl"
    fi
fi

if [ -d "$CLANG_DIR/bin" ]; then
    export PATH="$CLANG_DIR/bin:$PATH"
elif [ -n "$CLANG_PATH" ] && [ -d "$CLANG_PATH/bin" ]; then
    export PATH="$CLANG_PATH/bin:$PATH"
else
    echo "ERRO: Toolchain yuri-clang não encontrada em $CLANG_DIR/bin!"
    exit 1
fi

echo "=================================================="
echo " Iniciando processo de compilação: $DEVICE"
echo " Toolchain: $CLANG_DIR"
echo " Clang em uso: $(clang --version | head -n 1)"
echo "=================================================="

if [ ! -d "$KERNEL_DIR" ]; then
    echo "ERRO: Código-fonte do kernel não encontrado em $KERNEL_DIR!"
    exit 1
fi

# Verificar AnyKernel3 e garantir binários ARM64 (SM8735 não suporta ELF 32-bit)
if [ ! -d "$ANYKERNEL_DIR" ]; then
    echo "==> Baixando AnyKernel3..."
    git clone https://github.com/osm0sis/AnyKernel3.git "$ANYKERNEL_DIR"
fi

if file "$ANYKERNEL_DIR/tools/busybox" 2>/dev/null | grep -q "32-bit"; then
    echo "==> Atualizando ferramentas do AnyKernel3 para ARM64 (64-bit)..."
    git -C "$ANYKERNEL_DIR" fetch origin arm64-tools:refs/remotes/origin/arm64-tools 2>/dev/null || true
    for bin in busybox fec httools_static lptools_static magiskboot magiskpolicy snapshotupdater_static; do
        git -C "$ANYKERNEL_DIR" show "origin/arm64-tools:$bin" > "$ANYKERNEL_DIR/tools/$bin"
        chmod 755 "$ANYKERNEL_DIR/tools/$bin"
    done
fi

# Ajustar anykernel.sh para yupei
cat << 'EAK' > "$ANYKERNEL_DIR/anykernel.sh"
### AnyKernel3 Ramdisk Mod Script
## osm0sis @ xda-developers

properties() { '
kernel.string=KernelSU-Next + SusFS Kernel for Xiaomi Pad 8 (yupei)
do.devicecheck=1
do.modules=0
do.systemless=1
do.cleanup=1
do.cleanuponabort=0
device.name1=yupei
device.name2=tuna
device.name3=tuna7
device.name4=tunap
supported.versions=14-16
'; }

# Configuração de partições
BLOCK=boot;
IS_SLOT_DEVICE=auto;
RAMDISK_COMPRESSION=auto;
PATCH_VBMETA_FLAG=auto;

# Importar ferramentas do AnyKernel3
. tools/ak3-core.sh;

# Instalar Kernel no Boot
dump_boot;
write_boot;
EAK

# Compilar
cd "$KERNEL_DIR"
mkdir -p "$OUT_DIR"

MAKE_ARGS=(
    O="$OUT_DIR"
    ARCH=$ARCH
    SUBARCH=$SUBARCH
    LLVM=1
    LLVM_IAS=1
    CC=clang
    LD=ld.lld
    HOSTCC=clang
    HOSTCXX=clang++
    HOSTLD=ld.lld
    HOSTAR=llvm-ar
    HOSTLDFLAGS="-fuse-ld=lld"
    USERLDFLAGS="-fuse-ld=lld"
    AR=llvm-ar
    NM=llvm-nm
    OBJCOPY=llvm-objcopy
    OBJDUMP=llvm-objdump
    READELF=llvm-readelf
    STRIP=llvm-strip
    CLANG_TRIPLE=aarch64-linux-gnu-
    CROSS_COMPILE=aarch64-linux-gnu-
    CROSS_COMPILE_COMPAT=arm-linux-gnueabi-
)

echo "==> Gerando configuração ($DEFCONFIG)..."
if [ -f "arch/arm64/configs/$DEFCONFIG" ]; then
    make "${MAKE_ARGS[@]}" "$DEFCONFIG"
else
    make "${MAKE_ARGS[@]}" gki_defconfig
fi

# Desabilitar AUTOFDO_CLANG (evita crash 'IO sandbox violation' no LLVM 24) e WERROR (novos warnings do Clang 24)
./scripts/config --file "$OUT_DIR/.config" -d AUTOFDO_CLANG -d WERROR
make "${MAKE_ARGS[@]}" olddefconfig

echo "==> Compilando Kernel Image (GKI 6.6)..."
CORES=$(nproc --all)
make -j"$CORES" "${MAKE_ARGS[@]}" Image

IMAGE_FILE="$OUT_DIR/arch/arm64/boot/Image"

if [ ! -f "$IMAGE_FILE" ]; then
    echo "ERRO: O arquivo Image não foi gerado em $IMAGE_FILE!"
    exit 1
fi

echo "==> Empacotando Kernel com AnyKernel3..."
mkdir -p "$ZIP_DIR"
cd "$ANYKERNEL_DIR"

# Limpar builds antigas no AnyKernel3
rm -f Image *.dtb *.zip

# Copiar kernel compilado
cp "$IMAGE_FILE" .

# Nome do arquivo ZIP
DATE=$(date +"%Y%m%d_%H%M%S")
ZIP_NAME="Kernel-$DEVICE-KSU-SusFS-$DATE.zip"

zip -r9 "$ZIP_DIR/$ZIP_NAME" . -x ".git/*" ".github/*" "README.md" "*placeholder"

echo "=================================================="
echo " Build concluída com sucesso!"
echo " Arquivo gerado: $ZIP_DIR/$ZIP_NAME"
echo "=================================================="
EOF

chmod +x build.sh

echo "==> Script build.sh criado e configurado como executável!"
echo "==> Setup Concluído com Sucesso!"

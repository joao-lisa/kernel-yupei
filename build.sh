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

echo "=================================================="
echo " Iniciando processo de compilação: $DEVICE"
echo "=================================================="

if [ ! -d "$KERNEL_DIR" ]; then
    echo "ERRO: Código-fonte do kernel não encontrado em $KERNEL_DIR!"
    echo "Execute ./setup.sh primeiro para preparar a árvore do kernel."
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

# Toolchain / Compilador Clang (yuri-clang local no projeto ou download automático da Release)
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

echo "==> Diretório da Toolchain: $CLANG_DIR"
echo "==> Clang em uso: $(clang --version | head -n 1)"

# Compilar
cd "$KERNEL_DIR"
mkdir -p "$OUT_DIR"

MAKE_ARGS=(
    ARCH=$ARCH
    SUBARCH=$SUBARCH
    O="$OUT_DIR"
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

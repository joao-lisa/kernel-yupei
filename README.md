# Kernel Xiaomi Pad 8 (`yupei`) — GKI 6.6 (Android 15)

Árvore de compilação completa do Kernel para o **Xiaomi Pad 8 (`yupei` / SM8735)** com otimizações de performance e suporte integrado a root/stealth.

## Recursos Integrados
- **KernelSU-Next** (`v3.4.2` / branch `dev-susfs`)
- **SusFS v1.5.x** (`gki-android15-6.6`)
- **Baseband-guard (BBG)** integrado ao LSM
- **LRNG v59** (Linux Random Number Generator)
- **Droidspaces SYSVIPC** & **NTSync** (`android15-6.6`)
- **Wild Kernel Performance Patches** (memória, F2FS, TCP nodelay, wakelocks, `-O3`)
- **Rede Avançada & Memória**: WireGuard, IPSet, CAKE/FQ Qdisc, TCP Congestion Avançado, ZRAM Writeback
- **AnyKernel3 (ARM64)**: Empacotamento flashable com binários nativos de 64 bits

## Estrutura do Projeto
- `build.sh` — Script principal de compilação e geração do pacote `.zip` flashable em `build_output/`
- `setup.sh` — Script de referência/automação usado para preparar a árvore e aplicar todos os patches
- `kernel/xiaomi/yupei/` — Código-fonte do kernel GKI 6.6 já configurado e patcheado
- `AnyKernel3/` — Empacotador AnyKernel3 configurado para `yupei` (`tuna` / `tuna7` / `tunap`)
- `extras/` — Patches auxiliares do SusFS e Wild Kernels
- `yuri-clang/` — Toolchain **Yuki/Yuri Clang 24** (`+bolt +pgo +lto +polly`). Devido ao limite de 100 MB por arquivo do GitHub, a toolchain é distribuída na [aba Releases](https://github.com/joao-lisa/kernel-yupei/releases/tag/toolchain-yuri-clang) e baixada automaticamente pelo `build.sh` caso a pasta `yuri-clang/` não exista localmente.

## Como Compilar

```bash
git clone https://github.com/joao-lisa/kernel-yupei.git
cd kernel-yupei
./build.sh
```

O arquivo `.zip` flashable será gerado em `build_output/`.

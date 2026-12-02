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

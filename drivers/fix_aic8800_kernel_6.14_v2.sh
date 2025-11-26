#!/bin/bash

# Script de parcheo mejorado para AIC8800 en kernel 6.14
set -e

DRIVER_DIR="drivers/aic8800"
BACKUP_DIR="backup_original_$(date +%Y%m%d_%H%M%S)"

echo "==========================================="
echo "  Parcheo AIC8800 para Kernel 6.14 v2"
echo "==========================================="
echo ""

# Restaurar backup anterior si existe
if [ -d "backup_20251127_002707" ]; then
    echo "[0/5] Restaurando desde backup anterior..."
    rm -rf "$DRIVER_DIR"
    cp -r "backup_20251127_002707/aic8800" "drivers/"
    echo "✓ Restaurado"
    echo ""
fi

# Crear nuevo backup
echo "[1/5] Creando backup en $BACKUP_DIR..."
mkdir -p "$BACKUP_DIR"
cp -r "$DRIVER_DIR" "$BACKUP_DIR/"
echo "✓ Backup creado"
echo ""

# Fix 1: Arreglar sprintf overlapping
echo "[2/5] Arreglando sprintf en rwnx_platform.c..."
sed -i '1308{
N
s|sprintf(aic_fw_path, "%s/%s", aic_fw_path, "aic8800DC");|char temp_path[FW_PATH_MAX_LEN];\
        snprintf(temp_path, FW_PATH_MAX_LEN, "%s/%s", aic_fw_path, "aic8800DC");\
        strncpy(aic_fw_path, temp_path, FW_PATH_MAX_LEN - 1);\
        aic_fw_path[FW_PATH_MAX_LEN - 1] = '"'"'\\0'"'"';|
}' "$DRIVER_DIR/aic8800_fdrv/rwnx_platform.c"
echo "✓ sprintf corregido"
echo ""

# Fix 2: Arreglar redefiniciones de macros CORRECTAMENTE
echo "[3/5] Arreglando redefiniciones en rwnx_defs.h..."
# Eliminar SOLO las líneas 88-93 que son las redefiniciones dentro del #if
sed -i '88,93d' "$DRIVER_DIR/aic8800_fdrv/rwnx_defs.h"
echo "✓ Redefiniciones eliminadas"
echo ""

# Fix 3: Añadir flags al Makefile
echo "[4/5] Configurando flags de compilación..."
if [ -f "$DRIVER_DIR/aic8800_fdrv/Makefile" ]; then
    # Añadir flags al inicio
    sed -i '1i# Compatibility flags for kernel 6.14+\nccflags-y += -Wno-missing-prototypes -Wno-restrict\n' "$DRIVER_DIR/aic8800_fdrv/Makefile"
    echo "✓ Flags añadidos"
else
    echo "⚠ Makefile no encontrado"
fi

if [ -f "$DRIVER_DIR/aic_load_fw/Makefile" ]; then
    sed -i '1i# Compatibility flags for kernel 6.14+\nccflags-y += -Wno-missing-prototypes\n' "$DRIVER_DIR/aic_load_fw/Makefile"
    echo "✓ Flags añadidos a aic_load_fw"
fi
echo ""

# Fix 4: Arreglar el error del MODULE_IMPORT_NS
echo "[5/5] Arreglando MODULE_IMPORT_NS en aic_bluetooth_main.c..."
sed -i '/MODULE_IMPORT_NS(VFS_internal_I_am_really_a_filesystem_and_am_NOT_a_driver);/d' \
    "$DRIVER_DIR/aic_load_fw/aic_bluetooth_main.c"
echo "✓ MODULE_IMPORT_NS eliminado"
echo ""

# Compilar
echo "[6/6] Compilando..."
cd "$DRIVER_DIR"
make clean > /dev/null 2>&1
if make 2>&1 | tee /tmp/aic8800_build.log; then
    echo ""
    echo "==========================================="
    echo "  ✓ COMPILACIÓN EXITOSA"
    echo "==========================================="
    echo ""
    echo "Para instalar:"
    echo "  cd $DRIVER_DIR && sudo make install"
    echo ""
    echo "Backup guardado en: $BACKUP_DIR"
else
    echo ""
    echo "==========================================="
    echo "  ✗ ERROR - Ver /tmp/aic8800_build.log"
    echo "==========================================="
    echo ""
    echo "Para restaurar:"
    echo "  rm -rf $DRIVER_DIR"
    echo "  cp -r $BACKUP_DIR/aic8800 drivers/"
    exit 1
fi


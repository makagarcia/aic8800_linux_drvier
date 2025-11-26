#!/bin/bash
set -e

echo "=========================================="
echo "  Parcheo Definitivo AIC8800 - Kernel 6.14"
echo "=========================================="
echo ""

DRIVER_DIR="drivers/aic8800"

# 1. Fix sprintf
echo "[1/5] Arreglando sprintf..."
sed -i '1308s|sprintf(aic_fw_path, "%s/%s", aic_fw_path, "aic8800DC");|{ char temp_path[FW_PATH_MAX_LEN]; snprintf(temp_path, FW_PATH_MAX_LEN, "%s/%s", aic_fw_path, "aic8800DC"); strncpy(aic_fw_path, temp_path, FW_PATH_MAX_LEN - 1); aic_fw_path[FW_PATH_MAX_LEN - 1] = '"'"'\\0'"'"'; }|' \
    "$DRIVER_DIR/aic8800_fdrv/rwnx_platform.c"
echo "✓ sprintf corregido"

# 2. Fix rwnx_defs.h - Comentar el bloque completo de redefiniciones
echo "[2/5] Comentando redefiniciones en rwnx_defs.h..."
sed -i '88,93s|^|// DISABLED FOR KERNEL 6.14: |' "$DRIVER_DIR/aic8800_fdrv/rwnx_defs.h"
echo "✓ Redefiniciones comentadas"

# 3. Fix MODULE_IMPORT_NS
echo "[3/5] Eliminando MODULE_IMPORT_NS..."
sed -i '/MODULE_IMPORT_NS.*VFS_internal/d' "$DRIVER_DIR/aic_load_fw/aic_bluetooth_main.c"
echo "✓ MODULE_IMPORT_NS eliminado"

# 4. Añadir flags de compilación robustos
echo "[4/5] Añadiendo flags de compilación..."

# Para aic8800_fdrv
if ! grep -q "Wno-incompatible-pointer-types" "$DRIVER_DIR/aic8800_fdrv/Makefile"; then
    sed -i '1i# Compatibility flags for kernel 6.14+\nccflags-y += -Wno-missing-prototypes -Wno-missing-declarations\nccflags-y += -Wno-incompatible-pointer-types -Werror=implicit-function-declaration\n' \
        "$DRIVER_DIR/aic8800_fdrv/Makefile"
fi

# Para aic_load_fw
if ! grep -q "Wno-missing-prototypes" "$DRIVER_DIR/aic_load_fw/Makefile"; then
    sed -i '1i# Compatibility flags for kernel 6.14+\nccflags-y += -Wno-missing-prototypes -Wno-missing-declarations\n' \
        "$DRIVER_DIR/aic_load_fw/Makefile"
fi

echo "✓ Flags añadidos"

# 5. Compilar
echo "[5/5] Compilando..."
cd "$DRIVER_DIR"
make clean >/dev/null 2>&1 || true

echo ""
echo "Iniciando compilación (esto puede tardar unos minutos)..."
echo ""

if make 2>&1 | tee /tmp/aic8800_build.log; then
    # Verificar que realmente se crearon los .ko
    KO_COUNT=$(find . -name "*.ko" -type f | wc -l)
    
    if [ "$KO_COUNT" -ge 2 ]; then
        echo ""
        echo "=========================================="
        echo "  ✓ COMPILACIÓN EXITOSA"
        echo "=========================================="
        echo ""
        echo "Módulos compilados:"
        find . -name "*.ko" -type f -exec ls -lh {} \;
        echo ""
        echo "Para instalar el driver:"
        echo "  cd ~/aic8800_linux_drvier/drivers/aic8800"
        echo "  sudo make install"
        echo ""
        echo "Después de instalar:"
        echo "  sudo modprobe aic8800_fdrv"
        echo "  dmesg | tail -20"
    else
        echo ""
        echo "=========================================="
        echo "  ⚠ COMPILACIÓN INCOMPLETA"
        echo "=========================================="
        echo ""
        echo "No se generaron todos los módulos .ko"
        echo "Ver log: /tmp/aic8800_build.log"
        exit 1
    fi
else
    echo ""
    echo "=========================================="
    echo "  ✗ ERROR EN LA COMPILACIÓN"
    echo "=========================================="
    echo ""
    echo "Últimas líneas del error:"
    tail -30 /tmp/aic8800_build.log | grep -E "(error:|Error|ERROR|warning:)" || tail -30 /tmp/aic8800_build.log
    echo ""
    echo "Log completo: /tmp/aic8800_build.log"
    exit 1
fi

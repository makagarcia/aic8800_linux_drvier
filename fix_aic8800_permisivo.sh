#!/bin/bash
set -e

echo "=========================================="
echo "  Parcheo AIC8800 - Modo Permisivo"
echo "=========================================="
echo ""

DRIVER_DIR="drivers/aic8800"

# 1. Fix sprintf
echo "[1/4] Arreglando sprintf..."
sed -i '1308s|sprintf(aic_fw_path, "%s/%s", aic_fw_path, "aic8800DC");|{ char temp_path[FW_PATH_MAX_LEN]; snprintf(temp_path, FW_PATH_MAX_LEN, "%s/%s", aic_fw_path, "aic8800DC"); strncpy(aic_fw_path, temp_path, FW_PATH_MAX_LEN - 1); aic_fw_path[FW_PATH_MAX_LEN - 1] = '"'"'\\0'"'"'; }|' \
    "$DRIVER_DIR/aic8800_fdrv/rwnx_platform.c"
echo "✓ sprintf corregido"

# 2. Fix MODULE_IMPORT_NS
echo "[2/4] Eliminando MODULE_IMPORT_NS..."
sed -i '/MODULE_IMPORT_NS.*VFS_internal/d' "$DRIVER_DIR/aic_load_fw/aic_bluetooth_main.c"
echo "✓ MODULE_IMPORT_NS eliminado"

# 3. Comentar redefiniciones problemáticas
echo "[3/4] Desactivando redefiniciones..."
sed -i '88,93s|^#define|// #define|' "$DRIVER_DIR/aic8800_fdrv/rwnx_defs.h"
echo "✓ Redefiniciones desactivadas"

# 4. Añadir flags SUPER permisivos
echo "[4/4] Configurando compilación permisiva..."

cat > "$DRIVER_DIR/aic8800_fdrv/Makefile.new" << 'MAKEFILE'
# Flags permisivos para kernel 6.14
ccflags-y += -Wno-error
ccflags-y += -Wno-missing-prototypes
ccflags-y += -Wno-missing-declarations  
ccflags-y += -Wno-incompatible-pointer-types
ccflags-y += -Wno-discarded-qualifiers
ccflags-y += -Wno-restrict
ccflags-y += -w

MAKEFILE

cat "$DRIVER_DIR/aic8800_fdrv/Makefile" >> "$DRIVER_DIR/aic8800_fdrv/Makefile.new"
mv "$DRIVER_DIR/aic8800_fdrv/Makefile.new" "$DRIVER_DIR/aic8800_fdrv/Makefile"

cat > "$DRIVER_DIR/aic_load_fw/Makefile.new" << 'MAKEFILE'
# Flags permisivos para kernel 6.14
ccflags-y += -Wno-error
ccflags-y += -Wno-missing-prototypes
ccflags-y += -Wno-missing-declarations
ccflags-y += -w

MAKEFILE

cat "$DRIVER_DIR/aic_load_fw/Makefile" >> "$DRIVER_DIR/aic_load_fw/Makefile.new"
mv "$DRIVER_DIR/aic_load_fw/Makefile.new" "$DRIVER_DIR/aic_load_fw/Makefile"

echo "✓ Flags configurados"
echo ""

# Compilar
echo "Compilando (ignorando warnings)..."
echo ""
cd "$DRIVER_DIR"
make clean >/dev/null 2>&1 || true

if make 2>&1 | tee /tmp/aic8800_build.log; then
    KO_COUNT=$(find . -name "*.ko" -type f | wc -l)
    
    if [ "$KO_COUNT" -ge 2 ]; then
        echo ""
        echo "=========================================="
        echo "  ✓ COMPILACIÓN EXITOSA"
        echo "=========================================="
        echo ""
        echo "Módulos kernel generados:"
        find . -name "*.ko" -type f -exec ls -lh {} \;
        echo ""
        echo "Para instalar:"
        echo "  cd ~/aic8800_linux_drvier/drivers/aic8800"
        echo "  sudo make install"
        echo "  sudo modprobe aic8800_fdrv"
    else
        echo ""
        echo "⚠ Solo se generaron $KO_COUNT módulos"
        find . -name "*.ko" -type f
        exit 1
    fi
else
    echo ""
    echo "=========================================="
    echo "  ✗ COMPILACIÓN FALLIDA"
    echo "=========================================="
    echo ""
    grep -i "error:" /tmp/aic8800_build.log | tail -20
    exit 1
fi

#!/bin/bash
set -e

echo "=========================================="
echo "  Parcheo Completo AIC8800 - Kernel 6.14"
echo "=========================================="
echo ""

DRIVER_DIR="drivers/aic8800"

# 1. Eliminar TODOS los MODULE_IMPORT_NS problemáticos
echo "[1/5] Eliminando MODULE_IMPORT_NS de todos los archivos..."
find "$DRIVER_DIR" -name "*.c" -type f -exec sed -i '/MODULE_IMPORT_NS.*VFS_internal/d' {} \;
echo "✓ MODULE_IMPORT_NS eliminado de todos los archivos .c"

# 2. Fix sprintf
echo "[2/5] Arreglando sprintf..."
sed -i '1308s|sprintf(aic_fw_path, "%s/%s", aic_fw_path, "aic8800DC");|{ char temp_path[FW_PATH_MAX_LEN]; snprintf(temp_path, FW_PATH_MAX_LEN, "%s/%s", aic_fw_path, "aic8800DC"); strncpy(aic_fw_path, temp_path, FW_PATH_MAX_LEN - 1); aic_fw_path[FW_PATH_MAX_LEN - 1] = '"'"'\\0'"'"'; }|' \
    "$DRIVER_DIR/aic8800_fdrv/rwnx_platform.c"
echo "✓ sprintf corregido"

# 3. Comentar redefiniciones problemáticas
echo "[3/5] Desactivando redefiniciones..."
sed -i '88,93s|^#define|// #define|' "$DRIVER_DIR/aic8800_fdrv/rwnx_defs.h"
echo "✓ Redefiniciones desactivadas"

# 4. Añadir flags permisivos
echo "[4/5] Configurando flags de compilación..."

cat > "$DRIVER_DIR/aic8800_fdrv/Makefile.new" << 'MAKEFILE'
# Compatibility flags for kernel 6.14+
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
# Compatibility flags for kernel 6.14+
ccflags-y += -Wno-error
ccflags-y += -Wno-missing-prototypes
ccflags-y += -Wno-missing-declarations
ccflags-y += -w

MAKEFILE

cat "$DRIVER_DIR/aic_load_fw/Makefile" >> "$DRIVER_DIR/aic_load_fw/Makefile.new"
mv "$DRIVER_DIR/aic_load_fw/Makefile.new" "$DRIVER_DIR/aic_load_fw/Makefile"

echo "✓ Flags configurados"

# 5. Verificar que se eliminaron todas las referencias
echo "[5/5] Verificando cambios..."
if grep -r "MODULE_IMPORT_NS.*VFS_internal" "$DRIVER_DIR" 2>/dev/null; then
    echo "⚠ Aún quedan referencias a MODULE_IMPORT_NS"
    grep -rn "MODULE_IMPORT_NS.*VFS_internal" "$DRIVER_DIR"
    exit 1
else
    echo "✓ Todas las referencias eliminadas"
fi
echo ""

# Compilar
echo "=========================================="
echo "Iniciando compilación..."
echo "=========================================="
echo ""
cd "$DRIVER_DIR"
make clean >/dev/null 2>&1 || true

if make 2>&1 | tee /tmp/aic8800_build.log; then
    KO_COUNT=$(find . -name "*.ko" -type f | wc -l)
    
    echo ""
    echo "=========================================="
    if [ "$KO_COUNT" -ge 2 ]; then
        echo "  ✓ COMPILACIÓN EXITOSA - $KO_COUNT módulos"
        echo "=========================================="
        echo ""
        echo "Módulos kernel generados:"
        find . -name "*.ko" -type f -exec bash -c 'echo "  $(basename {}) - $(stat -c%s {} | numfmt --to=iec-i)B"' \;
        echo ""
        echo "Instrucciones de instalación:"
        echo "================================"
        echo "1. Instalar el driver:"
        echo "   cd ~/aic8800_linux_drvier/drivers/aic8800"
        echo "   sudo make install"
        echo ""
        echo "2. Cargar el módulo:"
        echo "   sudo modprobe aic8800_fdrv"
        echo ""
        echo "3. Verificar:"
        echo "   dmesg | tail -20"
        echo "   lsmod | grep aic8800"
    else
        echo "  ⚠ COMPILACIÓN INCOMPLETA - Solo $KO_COUNT módulos"
        echo "=========================================="
        echo ""
        find . -name "*.ko" -type f
    fi
else
    echo ""
    echo "=========================================="
    echo "  ✗ COMPILACIÓN FALLIDA"
    echo "=========================================="
    echo ""
    echo "Errores encontrados:"
    grep "error:" /tmp/aic8800_build.log | head -10
    echo ""
    echo "Ver log completo: /tmp/aic8800_build.log"
    exit 1
fi

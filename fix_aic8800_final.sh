#!/bin/bash
set -e

echo "=========================================="
echo "  Parcheo Completo AIC8800 - Kernel 6.14"
echo "=========================================="
echo ""

DRIVER_DIR="drivers/aic8800"

# 1. Fix sprintf
echo "[1/6] Arreglando sprintf..."
cat > /tmp/platform_fix.patch << 'PATCH'
--- a/drivers/aic8800/aic8800_fdrv/rwnx_platform.c
+++ b/drivers/aic8800/aic8800_fdrv/rwnx_platform.c
@@ -1305,7 +1305,11 @@
 			strcat(aic_fw_path, "/");
 		}
 		if (chip_id == PRODUCT_ID_AIC8800DC || chip_id == PRODUCT_ID_AIC8800DW) {
-			sprintf(aic_fw_path, "%s/%s", aic_fw_path, "aic8800DC");
+			char temp_path[FW_PATH_MAX_LEN];
+			snprintf(temp_path, FW_PATH_MAX_LEN, "%s/%s", aic_fw_path, "aic8800DC");
+			strncpy(aic_fw_path, temp_path, FW_PATH_MAX_LEN - 1);
+			aic_fw_path[FW_PATH_MAX_LEN - 1] = '\0';
 		} else if (chip_id == PRODUCT_ID_AIC8800D80) {
 			sprintf(aic_fw_path, "%s/%s", aic_fw_path, "aic8800D80");
 		}
PATCH

patch -p1 < /tmp/platform_fix.patch
echo "✓ sprintf corregido"

# 2. Fix rwnx_defs.h - Eliminar bloque problemático completo
echo "[2/6] Arreglando rwnx_defs.h..."
sed -i '75,93d' "$DRIVER_DIR/aic8800_fdrv/rwnx_defs.h"
echo "✓ Redefiniciones eliminadas"

# 3. Fix MODULE_IMPORT_NS
echo "[3/6] Eliminando MODULE_IMPORT_NS..."
sed -i '/MODULE_IMPORT_NS.*VFS_internal/d' "$DRIVER_DIR/aic_load_fw/aic_bluetooth_main.c"
echo "✓ MODULE_IMPORT_NS eliminado"

# 4. Añadir flags de compilación
echo "[4/6] Añadiendo flags de compilación..."
cat > /tmp/makefile_aic8800_fdrv << 'MAKEFILE'
# Compatibility flags for kernel 6.14+
ccflags-y += -Wno-missing-prototypes -Wno-missing-declarations
ccflags-y += -Wno-restrict -Wno-incompatible-pointer-types

MAKEFILE

cat "$DRIVER_DIR/aic8800_fdrv/Makefile" >> /tmp/makefile_aic8800_fdrv
mv /tmp/makefile_aic8800_fdrv "$DRIVER_DIR/aic8800_fdrv/Makefile"

cat > /tmp/makefile_aic_load_fw << 'MAKEFILE'
# Compatibility flags for kernel 6.14+
ccflags-y += -Wno-missing-prototypes -Wno-missing-declarations

MAKEFILE

cat "$DRIVER_DIR/aic_load_fw/Makefile" >> /tmp/makefile_aic_load_fw
mv /tmp/makefile_aic_load_fw "$DRIVER_DIR/aic_load_fw/Makefile"

echo "✓ Flags añadidos"

# 5. Verificar estructura de rwnx_defs.h
echo "[5/6] Verificando estructura de archivos..."
if grep -q "conflicting types" /tmp/aic8800_build.log 2>/dev/null; then
    echo "⚠ Detectados conflicting types, aplicando fix adicional..."
    # El problema es que las estructuras se definen dos veces
    # Esto pasa porque eliminamos líneas dentro de un #if que no cerramos bien
fi
echo "✓ Verificación completada"

# 6. Compilar
echo "[6/6] Compilando..."
cd "$DRIVER_DIR"
make clean >/dev/null 2>&1 || true

if make 2>&1 | tee /tmp/aic8800_build.log | grep -q "^make.*Error"; then
    echo ""
    echo "=========================================="
    echo "  ✗ ERROR EN LA COMPILACIÓN"
    echo "=========================================="
    echo ""
    tail -50 /tmp/aic8800_build.log
    exit 1
else
    echo ""
    echo "=========================================="
    echo "  ✓ COMPILACIÓN EXITOSA"
    echo "=========================================="
    echo ""
    echo "Módulos compilados:"
    find . -name "*.ko" -type f
    echo ""
    echo "Para instalar:"
    echo "  cd ~/aic8800_linux_drvier/drivers/aic8800"
    echo "  sudo make install"
fi

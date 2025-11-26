#!/bin/bash
set -e

echo "Arreglando cfg80211_cac_event en rwnx_radar.c..."

RADAR_FILE="drivers/aic8800/aic8800_fdrv/rwnx_radar.c"

# Reemplazar la línea 1502 que tiene GFP_KERNEL); por GFP_KERNEL, 0);
sed -i '1502s|GFP_KERNEL);|GFP_KERNEL, 0);|' "$RADAR_FILE"

echo "✓ API de cfg80211_cac_event actualizada"
echo ""

# Verificar el cambio
echo "Verificando cambio aplicado:"
sed -n '1498,1503p' "$RADAR_FILE"
echo ""

# Compilar
echo "=========================================="
echo "Compilando driver completo..."
echo "=========================================="
cd drivers/aic8800
make clean >/dev/null 2>&1 || true

if make 2>&1 | tee /tmp/aic8800_build.log; then
    KO_COUNT=$(find . -name "*.ko" -type f | wc -l)
    
    echo ""
    echo "=========================================="
    if [ "$KO_COUNT" -ge 2 ]; then
        echo "  ✓✓✓ ÉXITO - DRIVER COMPILADO ✓✓✓"
        echo "=========================================="
        echo ""
        echo "Módulos kernel generados:"
        for ko in $(find . -name "*.ko" -type f); do
            SIZE=$(stat -c%s "$ko" | numfmt --to=iec-i)
            echo "  • $(basename $ko) - ${SIZE}B"
        done
        echo ""
        echo "=========================================="
        echo "INSTALACIÓN DEL DRIVER"
        echo "=========================================="
        echo ""
        echo "Paso 1: Instalar los módulos"
        echo "  sudo make install"
        echo ""
        echo "Paso 2: Cargar el driver"
        echo "  sudo modprobe aic8800_fdrv"
        echo ""
        echo "Paso 3: Verificar que funciona"
        echo "  dmesg | grep -i aic8800"
        echo "  lsmod | grep aic8800"
        echo "  ip link show"
        echo ""
        echo "Paso 4: Ver interfaces WiFi"
        echo "  iwconfig"
        echo ""
    else
        echo "  ⚠ COMPILACIÓN INCOMPLETA"
        echo "=========================================="
        echo "Solo se generaron $KO_COUNT módulos"
        find . -name "*.ko" -type f
    fi
else
    echo ""
    echo "=========================================="
    echo "  ✗ ERROR EN COMPILACIÓN"
    echo "=========================================="
    echo ""
    echo "Últimos errores:"
    grep "error:" /tmp/aic8800_build.log | tail -10
    exit 1
fi

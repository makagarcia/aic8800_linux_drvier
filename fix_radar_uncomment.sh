#!/bin/bash
set -e

echo "Descomentando cfg80211_cac_event en rwnx_radar.c..."

RADAR_FILE="drivers/aic8800/aic8800_fdrv/rwnx_radar.c"

# Descomentar la línea 1398 (línea 19 en el contexto)
sed -i '1398s|//cfg80211_cac_event(radar->cac_vif->ndev,|cfg80211_cac_event(radar->cac_vif->ndev,|' "$RADAR_FILE"

echo "✓ cfg80211_cac_event descomentado"
echo ""

# Verificar el cambio
echo "Verificando cambios:"
sed -n '1395,1410p' "$RADAR_FILE"
echo ""

# Compilar
echo "=========================================="
echo "Compilando driver AIC8800..."
echo "=========================================="
cd drivers/aic8800
make clean >/dev/null 2>&1 || true

if make 2>&1 | tee /tmp/aic8800_build.log; then
    KO_COUNT=$(find . -name "*.ko" -type f | wc -l)
    
    echo ""
    echo "=========================================="
    if [ "$KO_COUNT" -ge 2 ]; then
        echo "  ✓✓✓ COMPILACIÓN EXITOSA ✓✓✓"
        echo "=========================================="
        echo ""
        echo "Módulos kernel compilados:"
        for ko in $(find . -name "*.ko" -type f | sort); do
            SIZE=$(stat -c%s "$ko" | numfmt --to=iec-i)
            echo "  ✓ $(basename $ko) - ${SIZE}B"
        done
        echo ""
        echo "=========================================="
        echo "INSTALACIÓN Y USO"
        echo "=========================================="
        echo ""
        echo "1. Instalar el driver:"
        echo "   cd ~/aic8800_linux_drvier/drivers/aic8800"
        echo "   sudo make install"
        echo ""
        echo "2. Cargar el módulo:"
        echo "   sudo modprobe aic8800_fdrv"
        echo ""
        echo "3. Verificar carga:"
        echo "   lsmod | grep aic8800"
        echo "   dmesg | tail -30"
        echo ""
        echo "4. Ver interface WiFi:"
        echo "   ip link show"
        echo "   iwconfig"
        echo ""
        echo "¡Driver listo para usar!"
        echo ""
    else
        echo "  ⚠ COMPILACIÓN INCOMPLETA"
        echo "=========================================="
        echo "Solo $KO_COUNT módulos generados"
        find . -name "*.ko" -type f
        exit 1
    fi
else
    echo ""
    echo "=========================================="
    echo "  ✗ ERROR EN COMPILACIÓN"
    echo "=========================================="
    echo ""
    tail -20 /tmp/aic8800_build.log
    exit 1
fi

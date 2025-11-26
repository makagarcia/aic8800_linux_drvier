#!/bin/bash
set -e

echo "Arreglando API de cfg80211_cac_event en rwnx_radar.c..."

RADAR_FILE="drivers/aic8800/aic8800_fdrv/rwnx_radar.c"

# Ver las líneas problemáticas primero
echo "Líneas a modificar:"
sed -n '1395,1405p' "$RADAR_FILE"
echo ""
sed -n '1495,1502p' "$RADAR_FILE"
echo ""

# Fix línea 1402 - Añadir punto y coma faltante antes del paréntesis
sed -i '1402s|NL80211_RADAR_CAC_FINISHED, GFP_KERNEL);|NL80211_RADAR_CAC_FINISHED, GFP_KERNEL, 0);|' "$RADAR_FILE"

# Fix línea 1498-1500 - Añadir parámetro faltante (wdev)
sed -i '1498,1500s|cfg80211_cac_event(radar->cac_vif->ndev,\n.*&radar->cac_vif->rwnx_hw->phy.chandef,\n.*NL80211_RADAR_CAC_ABORTED, GFP_KERNEL);|cfg80211_cac_event(radar->cac_vif->ndev, \&radar->cac_vif->rwnx_hw->phy.chandef, NL80211_RADAR_CAC_ABORTED, GFP_KERNEL, 0);|' "$RADAR_FILE"

echo "✓ Modificaciones aplicadas"
echo ""

# Compilar
echo "Compilando..."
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
        echo "Módulos compilados:"
        find . -name "*.ko" -type f -exec ls -lh {} \;
        echo ""
        echo "SIGUIENTE PASO - INSTALACIÓN:"
        echo "=============================="
        echo "sudo make install"
        echo "sudo modprobe aic8800_fdrv"
        echo "dmesg | tail -30"
    else
        echo "  ⚠ Solo $KO_COUNT módulos compilados"
        echo "=========================================="
    fi
else
    echo "Error en compilación. Últimas líneas:"
    tail -20 /tmp/aic8800_build.log
    exit 1
fi

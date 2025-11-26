# Changelog

Todos los cambios notables en este proyecto serán documentados en este archivo.

## [1.0.0] - 2024-11-27

### Añadido
- Script de parcheo automático para kernel 6.14+ (`fix_aic8800_kernel_6.14_v2.sh`)
- Documentación completa en README.md
- Guía de instalación detallada en INSTALL.md
- Sistema de backup automático antes de aplicar parches

### Corregido
- Fix para sprintf overlapping buffers en `rwnx_platform.c`
- Eliminadas redefiniciones de macros en `rwnx_defs.h`
- Eliminado MODULE_IMPORT_NS obsoleto en `aic_bluetooth_main.c`
- Añadidos flags de compilación para suprimir warnings en kernel 6.14+

### Probado
- Linux Kernel 6.14.0-36-generic
- Ubuntu 24.04 LTS
- GCC 13.3.0
- Adaptador UGreen CM762 USB WiFi

## [0.9.0] - Original

### Inicial
- Versión original del driver AIC8800
- Soporte para kernels < 6.0

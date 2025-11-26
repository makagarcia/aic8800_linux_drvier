# Driver AIC8800 para Linux Kernel 6.14+

Driver WiFi USB para adaptadores basados en chipset AIC8800 (como UGreen CM762), compatible con kernels Linux 6.14 y superiores.

## 🚀 Características

- ✅ Compatible con Linux Kernel 6.14+
- ✅ Soporte para Ubuntu 24.04 LTS
- ✅ Chipsets soportados: AIC8800DC, AIC8800DW
- ✅ Script de instalación automática
- ✅ Parches aplicados para compatibilidad moderna

## 📋 Requisitos del Sistema

- Linux Kernel 6.14 o superior
- Headers del kernel instalados
- GCC 13.x
- Make

### Instalación de dependencias (Ubuntu/Debian)
```bash
sudo apt update
sudo apt install -y build-essential linux-headers-$(uname -r) git
```

## 🔧 Instalación Rápida

### Método 1: Con parches automáticos (Recomendado para Kernel 6.14+)
```bash
# 1. Clonar el repositorio
git clone https://github.com/TU_USUARIO/aic8800_linux_driver.git
cd aic8800_linux_driver

# 2. Aplicar parches para kernel 6.14+
chmod +x fix_aic8800_kernel_6.14_v2.sh
./fix_aic8800_kernel_6.14_v2.sh

# 3. Instalar el driver
cd drivers/aic8800
sudo make install

# 4. Cargar el módulo
sudo modprobe aic8800_fdrv
```

### Método 2: Compilación manual (Kernels < 6.14)
```bash
# 1. Clonar el repositorio
git clone https://github.com/TU_USUARIO/aic8800_linux_driver.git
cd aic8800_linux_driver

# 2. Compilar
cd drivers/aic8800
make

# 3. Instalar
sudo make install

# 4. Cargar el módulo
sudo modprobe aic8800_fdrv
```

## 🔍 Verificación
```bash
# Verificar que el módulo está cargado
lsmod | grep aic8800

# Ver información del dispositivo
dmesg | grep aic8800

# Verificar interfaz de red
ip link show
```

## 🐛 Solución de Problemas

### El driver no compila

1. **Verificar versión del kernel:**
```bash
   uname -r
```
   Si es 6.14+, asegúrate de ejecutar el script de parches.

2. **Verificar headers del kernel:**
```bash
   ls /lib/modules/$(uname -r)/build
```
   Si no existe, instala: `sudo apt install linux-headers-$(uname -r)`

3. **Limpiar compilación anterior:**
```bash
   cd drivers/aic8800
   make clean
   make
```

### El dispositivo no se detecta
```bash
# Verificar que el dispositivo está conectado
lsusb | grep -i aic

# Recargar el módulo
sudo modprobe -r aic8800_fdrv
sudo modprobe aic8800_fdrv

# Ver logs del kernel
dmesg | tail -50
```

### Restaurar backup después de aplicar parches
```bash
# Listar backups disponibles
ls -ld backup_*

# Restaurar (reemplaza YYYYMMDD_HHMMSS con tu backup)
rm -rf drivers/aic8800
cp -r backup_YYYYMMDD_HHMMSS/aic8800 drivers/
```

## 📝 Detalles Técnicos

### Parches Aplicados para Kernel 6.14+

El script `fix_aic8800_kernel_6.14_v2.sh` aplica los siguientes parches:

1. **Fix sprintf overlapping buffers** (`rwnx_platform.c:1308`)
   - Problema: Undefined behavior por lectura/escritura simultánea
   - Solución: Uso de buffer temporal con `snprintf` + `strncpy`

2. **Fix macro redefinitions** (`rwnx_defs.h:88-93`)
   - Problema: Redefinición de macros IEEE80211_HE_PHY_CAP*
   - Solución: Eliminación de redefiniciones innecesarias

3. **Fix MODULE_IMPORT_NS** (`aic_bluetooth_main.c`)
   - Problema: Namespace VFS no disponible en kernel 6.14
   - Solución: Eliminación de import obsoleto

4. **Compiler flags**
   - Añadidos: `-Wno-missing-prototypes`, `-Wno-restrict`

### Estructura del Proyecto
```
aic8800_linux_driver/
├── drivers/aic8800/
│   ├── aic8800_fdrv/          # Módulo principal del driver
│   ├── aic_load_fw/            # Cargador de firmware
│   └── Makefile
├── fw/                         # Archivos de firmware
├── fix_aic8800_kernel_6.14_v2.sh  # Script de parches
├── install_setup.sh            # Script de instalación
├── uninstall_setup.sh          # Script de desinstalación
└── README.md
```

## 🔄 Desinstalación
```bash
cd drivers/aic8800
sudo make uninstall

# O usar el script proporcionado
./uninstall_setup.sh
```

## 🤝 Contribuir

Las contribuciones son bienvenidas. Por favor:

1. Fork el proyecto
2. Crea una rama para tu feature (`git checkout -b feature/AmazingFeature`)
3. Commit tus cambios (`git commit -m 'Add some AmazingFeature'`)
4. Push a la rama (`git push origin feature/AmazingFeature`)
5. Abre un Pull Request

## 📜 Licencia

Este proyecto mantiene la licencia original del driver AIC8800.

## ⚠️ Disclaimer

Este driver es proporcionado "como está" sin garantía de ningún tipo. Usa bajo tu propio riesgo.

## 📧 Soporte

- **Issues**: Reporta problemas en [GitHub Issues](https://github.com/TU_USUARIO/aic8800_linux_driver/issues)
- **Kernel Version**: Linux 6.14.0-36-generic (probado)
- **Distribución**: Ubuntu 24.04 LTS (probado)

## 🙏 Créditos

- Driver original: AIC8800 manufacturer
- Parches para kernel 6.14+: [Tu nombre]
- Adaptador probado: UGreen CM762 USB WiFi

---

**Nota**: Si este driver te fue útil, considera dejar una ⭐ en el repositorio.

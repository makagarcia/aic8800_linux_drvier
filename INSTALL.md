# Guía de Instalación Detallada

## Tabla de Contenidos

1. [Requisitos Previos](#requisitos-previos)
2. [Instalación Paso a Paso](#instalación-paso-a-paso)
3. [Configuración Post-Instalación](#configuración-post-instalación)
4. [Verificación](#verificación)
5. [Troubleshooting](#troubleshooting)

## Requisitos Previos

### 1. Verificar versión del kernel
```bash
uname -r
```

**Salida esperada:** `6.14.0-36-generic` o superior

### 2. Instalar dependencias
```bash
sudo apt update
sudo apt install -y \
    build-essential \
    linux-headers-$(uname -r) \
    git \
    dkms
```

### 3. Verificar que el adaptador está conectado
```bash
lsusb
```

Busca una línea similar a:
```
Bus 001 Device 005: ID XXXX:XXXX AIC8800
```

## Instalación Paso a Paso

### Para Kernel 6.14+ (Método Recomendado)

#### Paso 1: Clonar el repositorio
```bash
cd ~
git clone https://github.com/TU_USUARIO/aic8800_linux_driver.git
cd aic8800_linux_driver
```

#### Paso 2: Hacer ejecutable el script de parches
```bash
chmod +x fix_aic8800_kernel_6.14_v2.sh
```

#### Paso 3: Aplicar parches
```bash
./fix_aic8800_kernel_6.14_v2.sh
```

**Salida esperada:**
```
===========================================
  Parcheo AIC8800 para Kernel 6.14 v2
===========================================

[1/5] Creando backup...
✓ Backup creado

[2/5] Arreglando sprintf...
✓ sprintf corregido

[3/5] Arreglando redefiniciones...
✓ Redefiniciones eliminadas

[4/5] Configurando flags...
✓ Flags añadidos

[5/5] Arreglando MODULE_IMPORT_NS...
✓ MODULE_IMPORT_NS eliminado

[6/6] Compilando...
✓ COMPILACIÓN EXITOSA
```

#### Paso 4: Instalar el driver
```bash
cd drivers/aic8800
sudo make install
```

#### Paso 5: Cargar el módulo
```bash
sudo modprobe aic8800_fdrv
```

### Para Kernels < 6.14 (Método Estándar)
```bash
cd ~/aic8800_linux_driver/drivers/aic8800
make
sudo make install
sudo modprobe aic8800_fdrv
```

## Configuración Post-Instalación

### 1. Cargar automáticamente al inicio
```bash
echo "aic8800_fdrv" | sudo tee -a /etc/modules
```

### 2. Blacklist drivers conflictivos (si es necesario)
```bash
sudo bash -c 'cat >> /etc/modprobe.d/blacklist-aic8800-conflicts.conf << EOL
# Blacklist drivers que pueden conflictuar con aic8800
blacklist rtl8xxxu
blacklist r8188eu
EOL'
```

### 3. Actualizar initramfs
```bash
sudo update-initramfs -u
```

## Verificación

### 1. Verificar módulo cargado
```bash
lsmod | grep aic8800
```

**Salida esperada:**
```
aic8800_fdrv          500000  0
```

### 2. Verificar interfaz de red
```bash
ip link show
```

Busca una interfaz tipo `wlan0` o similar.

### 3. Verificar en NetworkManager
```bash
nmcli device status
```

### 4. Ver logs del driver
```bash
dmesg | grep -i aic8800 | tail -20
```

## Troubleshooting

### Problema: "Module not found"

**Solución:**
```bash
sudo depmod -a
sudo modprobe aic8800_fdrv
```

### Problema: Errores de compilación

**Solución 1 - Limpiar y recompilar:**
```bash
cd drivers/aic8800
make clean
make
sudo make install
```

**Solución 2 - Reinstalar headers:**
```bash
sudo apt install --reinstall linux-headers-$(uname -r)
```

### Problema: El dispositivo no aparece

**Solución:**
```bash
# Descargar y recargar
sudo modprobe -r aic8800_fdrv
sudo modprobe aic8800_fdrv

# Verificar dmesg
dmesg | tail -50
```

### Problema: Conflictos con otros drivers
```bash
# Listar drivers cargados
lsmod | grep -E "rtl|8188|wlan"

# Descargar drivers conflictivos
sudo modprobe -r rtl8xxxu
sudo modprobe -r r8188eu

# Recargar aic8800
sudo modprobe aic8800_fdrv
```

## Comandos Útiles
```bash
# Ver información del módulo
modinfo aic8800_fdrv

# Ver parámetros del módulo
systool -v -m aic8800_fdrv

# Recargar módulo
sudo modprobe -r aic8800_fdrv && sudo modprobe aic8800_fdrv

# Ver estadísticas de la interfaz
ifconfig wlan0

# Escanear redes disponibles
sudo iwlist wlan0 scan
```

## Desinstalación
```bash
cd ~/aic8800_linux_driver/drivers/aic8800
sudo make uninstall
sudo modprobe -r aic8800_fdrv
```

Para desinstalar completamente:
```bash
cd ~/aic8800_linux_driver
./uninstall_setup.sh
sudo rm /etc/modules.d/*aic8800*
sudo update-initramfs -u
```

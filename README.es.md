# omarchy-g3-power

🇬🇧 [Read in English](README.md)

Modo de energía, ventiladores y temperaturas de la laptop **Dell G3 3500** en la
barra de [Omarchy](https://omarchy.org/).

![El panel abierto en la barra de Omarchy](screenshots/panel.png)

En la barra aparece un icono de velocímetro que muestra el modo de energía
actual. Al hacer clic se abre un panel con:

- **Temperatura de la CPU y de la GPU**, que se actualiza cada 3 segundos
  mientras el panel está abierto.
- **Modo de energía:** cambiar entre *Balanced* (equilibrado) y *Performance*
  (rendimiento).
- **Ventiladores:** un deslizador de *Auto* (automático) a 100 %, y la velocidad
  actual en RPM. Los dos ventiladores se mueven juntos.

## Por qué lo hice

Mi laptop se pone ruidosa y caliente, y en Linux no hay una forma fácil de
controlar sus ventiladores. Encontré qué ajuste escucha el firmware de Dell e
hice un panel pequeño para no tener que escribir comandos cada vez.

## Requisitos

- Una **Dell G3 3500** con Omarchy.
- Un kernel de Linux cuyo driver `alienware_wmi` tenga `fan1_boost` y
  `fan2_boost`. Compruébalo con:

  ```bash
  grep -l alienware_wmi /sys/class/hwmon/*/name
  ```

  Si muestra una ruta, busca `fan1_boost` en esa misma carpeta.
- Opcional: `nvidia-smi` (driver de NVIDIA) para la temperatura de la GPU. Sin
  él, la GPU muestra «—».

## Instalación

1. Instala el plugin:

   ```bash
   omarchy plugin add https://github.com/rinku64/omarchy-g3-power.git --enable --yes
   ```

2. Da permiso a tu usuario para cambiar los ventiladores. Esto necesita root,
   así que un plugin no puede hacerlo por ti. Lee antes la regla, son tres
   líneas:

   ```bash
   cat ~/.config/omarchy/plugins/rinku.g3-power/70-g3-fans.rules
   ```

   Después instálala:

   ```bash
   sudo install -m644 -o root -g root ~/.config/omarchy/plugins/rinku.g3-power/70-g3-fans.rules /etc/udev/rules.d/
   sudo udevadm control --reload && sudo udevadm trigger --action=add --subsystem-match=hwmon
   ```

   O simplemente reinicia el equipo. Si el panel dice que falta la regla de los
   ventiladores, es que la regla todavía no está activa.

3. Pon el icono donde quieras:

   ```bash
   omarchy bar move rinku.g3-power --section right
   ```

Para quitarlo: `omarchy plugin remove rinku.g3-power` y, si quieres,
`sudo rm /etc/udev/rules.d/70-g3-fans.rules`.

## Cómo funciona

- **Modo de energía:** el panel usa el propio comando de Omarchy,
  `omarchy-powerprofiles-set`, el mismo que usarías en la terminal.
- **Ventiladores y temperaturas:** `g3-power` (un script corto de Bash) lee las
  temperaturas y la velocidad de los ventiladores y escribe una línea en JSON.
  Con `fan N` cambia la velocidad.

Puedes usarlo a mano:

```bash
./g3-power
# {"boost":0,"rpm":0,"cpu":56,"gpu":54}

./g3-power fan 50   # los dos ventiladores a más o menos 50 %
./g3-power fan 0    # volver a automático
```

`-1` significa que no se pudo leer ese dato.

## Límites conocidos

- **En modo Performance el firmware ignora el ajuste de los ventiladores** y los
  pone a toda velocidad. El panel lo avisa y deja el deslizador fijo en 100 %.
- **El ajuste de los ventiladores se borra al reiniciar** (vuelve a automático).
  Es a propósito: no se guarda nada.
- Solo está probado en mi propia Dell G3 3500.

## Seguridad

- **Sin root mientras funciona.** Todo corre con tu usuario. Root solo se usa
  una vez, por ti, para copiar la regla de udev.
- **Permiso muy concreto.** La regla de udev solo afecta al dispositivo
  `alienware_wmi` y solo cambia los dos archivos de los ventiladores
  (`fan1_boost`, `fan2_boost`), para que el grupo `wheel` pueda escribirlos.
  Nada más del sistema cambia.
- **Se revisa lo que entra.** El script solo acepta un número entero del 0 al
  100 para los ventiladores; cualquier otra cosa la rechaza. El panel también
  revisa lo que devuelve el script (solo números, dentro de rangos seguros)
  antes de mostrarlo.
- **Sin internet y sin shell.** No se descarga ni se envía nada. Los comandos se
  lanzan con argumentos fijos, nunca a través de una shell.
- **Ejecutas mi código.** Como cualquier plugin de Omarchy, corre dentro de tu
  sesión con los permisos de tu usuario. Lee los archivos antes de instalarlo.

Para avisar de un fallo de seguridad, mira [SECURITY.md](SECURITY.md) (en
inglés).

## Compatibilidad

Probado en una Dell G3 3500 (Intel i7-10750H + NVIDIA RTX 2060) con Omarchy.
Otras laptops Dell o Alienware con el mismo ajuste `alienware_wmi` podrían
funcionar, pero no las he probado.

Sin relación con Dell.

## Licencia

[MIT](LICENSE)

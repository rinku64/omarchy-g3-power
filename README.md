# omarchy-g3-power

🇪🇸 [Leer en español](README.es.md)

Power profile, fans and temperatures of the **Dell G3 3500** laptop in the
[Omarchy](https://omarchy.org/) bar.

![The panel open in the Omarchy bar](screenshots/panel.png)

A gauge icon sits in the bar and shows the current power profile. Click it and
a panel opens with:

- **CPU and GPU temperature**, updated every 3 seconds while the panel is open.
- **Power profile:** switch between *Balanced* and *Performance*.
- **Fans:** a slider from *Auto* to 100 %, and the current fan speed in RPM.
  Both fans move together.

## Why I made it

My laptop gets loud and hot, and Linux has no easy way to control its fans.
I found which setting the Dell firmware listens to, and made a small panel so I
don't have to type commands every time.

## Requirements

- A **Dell G3 3500** with Omarchy.
- A Linux kernel whose `alienware_wmi` driver exposes `fan1_boost` and
  `fan2_boost`. Check it with:

  ```bash
  grep -l alienware_wmi /sys/class/hwmon/*/name
  ```

  If it prints a path, look for `fan1_boost` in that same folder.
- Optional: `nvidia-smi` (NVIDIA driver) for the GPU temperature. Without it,
  the GPU shows "—".

## Install

1. Install the plugin:

   ```bash
   omarchy plugin add https://github.com/rinku64/omarchy-g3-power.git --enable --yes
   ```

2. Allow your user to set the fan speed. This needs root, so a plugin can't do
   it for you. Read the rule first, it's three lines:

   ```bash
   cat ~/.config/omarchy/plugins/rinku.g3-power/70-g3-fans.rules
   ```

   Then install it:

   ```bash
   sudo install -m644 -o root -g root ~/.config/omarchy/plugins/rinku.g3-power/70-g3-fans.rules /etc/udev/rules.d/
   sudo udevadm control --reload && sudo udevadm trigger --action=add --subsystem-match=hwmon
   ```

   Or simply restart the computer. If the panel says the fan rule is missing,
   the rule isn't active yet.

3. Move the icon wherever you like:

   ```bash
   omarchy bar move rinku.g3-power --section right
   ```

Remove it with `omarchy plugin remove rinku.g3-power` and, if you want,
`sudo rm /etc/udev/rules.d/70-g3-fans.rules`.

## How it works

- **Power profile:** the panel runs Omarchy's own command,
  `omarchy-powerprofiles-set`, the same one you would use in the terminal.
- **Fans and temperatures:** `g3-power` (a short Bash script) reads the
  temperatures and fan speed and prints one line of JSON. With `fan N` it
  writes the fan boost.

You can run it by hand:

```bash
./g3-power
# {"boost":0,"rpm":0,"cpu":56,"gpu":54}

./g3-power fan 50   # both fans at about 50 %
./g3-power fan 0    # back to automatic
```

`-1` means a value could not be read.

## Known limits

- **In Performance mode the firmware ignores the fan setting** and runs the
  fans at full speed. The panel shows this and locks the slider at 100 %.
- **The fan setting resets when you restart the computer** (back to automatic).
  This is on purpose: nothing is saved.
- It was only tested on my own Dell G3 3500.

## Security

- **No root at runtime.** Everything runs as your user. Root is only used once,
  by you, to copy the udev rule.
- **Narrow permission.** The udev rule only matches the `alienware_wmi` device
  and only changes the two fan files (`fan1_boost`, `fan2_boost`), so the
  `wheel` group can write them. Nothing else on the system changes.
- **Input is checked.** The script only accepts a whole number from 0 to 100
  for the fans; anything else is rejected. The widget also checks the script's
  output (numbers only, within safe ranges) before showing it.
- **No network, no shell.** Nothing is downloaded or sent anywhere. Commands
  are started with fixed argument lists, never through a shell.
- **You run my code.** Like any Omarchy plugin, it runs inside your session
  with your user's permissions. Read the files before installing.

To report a vulnerability, see [SECURITY.md](SECURITY.md).

## Compatibility

Tested on a Dell G3 3500 (Intel i7-10750H + NVIDIA RTX 2060) with Omarchy.
Other Dell or Alienware laptops with the same `alienware_wmi` fan boost might
work, but I haven't tried them.

Not affiliated with Dell.

## License

[MIT](LICENSE)

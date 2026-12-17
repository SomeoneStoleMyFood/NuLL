# NuLL Linux

Arch-based Linux distribution without slop — featuring a Material 3 Expressive graphical installer (`PySide6` + `QtQuick` on `cage`), `linux-null` modified CachyOS kernel, `opendoas` + `sudo` shim, `nftables` default-drop firewall, custom Plymouth boot splash, and `null` CLI.

## Build ISO Yourself (One-Line Command)

Requires Arch Linux (or Arch-based distro):

```bash
sudo pacman -S --needed --noconfirm git archiso && git clone https://github.com/SomeoneStoleMyFood/NuLL.git && mkdir -p NuLL/out && sudo mkarchiso -v -w /tmp/archiso-null-work -o NuLL/out NuLL
```

The built ISO will be saved in `NuLL/out/`.

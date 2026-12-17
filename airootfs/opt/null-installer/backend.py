import json
import os
import re
import shutil
import subprocess
import threading
import time
import urllib.request
from pathlib import Path
from PySide6.QtCore import QObject, Signal, Slot


class InstallerBackend(QObject):
    """Provides system discovery, install planning, and real Arch/NuLL installation."""

    timezonesReady = Signal("QVariantList")
    networksReady = Signal("QVariantList")
    disksReady = Signal("QVariantList")
    catsReady = Signal("QVariantList")

    installProgress = Signal(int, int, int, str, str)
    installLog = Signal(str)
    installError = Signal(str)
    installDone = Signal()

    @Slot("QVariantMap", result="QVariantMap")
    def buildInstallPlan(self, config):
        """Compute the minimal, slop-free package and systemd service plan for the target system."""
        kernel = config.get("kernel", "linux")
        fs = config.get("filesystem", "btrfs")
        bootloader = config.get("bootloader", "systemd-boot")
        desktop = config.get("desktop", "Pure TTY")
        aur = config.get("aurHelper", "paru")
        stack_dev = bool(config.get("stackDev", False))
        stack_gaming = bool(config.get("stackGaming", False))
        compile_src = bool(config.get("compileFromSource", False))
        boot_splash = bool(config.get("bootSplash", True))
        extra = str(config.get("extraPackages", "")).split()

        packages = [
            "base",
            kernel,
            "linux-firmware",
            "amd-ucode",
            "intel-ucode",
            "networkmanager",
            "nftables",
            "bluez",
            "bluez-utils",
            "kbd",
            "opendoas",
        ]
        if boot_splash:
            packages.append("plymouth")

        if fs == "btrfs":
            packages.append("btrfs-progs")
        elif fs == "xfs":
            packages.append("xfsprogs")
        else:
            packages.append("e2fsprogs")
        packages.append("dosfstools")

        if bootloader == "GRUB":
            packages.extend(["grub", "efibootmgr"])
        else:
            packages.append("efibootmgr")

        services = [
            "NetworkManager.service",
            "bluetooth.service",
            "nftables.service",
            "systemd-timesyncd.service",
        ]

        de_map = {
            "Hyprland": ["hyprland", "kitty", "waybar", "wofi", "xdg-desktop-portal-hyprland"],
            "Niri": ["niri", "foot", "waybar", "fuzzel", "xdg-desktop-portal-gtk"],
            "Sway": ["sway", "foot", "waybar", "wofi", "xdg-desktop-portal-wlr"],
            "KDE Plasma": ["plasma-meta", "konsole", "dolphin", "sddm"],
            "GNOME": ["gnome-shell", "gnome-terminal", "nautilus", "gdm"],
            "XFCE": ["xfce4", "lightdm", "lightdm-gtk-greeter"],
        }
        if desktop in de_map:
            packages.extend(de_map[desktop])
            if desktop == "KDE Plasma":
                services.append("sddm.service")
            elif desktop == "GNOME":
                services.append("gdm.service")
            elif desktop == "XFCE":
                services.append("lightdm.service")

        if stack_dev or compile_src:
            for p in ["git", "base-devel", "devtools"]:
                if p not in packages:
                    packages.append(p)
        if stack_dev:
            for p in ["neovim", "docker"]:
                if p not in packages:
                    packages.append(p)
            services.append("docker.service")
        if stack_gaming:
            packages.extend(["pipewire", "pipewire-pulse", "wireplumber", "mesa", "vulkan-icd-loader"])

        for pkg in extra:
            if pkg and pkg not in packages:
                packages.append(pkg)

        return {
            "packages": packages,
            "services": services,
            "aurHelper": aur,
            "compileFromSource": compile_src,
            "packageCount": len(packages),
        }

    @Slot()
    def loadAllAsync(self):
        threading.Thread(target=self._fetch_timezones, daemon=True).start()
        threading.Thread(target=self._fetch_networks, daemon=True).start()
        threading.Thread(target=self._fetch_disks, daemon=True).start()

    @Slot()
    def rescanNetworksAsync(self):
        threading.Thread(target=self._fetch_networks, daemon=True).start()

    @Slot()
    def fetchCatsAsync(self):
        threading.Thread(target=self._fetch_cats, daemon=True).start()

    @Slot("QVariantMap", "QVariantMap")
    def startInstallAsync(self, config, plan):
        threading.Thread(
            target=self._run_install,
            args=(dict(config), dict(plan)),
            daemon=True,
        ).start()

    @Slot(str)
    def powerAction(self, mode):
        is_live = os.geteuid() == 0 and Path("/run/archiso").exists()
        if not is_live:
            return
        cmd = ["systemctl", "reboot"] if mode == "reboot" else ["systemctl", "poweroff"]
        subprocess.Popen(cmd)

    def _run_install(self, config, plan):
        packages = list(plan.get("packages") or ["base", "linux"])
        services = list(plan.get("services") or ["NetworkManager.service"])
        total = max(1, len(packages))
        is_live = os.geteuid() == 0 and (Path("/run/archiso").exists() or os.environ.get("NULL_REAL_INSTALL") == "1")

        if not is_live:
            self.installLog.emit(":: [Preview Mode] Host disk untouched; simulating installation...")
            for idx, pkg in enumerate(packages):
                for pct in (15, 45, 75, 100):
                    self.installProgress.emit(idx, total, pct, pkg, f"{pkg}...")
                    time.sleep(0.06)
                self.installLog.emit(f"[{idx + 1}/{total}] installed {pkg}")
            for svc in services:
                self.installLog.emit(f":: systemctl enable {svc}")
                time.sleep(0.05)
            self.installProgress.emit(total, total, 100, "complete", "NuLL installation finished!")
            self.installDone.emit()
            return

        try:
            disk = config.get("targetDisk", "/dev/nvme0n1")
            fs = config.get("filesystem", "btrfs")
            tz = config.get("timezone", "UTC")
            locale = config.get("locale", "en_US.UTF-8")
            hostname = config.get("hostname", "null-pc") or "null-pc"
            username = config.get("username", "user") or "user"
            password = config.get("password", "") or "null"
            kernel = config.get("kernel", "linux")
            bootloader = config.get("bootloader", "systemd-boot")
            boot_splash = bool(config.get("bootSplash", True))
            swap_gb = int(config.get("swapSizeGb", 0))

            part_prefix = f"{disk}p" if re.search(r"\d$", disk) else disk
            efi_part = f"{part_prefix}1"
            root_part = f"{part_prefix}2"

            if not Path(disk).exists():
                raise RuntimeError(f"Disk {disk} not found (attach a virtual disk in QEMU)")

            self.installProgress.emit(0, total, 10, "disk", f"partitioning {disk}...")
            self.installLog.emit(f":: Partitioning {disk} (GPT: EFI + {fs})...")
            subprocess.run(["umount", "-R", "/mnt"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            self._exec(["sgdisk", "--zap-all", disk])
            subprocess.run(["wipefs", "-af", disk], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            self._exec(["parted", "-s", disk, "mklabel", "gpt"])
            self._exec(["parted", "-s", disk, "mkpart", "EFI", "fat32", "1MiB", "513MiB"])
            self._exec(["parted", "-s", disk, "set", "1", "esp", "on"])
            self._exec(["parted", "-s", disk, "mkpart", "ROOT", fs, "513MiB", "100%"])
            subprocess.run(["partprobe", disk], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            subprocess.run(["udevadm", "settle"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            time.sleep(0.5)

            self._exec(["mkfs.fat", "-F32", efi_part])
            if fs == "btrfs":
                self._exec(["mkfs.btrfs", "-f", root_part])
            elif fs == "xfs":
                self._exec(["mkfs.xfs", "-f", root_part])
            else:
                self._exec(["mkfs.ext4", "-F", root_part])

            self._exec(["mount", root_part, "/mnt"])
            Path("/mnt/boot").mkdir(parents=True, exist_ok=True)
            self._exec(["mount", efi_part, "/mnt/boot"])

            self.installLog.emit(f":: Running pacstrap ({total} packages)...")
            if kernel == "linux-cachyos":
                chk = subprocess.run(["pacman", "-Si", "linux-cachyos"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                if chk.returncode != 0:
                    self.installLog.emit(":: Note: linux-cachyos repo not configured on ISO; using linux")
                    packages = ["linux" if p == "linux-cachyos" else p for p in packages]
                    kernel = "linux"

            proc = subprocess.Popen(
                ["pacstrap", "-K", "/mnt"] + packages,
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
            )
            step = 0
            for line in proc.stdout:
                line = line.rstrip()
                if line:
                    self.installLog.emit(line)
                    if "установка " in line or "installing " in line.lower():
                        step = min(total - 1, step + 1)
                        pkg_name = packages[step] if step < len(packages) else "packages"
                        self.installProgress.emit(step, total, 60, pkg_name, f"{pkg_name}...")
            ret = proc.wait()
            if ret != 0:
                raise RuntimeError(f"pacstrap exited with code {ret}")

            self.installProgress.emit(total - 1, total, 80, "system", "configuring NuLL...")
            fstab = subprocess.check_output(["genfstab", "-U", "/mnt"], text=True)
            Path("/mnt/etc/fstab").write_text(fstab)

            Path("/mnt/etc/hostname").write_text(hostname + "\n")
            Path("/mnt/etc/locale.conf").write_text(f"LANG={locale}\n")
            locale_gen = Path("/mnt/etc/locale.gen")
            if locale_gen.exists():
                txt = locale_gen.read_text()
                txt = txt.replace(f"#{locale}", locale)
                locale_gen.write_text(txt)
            Path("/mnt/etc/os-release").write_text(
                'NAME="NuLL Linux"\n'
                'PRETTY_NAME="NuLL Linux"\n'
                'ID=null\n'
                'ID_LIKE=arch\n'
                'ANSI_COLOR="38;2;208;188;255"\n'
            )

            sysctl_dir = Path("/mnt/etc/sysctl.d")
            sysctl_dir.mkdir(parents=True, exist_ok=True)
            (sysctl_dir / "99-null-hardening.conf").write_text(
                "kernel.kptr_restrict = 2\n"
                "kernel.dmesg_restrict = 1\n"
                "kernel.yama.ptrace_scope = 1\n"
                "kernel.unprivileged_bpf_disabled = 1\n"
                "kernel.sysrq = 0\n"
                "fs.protected_hardlinks = 1\n"
                "fs.protected_symlinks = 1\n"
                "fs.suid_dumpable = 0\n"
                "net.ipv4.conf.all.rp_filter = 1\n"
                "net.ipv4.conf.default.rp_filter = 1\n"
                "net.ipv4.tcp_syncookies = 1\n"
                "net.ipv4.conf.all.accept_redirects = 0\n"
                "net.ipv6.conf.all.accept_redirects = 0\n"
                "net.core.default_qdisc = fq\n"
                "net.ipv4.tcp_congestion_control = bbr\n"
                "vm.vfs_cache_pressure = 50\n"
                "vm.dirty_background_ratio = 5\n"
                "vm.dirty_ratio = 10\n"
            )
            pac_conf = Path("/mnt/etc/pacman.conf")
            if pac_conf.exists():
                ptxt = pac_conf.read_text()
                ptxt = re.sub(r"#?ParallelDownloads\s*=\s*\d+", "ParallelDownloads = 10", ptxt)
                pac_conf.write_text(ptxt)
            mkpkg_conf = Path("/mnt/etc/makepkg.conf")
            if mkpkg_conf.exists():
                mtxt = mkpkg_conf.read_text()
                mtxt = re.sub(r'#?MAKEFLAGS="[^"]*"', 'MAKEFLAGS="-j$(nproc)"', mtxt)
                mkpkg_conf.write_text(mtxt)
            Path("/mnt/etc/nftables.conf").write_text(
                "#!/usr/sbin/nft -f\n"
                "flush ruleset\n"
                "table inet filter {\n"
                "    chain input {\n"
                "        type filter hook input priority filter; policy drop;\n"
                "        ct state invalid drop\n"
                "        ct state established,related accept\n"
                "        iifname \"lo\" accept\n"
                "        ip protocol icmp accept\n"
                "        ip6 nexthdr ipv6-icmp accept\n"
                "    }\n"
                "    chain forward { type filter hook forward priority filter; policy drop; }\n"
                "    chain output { type filter hook output priority filter; policy accept; }\n"
                "}\n"
            )
            Path("/mnt/etc/doas.conf").write_text("permit persist :wheel\n")
            os.chmod("/mnt/etc/doas.conf", 0o600)
            local_bin = Path("/mnt/usr/local/bin")
            local_bin.mkdir(parents=True, exist_ok=True)
            sudo_shim = local_bin / "sudo"
            sudo_shim.write_text("#!/bin/sh\nexec /usr/bin/doas \"$@\"\n")
            os.chmod(sudo_shim, 0o755)
            src_null_cli = Path("/usr/local/bin/null")
            dst_null_cli = local_bin / "null"
            if src_null_cli.exists():
                shutil.copy2(src_null_cli, dst_null_cli)
                os.chmod(dst_null_cli, 0o755)
            icons_def = Path("/mnt/usr/share/icons/default")
            icons_def.mkdir(parents=True, exist_ok=True)
            (icons_def / "index.theme").write_text("[Icon Theme]\nInherits=Bibata-Modern-Classic\n")
            src_cursor = Path("/usr/share/icons/Bibata-Modern-Classic")
            dst_cursor = Path("/mnt/usr/share/icons/Bibata-Modern-Classic")
            if src_cursor.exists() and not dst_cursor.exists():
                shutil.copytree(src_cursor, dst_cursor)
            with open("/mnt/etc/environment", "a") as envf:
                envf.write("XCURSOR_THEME=Bibata-Modern-Classic\nXCURSOR_SIZE=24\n")

            if boot_splash:
                src_ply = Path("/usr/share/plymouth/themes/null-splash")
                dst_ply = Path("/mnt/usr/share/plymouth/themes/null-splash")
                if src_ply.exists():
                    dst_ply.parent.mkdir(parents=True, exist_ok=True)
                    shutil.copytree(src_ply, dst_ply, dirs_exist_ok=True)
                ply_conf = Path("/mnt/etc/plymouth/plymouthd.conf")
                ply_conf.parent.mkdir(parents=True, exist_ok=True)
                ply_conf.write_text("[Daemon]\nTheme=null-splash\nShowDelay=0\n")

                mkinit_conf = Path("/mnt/etc/mkinitcpio.conf")
                if mkinit_conf.exists():
                    mk_txt = mkinit_conf.read_text()
                    if "plymouth" not in mk_txt:
                        mk_txt = mk_txt.replace("udev ", "udev plymouth ", 1)
                        mkinit_conf.write_text(mk_txt)

            chroot_cmds = [
                f"ln -sf /usr/share/zoneinfo/{tz} /etc/localtime",
                "hwclock --systohc",
                "locale-gen",
            ]
            if boot_splash:
                chroot_cmds.append("mkinitcpio -P")
            chroot_cmds.append(f"echo 'root:{password}' | chpasswd")
            if username and username != "root":
                chroot_cmds.extend([
                    f"useradd -m -G wheel -s /bin/bash {username}",
                    f"echo '{username}:{password}' | chpasswd",
                ])
            for svc in services:
                chroot_cmds.append(f"systemctl enable {svc}")

            if swap_gb > 0 and fs != "btrfs":
                chroot_cmds.extend([
                    f"fallocate -l {swap_gb}G /swapfile",
                    "chmod 600 /swapfile",
                    "mkswap /swapfile",
                    "echo '/swapfile none swap defaults 0 0' >> /etc/fstab",
                ])

            if bootloader == "GRUB":
                chroot_cmds.extend([
                    "grub-install --target=x86_64-efi --efi-directory=/boot --bootloader-id=NuLL",
                    "grub-mkconfig -o /boot/grub/grub.cfg",
                ])
            else:
                chroot_cmds.append("bootctl install")

            self._exec(["arch-chroot", "/mnt", "bash", "-c", " && ".join(chroot_cmds)])

            if bootloader != "GRUB":
                root_uuid = subprocess.check_output(["blkid", "-s", "UUID", "-o", "value", root_part], text=True).strip()
                entries_dir = Path("/mnt/boot/loader/entries")
                entries_dir.mkdir(parents=True, exist_ok=True)
                Path("/mnt/boot/loader/loader.conf").write_text("default null.conf\ntimeout 3\nconsole-mode max\n")
                splash_opts = "quiet splash loglevel=0 rd.systemd.show_status=false systemd.show_status=false vt.global_cursor_default=0" if boot_splash else "quiet"
                (entries_dir / "null.conf").write_text(
                    f"title   NuLL Linux\n"
                    f"linux   /vmlinuz-{kernel}\n"
                    f"initrd  /initramfs-{kernel}.img\n"
                    f"options root=UUID={root_uuid} rw {splash_opts}\n"
                )

            self._exec(["umount", "-R", "/mnt"])
            self.installProgress.emit(total, total, 100, "complete", "NuLL installation finished!")
            self.installDone.emit()
        except Exception as exc:
            self.installError.emit(str(exc))
            self.installLog.emit(f"!! ERROR: {exc}")

    def _exec(self, cmd):
        self.installLog.emit("$ " + " ".join(cmd))
        res = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        if res.stdout:
            for line in res.stdout.splitlines():
                self.installLog.emit(line)
        if res.returncode != 0:
            tail = res.stdout.strip().splitlines()[-1] if res.stdout and res.stdout.strip() else ""
            raise RuntimeError(f"Failed: {' '.join(cmd)}" + (f" ({tail})" if tail else ""))

    def _fetch_cats(self):
        cache_dir = Path("/tmp/null_cats")
        cache_dir.mkdir(parents=True, exist_ok=True)
        urls = []
        try:
            api_req = urllib.request.Request(
                "https://api.thecatapi.com/v1/images/search?limit=6&mime_types=jpg,png",
                headers={"User-Agent": "NuLL-Installer/1.0"},
            )
            with urllib.request.urlopen(api_req, timeout=8) as resp:
                data = json.loads(resp.read().decode())
            for i, entry in enumerate(data[:6]):
                img_url = entry.get("url", "")
                if not img_url:
                    continue
                dest = cache_dir / f"cat_{i}.jpg"
                if not dest.exists() or dest.stat().st_size < 1024:
                    req = urllib.request.Request(img_url, headers={"User-Agent": "NuLL-Installer/1.0"})
                    with urllib.request.urlopen(req, timeout=8) as r2:
                        dest.write_bytes(r2.read())
                if dest.exists() and dest.stat().st_size > 0:
                    urls.append(dest.as_uri())
        except Exception:
            for i in range(6):
                dest = cache_dir / f"cat_{i}.jpg"
                if dest.exists() and dest.stat().st_size > 0:
                    urls.append(dest.as_uri())
        self.catsReady.emit(urls)

    def _fetch_timezones(self):
        zones = []
        try:
            out = subprocess.check_output(["timedatectl", "list-timezones"], text=True, timeout=3)
            zones = [line.strip() for line in out.splitlines() if line.strip()]
        except Exception:
            zoneinfo = Path("/usr/share/zoneinfo")
            if zoneinfo.exists():
                for p in sorted(zoneinfo.rglob("*")):
                    if p.is_file() and not p.name.endswith(".tab"):
                        rel = str(p.relative_to(zoneinfo))
                        if "/" in rel and not rel.startswith(("posix/", "right/", "Etc/")):
                            zones.append(rel)
        if not zones:
            zones = ["Asia/Qyzylorda", "Asia/Almaty", "Europe/Moscow", "Europe/Kyiv", "Europe/Berlin", "America/New_York", "UTC"]
        self.timezonesReady.emit(zones)

    def _fetch_networks(self):
        items = []
        try:
            dev_out = subprocess.check_output(["nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "dev", "status"], text=True, timeout=3)
            for line in dev_out.splitlines():
                parts = line.split(":")
                if len(parts) >= 4 and parts[1] == "ethernet":
                    items.append({
                        "title": parts[0] + " (Ethernet)",
                        "subtitle": parts[3] if parts[3] else parts[2],
                        "rightText": "LAN" if parts[2] == "connected" else "OFF",
                        "connected": parts[2] == "connected",
                        "kind": "ethernet",
                        "ssid": "",
                    })
        except Exception:
            pass
        try:
            wifi_out = subprocess.check_output(["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "dev", "wifi", "list"], text=True, timeout=5)
            seen = set()
            for line in wifi_out.splitlines():
                parts = line.split(":")
                if len(parts) < 4:
                    continue
                in_use = parts[0].strip() == "*"
                ssid = parts[1].strip()
                signal = parts[2].strip()
                sec = parts[3].strip() or "Open"
                if not ssid or ssid in seen:
                    continue
                seen.add(ssid)
                items.append({
                    "title": ssid,
                    "subtitle": ("Connected • " if in_use else "") + sec,
                    "rightText": signal + "%",
                    "connected": in_use,
                    "kind": "wifi",
                    "ssid": ssid,
                })
        except Exception:
            pass
        if not items:
            items.append({"title": "No interfaces detected", "subtitle": "NetworkManager unavailable", "rightText": "--", "connected": False, "kind": "none", "ssid": ""})
        self.networksReady.emit(items)

    def _fetch_disks(self):
        disks = []
        try:
            out = subprocess.check_output(["lsblk", "-J", "-d", "-o", "NAME,SIZE,MODEL,TRAN,TYPE"], text=True, timeout=3)
            data = json.loads(out)
            for dev in data.get("blockdevices", []):
                if dev.get("type") != "disk":
                    continue
                raw_name = dev.get("name", "")
                if raw_name.startswith(("fd", "sr", "loop", "zram", "ram")):
                    continue
                size = dev.get("size") or "?"
                if size in ("0B", "4K", "0"):
                    continue
                name = "/dev/" + raw_name
                model = (dev.get("model") or "Block Device").strip()
                tran = (dev.get("tran") or "").upper()
                disks.append({"title": name, "subtitle": model + (f" ({tran})" if tran else ""), "rightText": size, "device": name})
        except Exception:
            pass
        if not disks:
            disks.append({"title": "/dev/nvme0n1", "subtitle": "Virtual / Default Drive", "rightText": "64G", "device": "/dev/nvme0n1"})
        self.disksReady.emit(disks)

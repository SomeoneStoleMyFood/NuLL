import json
import os
import pty
import re
import select
import shutil
import subprocess
import sys
import tarfile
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
    isoUpdateAvailable = Signal(str, str)
    isoUpdateStatus = Signal(bool, str)

    @Slot("QVariantMap", result="QVariantMap")
    def buildInstallPlan(self, config):
        """Compute the minimal, slop-free package and systemd service plan for the target system."""
        kernel = config.get("kernel", "linux-null")
        fs = config.get("filesystem", "btrfs")
        bootloader = config.get("bootloader", "systemd-boot")
        desktop = config.get("desktop", "Pure TTY")
        dm = config.get("dm", "Auto")
        aur = config.get("aurHelper", "paru")
        stack_dev = bool(config.get("stackDev", False))
        stack_gaming = bool(config.get("stackGaming", False))
        compile_src = bool(config.get("compileFromSource", False))
        boot_splash = bool(config.get("bootSplash", True))
        install_matugen = bool(config.get("installMatugen", False))
        install_quickshell = bool(config.get("installQuickshell", False))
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
            "KDE Plasma": ["plasma-meta", "konsole", "dolphin"],
            "GNOME": ["gnome-shell", "gnome-terminal", "nautilus"],
            "XFCE": ["xfce4"],
        }
        if desktop in de_map:
            packages.extend(de_map[desktop])

        if desktop in ("Hyprland", "Niri", "Sway"):
            if install_matugen and "matugen" not in packages:
                packages.append("matugen")
            if install_quickshell and "quickshell" not in packages:
                packages.append("quickshell")

        effective_dm = dm
        if effective_dm == "Auto":
            if desktop == "KDE Plasma":
                effective_dm = "sddm"
            elif desktop == "GNOME":
                effective_dm = "gdm"
            elif desktop == "XFCE":
                effective_dm = "lightdm"
            else:
                effective_dm = "None"

        if effective_dm == "sddm":
            packages.append("sddm")
            services.append("sddm.service")
        elif effective_dm == "gdm":
            packages.append("gdm")
            services.append("gdm.service")
        elif effective_dm == "lightdm":
            packages.extend(["lightdm", "lightdm-gtk-greeter"])
            services.append("lightdm.service")
        elif effective_dm == "ly":
            packages.append("ly")
            services.append("ly.service")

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
            kernel = config.get("kernel", "linux-null")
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

            self.installProgress.emit(0, total, 20, "pacstrap", "downloading packages...")
            self.installLog.emit(f":: Running pacstrap ({total} packages)...")
            install_null_kernel = (kernel == "linux-null")
            if install_null_kernel:
                packages = [p for p in packages if p != "linux-null"]
            elif kernel == "linux-cachyos":
                chk = subprocess.run(["pacman", "-Si", "linux-cachyos"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                if chk.returncode != 0:
                    self.installLog.emit(":: Note: linux-cachyos repo not configured on ISO; using linux")
                    packages = ["linux" if p == "linux-cachyos" else p for p in packages]
                    kernel = "linux"

            master_fd, slave_fd = pty.openpty()
            proc = subprocess.Popen(
                ["pacstrap", "-K", "/mnt"] + packages,
                stdin=slave_fd,
                stdout=slave_fd,
                stderr=slave_fd,
                close_fds=True,
            )
            os.close(slave_fd)
            step = 0
            dl_count = 0
            install_count = 0
            buf = ""
            ansi_re = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]")
            last_cr_emit = 0.0
            while True:
                rlist, _, _ = select.select([master_fd], [], [], 0.25)
                if not rlist:
                    if proc.poll() is not None:
                        break
                    continue
                try:
                    chunk = os.read(master_fd, 4096)
                except OSError:
                    break
                if not chunk:
                    break
                buf += chunk.decode("utf-8", errors="replace")
                while "\n" in buf or "\r" in buf:
                    idx_n = buf.find("\n")
                    idx_r = buf.find("\r")
                    if idx_n == -1 or (idx_r != -1 and idx_r < idx_n):
                        sep_idx, is_cr = idx_r, True
                    else:
                        sep_idx, is_cr = idx_n, False
                    raw_line = buf[:sep_idx]
                    buf = buf[sep_idx + 1:]
                    line = ansi_re.sub("", raw_line).strip()
                    if not line:
                        continue
                    now = time.monotonic()
                    if not is_cr or (now - last_cr_emit >= 0.6):
                        self.installLog.emit(line)
                        if is_cr:
                            last_cr_emit = now
                    low = line.lower()
                    if "downloading " in low or "загрузка " in low or ".pkg.tar" in low:
                        dl_count += 1
                        pct = min(48, 20 + int(28 * dl_count / max(1, total * 3)))
                        self.installProgress.emit(step, total, pct, "download", line[:48])
                    elif "checking keys" in low or "checking package integrity" in low:
                        self.installProgress.emit(step, total, 50, "verify", "verifying packages...")
                    elif "установка " in low or "installing " in low:
                        install_count += 1
                        step = min(total - 1, install_count)
                        pkg_name = packages[step] if step < len(packages) else "packages"
                        pct = min(72, 50 + int(22 * install_count / max(1, total * 2)))
                        self.installProgress.emit(step, total, pct, pkg_name, f"{pkg_name}...")
                    elif "post-transaction hooks" in low or "запуск post-transaction" in low:
                        self.installProgress.emit(total - 1, total, 74, "hooks", "running post-install hooks...")
                    elif "building image" in low or "creating zstd" in low or "generating module" in low:
                        self.installProgress.emit(total - 1, total, 78, "initramfs", line[:48])
            os.close(master_fd)
            ret = proc.wait()
            if ret != 0:
                raise RuntimeError(f"pacstrap exited with code {ret}")

            if install_null_kernel:
                self.installProgress.emit(total - 1, total, 79, "linux-null", "fetching NuLL kernel...")
                try:
                    k_dir = Path("/tmp/null-kernel-dl")
                    shutil.rmtree(k_dir, ignore_errors=True)
                    k_dir.mkdir(parents=True, exist_ok=True)
                    req = urllib.request.Request(
                        "https://api.github.com/repos/SomeoneStoleMyFood/NuLL-Kernel/releases/latest",
                        headers={"User-Agent": "NuLL-Installer/1.1", "Accept": "application/vnd.github+json"},
                    )
                    with urllib.request.urlopen(req, timeout=15) as resp:
                        rel = json.loads(resp.read().decode("utf-8"))
                    pkg_files = []
                    for asset in rel.get("assets", []):
                        aname = asset.get("name", "")
                        if aname.endswith(".pkg.tar.zst") and "-dbg" not in aname:
                            dst = k_dir / aname
                            self.installLog.emit(f":: Downloading {aname}...")
                            areq = urllib.request.Request(asset["browser_download_url"], headers={"User-Agent": "NuLL-Installer/1.1"})
                            with urllib.request.urlopen(areq, timeout=120) as aresp:
                                dst.write_bytes(aresp.read())
                            pkg_files.append(str(dst))
                    if not pkg_files:
                        raise RuntimeError("No linux-null packages found in NuLL-Kernel release")
                    self._exec(["pacstrap", "-U", "/mnt"] + pkg_files)
                    shutil.rmtree(k_dir, ignore_errors=True)
                except Exception as kexc:
                    self.installLog.emit(f":: Warning: linux-null install failed ({kexc}); falling back to linux")
                    self._exec(["pacstrap", "/mnt", "linux"])
                    kernel = "linux"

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
            src_ff_logo = Path("/usr/share/null/fastfetch-logo.txt")
            if src_ff_logo.exists():
                dst_ff_logo = Path("/mnt/usr/share/null/fastfetch-logo.txt")
                dst_ff_logo.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(src_ff_logo, dst_ff_logo)
            src_ff_conf = Path("/etc/fastfetch/config.jsonc")
            if src_ff_conf.exists():
                dst_ff_conf = Path("/mnt/etc/fastfetch/config.jsonc")
                dst_ff_conf.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(src_ff_conf, dst_ff_conf)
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

            self.installProgress.emit(total - 1, total, 85, "config", "configuring timezone & locale...")
            self._exec(["arch-chroot", "/mnt", "ln", "-sf", f"/usr/share/zoneinfo/{tz}", "/etc/localtime"])
            subprocess.run(["arch-chroot", "/mnt", "hwclock", "--systohc"], timeout=5, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            self._exec(["arch-chroot", "/mnt", "locale-gen"])

            self.installProgress.emit(total - 1, total, 88, "users", "configuring users...")
            if password:
                subprocess.run(["arch-chroot", "/mnt", "chpasswd"], input=f"root:{password}\n", text=True, check=True)
            else:
                self._exec(["arch-chroot", "/mnt", "passwd", "-d", "root"])

            extra_users = config.get("extraUsers") or []
            created_users = set()
            if username and username != "root":
                self._exec(["arch-chroot", "/mnt", "useradd", "-m", "-G", "wheel", "-s", "/bin/bash", username])
                if password:
                    subprocess.run(["arch-chroot", "/mnt", "chpasswd"], input=f"{username}:{password}\n", text=True, check=True)
                created_users.add(username)

            for u in extra_users:
                if not isinstance(u, dict):
                    continue
                uname = str(u.get("username", "")).strip()
                upass = str(u.get("password", ""))
                is_sudo = bool(u.get("isSudo", False))
                if not uname or uname == "root" or uname in created_users:
                    continue
                cmd = ["arch-chroot", "/mnt", "useradd", "-m", "-s", "/bin/bash"]
                if is_sudo:
                    cmd.extend(["-G", "wheel"])
                cmd.append(uname)
                self._exec(cmd)
                if upass:
                    subprocess.run(["arch-chroot", "/mnt", "chpasswd"], input=f"{uname}:{upass}\n", text=True, check=True)
                else:
                    self._exec(["arch-chroot", "/mnt", "passwd", "-d", uname])
                created_users.add(uname)

            self.installProgress.emit(total - 1, total, 90, "services", "enabling systemd services...")
            for svc in services:
                self._exec(["arch-chroot", "/mnt", "systemctl", "enable", svc])

            if swap_gb > 0 and fs != "btrfs":
                self._exec(["arch-chroot", "/mnt", "bash", "-c", f"fallocate -l {swap_gb}G /swapfile && chmod 600 /swapfile && mkswap /swapfile && echo '/swapfile none swap defaults 0 0' >> /etc/fstab"])

            if boot_splash:
                self.installProgress.emit(total - 1, total, 92, "mkinitcpio", "generating initramfs...")
                self._exec(["arch-chroot", "/mnt", "mkinitcpio", "-P"])

            splash_opts = "quiet splash loglevel=0 rd.systemd.show_status=false systemd.show_status=false vt.global_cursor_default=0" if boot_splash else "quiet"
            self.installProgress.emit(total - 1, total, 96, bootloader, f"installing {bootloader}...")
            if bootloader == "GRUB":
                grub_def = Path("/mnt/etc/default/grub")
                if grub_def.exists():
                    gtxt = grub_def.read_text()
                    gtxt = re.sub(r'^GRUB_DISTRIBUTOR=.*$', 'GRUB_DISTRIBUTOR="NuLL"', gtxt, flags=re.MULTILINE)
                    gtxt = re.sub(r'^GRUB_CMDLINE_LINUX_DEFAULT=.*$', f'GRUB_CMDLINE_LINUX_DEFAULT="{splash_opts}"', gtxt, flags=re.MULTILINE)
                    grub_def.write_text(gtxt)
                self._exec(["arch-chroot", "/mnt", "bash", "-c", "grub-install --target=x86_64-efi --efi-directory=/boot --bootloader-id=NuLL && grub-mkconfig -o /boot/grub/grub.cfg"])
            else:
                self._exec(["arch-chroot", "/mnt", "bootctl", "install"])

            if bootloader != "GRUB":
                root_uuid = subprocess.check_output(["blkid", "-s", "UUID", "-o", "value", root_part], text=True).strip()
                entries_dir = Path("/mnt/boot/loader/entries")
                entries_dir.mkdir(parents=True, exist_ok=True)
                Path("/mnt/boot/loader/loader.conf").write_text("default null.conf\ntimeout 3\nconsole-mode max\n")
                (entries_dir / "null.conf").write_text(
                    f"title   NuLL Linux\n"
                    f"linux   /vmlinuz-{kernel}\n"
                    f"initrd  /initramfs-{kernel}.img\n"
                    f"options root=UUID={root_uuid} rw {splash_opts}\n"
                )

            subprocess.run(["sync"], check=False)
            subprocess.run(["fuser", "-km", "/mnt"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            time.sleep(0.3)
            if subprocess.run(["umount", "-R", "/mnt"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode != 0:
                subprocess.run(["umount", "-R", "-l", "/mnt"], check=False)
            self.installProgress.emit(total, total, 100, "complete", "NuLL installation finished!")
            self.installDone.emit()
        except Exception as exc:
            self.installError.emit(str(exc))
            self.installLog.emit(f"!! ERROR: {exc}")

    def _exec(self, cmd):
        self.installLog.emit("$ " + " ".join(cmd))
        proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        last_line = ""
        for line in proc.stdout:
            line = line.rstrip()
            if line:
                last_line = line
                self.installLog.emit(line)
        rc = proc.wait()
        if rc != 0:
            raise RuntimeError(f"Failed: {' '.join(cmd)}" + (f" ({last_line})" if last_line else ""))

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
            zones = ["UTC", "Europe/London", "Europe/Berlin", "Europe/Moscow", "America/New_York", "America/Los_Angeles", "Asia/Tokyo"]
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

    @staticmethod
    def _parse_ver(ver):
        parts = re.findall(r"\d+", str(ver or "0"))
        return tuple(int(p) for p in parts[:3]) + (0,) * max(0, 3 - len(parts[:3]))

    @Slot()
    def checkIsoUpdateAsync(self):
        threading.Thread(target=self._check_iso_update, daemon=True).start()

    def _check_iso_update(self):
        ver_file = Path(__file__).resolve().parent / "VERSION"
        local_ver = ver_file.read_text().strip() if ver_file.exists() else "1.0.0"
        remote_tag = ""
        headers = {"User-Agent": "NuLL-Installer/1.0", "Accept": "application/vnd.github+json"}
        for url in (
            "https://api.github.com/repos/SomeoneStoleMyFood/NuLL/releases/latest",
            "https://api.github.com/repos/SomeoneStoleMyFood/NuLL/tags",
        ):
            try:
                req = urllib.request.Request(url, headers=headers)
                with urllib.request.urlopen(req, timeout=4) as resp:
                    data = json.loads(resp.read().decode("utf-8"))
                if isinstance(data, dict) and data.get("tag_name"):
                    remote_tag = str(data["tag_name"]).strip()
                    break
                if isinstance(data, list) and data and data[0].get("name"):
                    remote_tag = str(data[0]["name"]).strip()
                    break
            except Exception:
                continue
        if remote_tag and self._parse_ver(remote_tag) > self._parse_ver(local_ver):
            self.isoUpdateAvailable.emit(local_ver, remote_tag)

    @Slot(str)
    def applyIsoUpdateAsync(self, remote_tag):
        threading.Thread(target=self._apply_iso_update, args=(remote_tag,), daemon=True).start()

    def _apply_iso_update(self, remote_tag):
        try:
            url = f"https://github.com/SomeoneStoleMyFood/NuLL/archive/refs/tags/{remote_tag}.tar.gz"
            tmp_tgz = Path("/tmp/null-iso-update.tar.gz")
            tmp_dir = Path("/tmp/null-iso-update-src")
            shutil.rmtree(tmp_dir, ignore_errors=True)
            req = urllib.request.Request(url, headers={"User-Agent": "NuLL-Installer/1.0"})
            with urllib.request.urlopen(req, timeout=20) as resp:
                tmp_tgz.write_bytes(resp.read())
            tmp_dir.mkdir(parents=True, exist_ok=True)
            with tarfile.open(tmp_tgz, "r:gz") as tf:
                tf.extractall(tmp_dir)
            roots = [p for p in tmp_dir.iterdir() if p.is_dir()]
            if not roots:
                raise RuntimeError("Empty update archive")
            src_root = roots[0]
            app_dir = Path(__file__).resolve().parent
            if (src_root / "installer").is_dir():
                shutil.copytree(src_root / "installer", app_dir, dirs_exist_ok=True)
            (app_dir / "VERSION").write_text(remote_tag.lstrip("v") + "\n")
            null_cli = src_root / "airootfs" / "usr" / "local" / "bin" / "null"
            if null_cli.is_file() and os.access("/usr/local/bin", os.W_OK):
                shutil.copy2(null_cli, "/usr/local/bin/null")
                os.chmod("/usr/local/bin/null", 0o755)
            tmp_tgz.unlink(missing_ok=True)
            shutil.rmtree(tmp_dir, ignore_errors=True)
            self.isoUpdateStatus.emit(True, remote_tag)
        except Exception as exc:
            self.isoUpdateStatus.emit(False, str(exc))

    @Slot()
    def restartInstaller(self):
        os.execv(sys.executable, [sys.executable, str(Path(__file__).resolve().parent / "main.py")])

# qemubat

A single batch file that creates, saves and launches QEMU virtual machines on Windows. No GUI, no extra dependencies beyond QEMU itself.

## Requirements

- Windows
- QEMU for Windows installed (`qemu-system-x86_64.exe` and `qemu-img.exe`).
- qemubat looks for QEMU in this order: the `QEMU_PATH` environment variable, the path saved in `settings.cfg`, your `PATH`, then `C:\Program Files\qemu`. If it finds nothing, it asks once and remembers the folder.

## Usage

Run `qemu.bat` (double-click it, or run it from a terminal). The menu:

```
[1] Create New VM
[2] Launch Existing VM
[3] List VMs
[4] Edit VM config
[5] Delete VM
[6] Change QEMU path
[7] Exit
```

- **Create New VM** asks for a name, disk path/size, ISO, RAM, CPU count and VNC display settings, writes `VMs\<name>.cfg`, and creates a qcow2 disk with `qemu-img` if it does not exist yet. Blank answers use defaults; invalid numbers fall back to defaults.
- **Launch Existing VM** lists the VMs with numbers. Pick one by number or by name, then choose to boot from disk, boot from an ISO installer, boot from disk in **snapshot mode** (changes are discarded when the VM stops), or **boot headless and view it over VNC** from the same PC or another device.
- **List VMs** shows each VM's RAM, CPUs, VNC address and paths, and flags missing disk or ISO files.
- **Edit VM config** opens the `.cfg` in Notepad.
- **Delete VM** removes the `.cfg` and offers to delete the disk image too.
- **Change QEMU path** saves a new folder in `settings.cfg` next to the script.

VMs live in the `VMs` folder next to `qemu.bat`, one `.cfg` per VM. Disk and ISO paths are used exactly as written, so both absolute paths and relative paths (relative to the folder `qemu.bat` is started in) work.

## Config file format

```cfg
DISK=C:\Users\idk\Desktop\kali-disk.qcow2
DISKSIZE=40G
ISO=C:\Users\idk\Desktop\kali-linux-2025.2-installer-amd64.iso
RAM=4096
CPUS=2
VNCHOST=127.0.0.1
VNCPORT=5901
```

One `KEY=VALUE` per line. Keys are case-insensitive. Only `DISK`, `DISKSIZE`, `ISO`, `RAM`, `CPUS`, `VNCHOST` and `VNCPORT` are read; `RAM` and `CPUS` must be plain numbers, otherwise the defaults (2048 MB, 2 CPUs) are used. `VNCPORT` must be between 5900 and 5999, otherwise 5901 is used. Value text is taken literally, so paths with spaces, `&`, `(`, `)` or `>` are fine (avoid `%` and `!` in values). You can edit a `.cfg` by hand or from menu option 4.

`VMs/` and `settings.cfg` are ignored by git so your disk images and machine-specific QEMU path stay local.

## Remote display (VNC)

QEMU has a VNC server built in, so you can run a VM without a window on the host and view its screen from any VNC viewer (RealVNC, TigerVNC, noVNC, your phone, another PC). Launch option 4 starts the VM headless with `-display none -vnc <VNCHOST>:<display>`, where the port is `5900 + display`.

- Default `VNCHOST=127.0.0.1` only accepts connections from the same PC, which keeps you safe on untrusted networks. Connect to `127.0.0.1:5901`.
- To view the VM from another device on your network, set `VNCHOST=0.0.0.0` in the VM's `.cfg` (menu option 4), then connect to your Windows PC's LAN IP on port `5901` and allow QEMU through Windows Firewall if prompted.
- QEMU's VNC server without a password should only be exposed on a trusted LAN; keep `VNCHOST=127.0.0.1` if you do not need remote access.

## Security note

Earlier versions loaded every line of a `.cfg` as an environment variable and expanded values unquoted into the QEMU command line. A crafted `.cfg` (for example in a shared VM folder) could run arbitrary commands (`RAM=4096 & calc`). Now only the seven known keys are read, numeric fields are validated, paths are quoted, and user/cfg values are expanded with delayed expansion (`!VAR!`), so shell metacharacters in a `.cfg`, VM name, or path are treated as plain text.

## Testing

A Windows GitHub Actions workflow (`.github/workflows/test.yml`) runs `qemu.bat` against stub QEMU executables: it creates a VM, checks the written config and arguments, launches with a command-injection payload in the config, checks the headless VNC launch arguments, lists, and deletes. Run it from the Actions tab; it needs no local Windows machine. Set `QEMUBAT_NO_PAUSE=1` to skip the "press any key" pauses for scripted runs.

## Notes

- Not tested on Linux yet; the script is Windows batch.
- OneDrive is not recommended for disk or ISO paths.

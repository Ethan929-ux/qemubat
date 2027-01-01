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

- **Create New VM** asks for a name, disk path/size, ISO, RAM, CPU count, VNC bind address and VNC port, writes `VMs\<name>.cfg`, and creates a qcow2 disk with `qemu-img` if it does not exist yet. Blank answers use defaults; invalid numbers fall back to defaults. The two VNC questions are optional — press Enter to accept `127.0.0.1` and `5901` — and are only used if you later launch the VM headless with option 4. Creating and booting a VM normally does not require VNC or open any port.
- **Launch Existing VM** lists the VMs with numbers. Pick one by number or by name, then choose:
  - `[1]` boot from disk
  - `[2]` boot from an ISO installer
  - `[3]` boot from disk in **snapshot mode** (changes are discarded when the VM stops)
  - `[4]` **boot headless and view it over VNC** from the same PC or another device
  - `[5]` back

  Options 1–3 work exactly like before and open the normal QEMU window; they never start a VNC server or listen on a port.
- **List VMs** shows each VM's RAM, CPUs, VNC address/port and paths, and flags missing disk or ISO files.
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

`VNCHOST` and `VNCPORT` are optional. Old `.cfg` files that do not have them still work: the defaults (`127.0.0.1` and `5901`) are filled in when the config is read, and nothing is written back unless you create the VM again or edit the file. An invalid `VNCHOST` or `VNCPORT` also falls back to the default.

`VMs/` and `settings.cfg` are ignored by git so your disk images and machine-specific QEMU path stay local.

## Remote display (VNC)

QEMU has a VNC server built in, so you can run a VM without a window on the host and view its screen from any VNC viewer (RealVNC, TigerVNC, noVNC, your phone, another PC). Launch option 4 starts the VM headless with `-display none -vnc <VNCHOST>:<display>`, where the display number is `VNCPORT - 5900` (so the default port 5901 is display `1`).

- Only launch option 4 uses VNC. Normal boots (options 1–3) use the SDL window as before and open no network port.
- Default `VNCHOST=127.0.0.1` only accepts connections from the same PC, which keeps you safe on untrusted networks. Connect your VNC viewer to `127.0.0.1:5901`.
- To view the VM from another device on your network, set `VNCHOST=0.0.0.0` in the VM's `.cfg` (main menu option 4, Edit VM config), then connect from that device to your Windows PC's LAN IP on port `5901` and allow QEMU through Windows Firewall if prompted. Use only a port in 5900–5999.
- VNC gives you the VM's screen, keyboard and mouse. QEMU's built-in VNC does not provide sound or file transfer, and with no password configured anyone who can reach the port can control the VM — so keep `VNCHOST=127.0.0.1` unless you need remote access, and only expose it on a trusted LAN.
- This shares the VM's console only, not the Windows desktop: VNC viewers see the guest's screen, other apps on the host PC are not visible through it, and in headless mode the VM runs without a QEMU window on the host.

## Security note

Earlier versions loaded every line of a `.cfg` as an environment variable and expanded values unquoted into the QEMU command line. A crafted `.cfg` (for example in a shared VM folder) could run arbitrary commands (`RAM=4096 & calc`). Now only the seven known keys are read, numeric fields are validated, paths are quoted, and user/cfg values are expanded with delayed expansion (`!VAR!`), so shell metacharacters in a `.cfg`, VM name, or path are treated as plain text.

## Testing

A Windows GitHub Actions workflow (`.github/workflows/test.yml`) runs `qemu.bat` against stub QEMU executables: it creates a VM, checks the written config and arguments, launches with a command-injection payload in the config, checks the headless VNC launch arguments, lists, and deletes. Run it from the Actions tab; it needs no local Windows machine. Set `QEMUBAT_NO_PAUSE=1` to skip the "press any key" pauses for scripted runs.

## Notes

- Not tested on Linux yet; the script is Windows batch.
- OneDrive is not recommended for disk or ISO paths.

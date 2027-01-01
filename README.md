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

- **Create New VM** asks for a name, disk path/size, ISO, RAM and CPU count, writes `VMs\<name>.cfg`, and creates a qcow2 disk with `qemu-img` if it does not exist yet. Blank answers use defaults; invalid numbers fall back to defaults.
- **Launch Existing VM** lists the VMs with numbers. Pick one by number or by name, then choose to boot from disk, boot from an ISO installer, or boot from disk in **snapshot mode** (changes are discarded when the VM stops).
- **List VMs** shows each VM's RAM, CPUs and paths, and flags missing disk or ISO files.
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
```

One `KEY=VALUE` per line. Keys are case-insensitive. Only `DISK`, `DISKSIZE`, `ISO`, `RAM` and `CPUS` are read; `RAM` and `CPUS` must be plain numbers, otherwise the defaults (2048 MB, 2 CPUs) are used. Value text is taken literally, so paths with spaces, `&`, `(`, `)` or `>` are fine (avoid `%` and `!` in values). You can edit a `.cfg` by hand or from menu option 4.

`VMs/` and `settings.cfg` are ignored by git so your disk images and machine-specific QEMU path stay local.

## Security note

Earlier versions loaded every line of a `.cfg` as an environment variable and expanded values unquoted into the QEMU command line. A crafted `.cfg` (for example in a shared VM folder) could run arbitrary commands (`RAM=4096 & calc`). Now only the five known keys are read, numeric fields are validated, paths are quoted, and user/cfg values are expanded with delayed expansion (`!VAR!`), so shell metacharacters in a `.cfg`, VM name, or path are treated as plain text.

## Testing

A Windows GitHub Actions workflow (`.github/workflows/test.yml`) runs `qemu.bat` against stub QEMU executables: it creates a VM, checks the written config and arguments, launches with a command-injection payload in the config, lists, and deletes. Run it from the Actions tab; it needs no local Windows machine. Set `QEMUBAT_NO_PAUSE=1` to skip the "press any key" pauses for scripted runs.

## Notes

- Not tested on Linux yet; the script is Windows batch.
- OneDrive is not recommended for disk or ISO paths.

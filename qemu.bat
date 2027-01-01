@echo off
setlocal enabledelayedexpansion

rem qemubat - a simple QEMU VM launcher
rem
rem VMs are stored as <name>.cfg files in the "VMs" folder next to this script.

set "SCRIPT_DIR=%~dp0"
set "VM_DIR=%SCRIPT_DIR%VMs"
set "SETTINGS=%SCRIPT_DIR%settings.cfg"

if not exist "%VM_DIR%" mkdir "%VM_DIR%"

call :find_qemu
if not errorlevel 1 goto qemu_ready

echo.
echo QEMU was not found on PATH or in the usual install folders.
set "QEMU_PATH="
set /p "QEMU_PATH=Enter the path to qemu's folder, for example C:\Program Files\qemu: "
if not defined QEMU_PATH goto quit
if "!QEMU_PATH:~-1!"=="\" set "QEMU_PATH=!QEMU_PATH:~0,-1!"
if not exist "!QEMU_PATH!\qemu-system-x86_64.exe" (
    echo [x] qemu-system-x86_64.exe was not found in that folder.
    call :pause
    exit /b 1
)
call :save_qemu_path

:qemu_ready
:menu
cls
echo ==============================
echo       QEMU VM Launcher
echo ==============================
echo QEMU: !QEMU_PATH!
echo.
echo [1] Create New VM
echo [2] Launch Existing VM
echo [3] List VMs
echo [4] Edit VM config
echo [5] Delete VM
echo [6] Change QEMU path
echo [7] Exit
echo.
set "choice="
set /p "choice=Select an option: "
if not defined choice (
    if defined QEMUBAT_NO_PAUSE goto quit
    goto menu
)

if "!choice!"=="1" goto create
if "!choice!"=="2" goto launch
if "!choice!"=="3" goto list
if "!choice!"=="4" goto edit
if "!choice!"=="5" goto delete
if "!choice!"=="6" goto change_qemu
if "!choice!"=="7" goto quit
goto menu

:create
echo.
echo --- Create New VM ---
set "vmname="
set /p "vmname=Enter VM name: "
if not defined vmname goto menu
set "VM_CFG=!VM_DIR!\!vmname!.cfg"
if exist "!VM_CFG!" (
    echo [x] A VM named !vmname! already exists.
    call :pause
    goto menu
)

echo.
set "diskpath="
set /p "diskpath=Enter path for disk image, or leave blank for Desktop default: "
if not defined diskpath set "diskpath=!USERPROFILE!\Desktop\!vmname!-disk.qcow2"

set "disksize="
set /p "disksize=Enter disk size, for example 40G. Default 20G: "
if not defined disksize set "disksize=20G"
set "badnum="
for /f "delims=0123456789KMGTkmgt" %%x in ("!disksize!") do set "badnum=1"
if defined badnum (
    echo [x] Invalid disk size, using 20G.
    set "disksize=20G"
)

set "isopath="
set /p "isopath=Enter ISO path, or leave blank for none: "
if defined isopath if not exist "!isopath!" echo [x] Warning: ISO file not found: !isopath!

set "ram="
set /p "ram=Enter RAM in MB, default 2048: "
if not defined ram set "ram=2048"
set "badnum="
for /f "delims=0123456789" %%x in ("!ram!") do set "badnum=1"
if defined badnum (
    echo [x] Invalid RAM value, using 2048.
    set "ram=2048"
)

set "cpus="
set /p "cpus=Enter number of CPUs, default 2: "
if not defined cpus set "cpus=2"
set "badnum="
for /f "delims=0123456789" %%x in ("!cpus!") do set "badnum=1"
if defined badnum (
    echo [x] Invalid CPU count, using 2.
    set "cpus=2"
)

set "vnchost="
set /p "vnchost=Enter VNC bind address for remote display, default 127.0.0.1: "
if not defined vnchost set "vnchost=127.0.0.1"
set "vncport="
set /p "vncport=Enter VNC port for remote display, default 5901: "
if not defined vncport set "vncport=5901"
set "VNCHOST=!vnchost!"
set "VNCPORT=!vncport!"
call :norm_vnc

(
    echo(DISK=!diskpath!
    echo(DISKSIZE=!disksize!
    echo(ISO=!isopath!
    echo(RAM=!ram!
    echo(CPUS=!cpus!
    echo(VNCHOST=!VNCHOST!
    echo(VNCPORT=!VNCPORT!
) > "!VM_CFG!"

if exist "!diskpath!" goto create_done
echo [*] Creating disk image...
for %%d in ("!diskpath!") do set "diskdir=%%~dpd"
if not exist "!diskdir!" mkdir "!diskdir!"
"!QEMU_PATH!\qemu-img.exe" create -f qcow2 "!diskpath!" !disksize!
if errorlevel 1 echo [x] qemu-img failed to create the disk image.

:create_done
echo [*] VM !vmname! created.
echo     Config: !VM_CFG!
call :pause
goto menu

:launch
echo.
echo Available VMs:
call :print_vm_list
if "!count!"=="0" (
    echo No VMs yet. Create one first.
    call :pause
    goto menu
)
echo.
set "vmchoice="
set /p "vmchoice=Enter VM name or number: "
if not defined vmchoice goto menu
call :pick_vm "!vmchoice!"
if errorlevel 1 (
    echo [x] VM not found.
    call :pause
    goto menu
)
call :load_cfg "!VM_CFG!"
if not defined DISK (
    echo [x] This VM has no DISK set in its config.
    call :pause
    goto menu
)
if not exist "!DISK!" echo [x] Warning: disk image not found: !DISK!

echo.
echo VM:   !vmname!
echo RAM:  !RAM! MB
echo CPUs: !CPUS!
echo Disk: !DISK!
if defined ISO echo ISO:  !ISO!
echo VNC:  !VNCHOST!:!VNCPORT!
echo.
echo [1] Boot from disk
echo [2] Boot from ISO installer
echo [3] Boot from disk in snapshot mode, changes discarded
echo [4] Boot headless, view over VNC
echo [5] Back
set "bootchoice="
set /p "bootchoice=Choose option: "
if "!bootchoice!"=="1" goto boot_disk
if "!bootchoice!"=="2" goto boot_iso
if "!bootchoice!"=="3" goto boot_snapshot
if "!bootchoice!"=="4" goto boot_vnc
goto menu

:boot_disk
"!QEMU_PATH!\qemu-system-x86_64.exe" -name "!vmname!" -m !RAM! -smp !CPUS! -drive "file=!DISK!,format=qcow2" -vga virtio -display sdl -usb -device usb-tablet
goto vm_done

:boot_snapshot
"!QEMU_PATH!\qemu-system-x86_64.exe" -name "!vmname!" -m !RAM! -smp !CPUS! -drive "file=!DISK!,format=qcow2" -snapshot -vga virtio -display sdl -usb -device usb-tablet
goto vm_done

:boot_vnc
echo [*] Headless VNC server on !VNCHOST!:!VNCPORT!
"!QEMU_PATH!\qemu-system-x86_64.exe" -name "!vmname!" -m !RAM! -smp !CPUS! -drive "file=!DISK!,format=qcow2" -vga std -display none -vnc !VNCHOST!:!VNCDISPLAY! -usb -device usb-tablet
goto vm_done

:boot_iso
if not defined ISO (
    echo [x] No ISO set in this VM's config.
    call :pause
    goto menu
)
if not exist "!ISO!" (
    echo [x] ISO file not found: !ISO!
    call :pause
    goto menu
)
"!QEMU_PATH!\qemu-system-x86_64.exe" -name "!vmname!" -m !RAM! -smp !CPUS! -drive "file=!DISK!,format=qcow2" -cdrom "!ISO!" -boot d -vga virtio -display sdl -usb -device usb-tablet
goto vm_done

:vm_done
echo.
echo [*] VM stopped.
call :pause
goto menu

:list
cls
echo ==============================
echo            VMs
echo ==============================
call :print_vm_list
if "!count!"=="0" goto list_empty
echo.
for %%f in ("!VM_DIR!\*.cfg") do (
    echo.
    echo --- %%~nf ---
    call :show_cfg "%%~ff"
)
echo.
call :pause
goto menu

:list_empty
echo No VMs yet.
echo.
call :pause
goto menu

:edit
echo.
echo Available VMs:
call :print_vm_list
if "!count!"=="0" (
    echo No VMs yet.
    call :pause
    goto menu
)
echo.
set "vmchoice="
set /p "vmchoice=Enter VM name or number to edit: "
if not defined vmchoice goto menu
call :pick_vm "!vmchoice!"
if errorlevel 1 (
    echo [x] VM not found.
    call :pause
    goto menu
)
echo Opening !VM_CFG! in Notepad...
start "" notepad "!VM_CFG!"
goto menu

:delete
echo.
echo Available VMs:
call :print_vm_list
if "!count!"=="0" (
    echo No VMs yet.
    call :pause
    goto menu
)
echo.
set "vmchoice="
set /p "vmchoice=Enter VM name or number to delete: "
if not defined vmchoice goto menu
call :pick_vm "!vmchoice!"
if errorlevel 1 (
    echo [x] VM not found.
    call :pause
    goto menu
)
call :load_cfg "!VM_CFG!"
echo.
echo VM:   !vmname!
echo Disk: !DISK!
set "confirm="
set /p "confirm=Delete this VM config? [y/N]: "
if /i not "!confirm!"=="y" goto menu
del "!VM_CFG!"
echo [*] Deleted !VM_CFG!
if defined DISK if exist "!DISK!" (
    set "confirm="
    set /p "confirm=Also delete the disk image? [y/N]: "
    if /i "!confirm!"=="y" del "!DISK!"
    if /i "!confirm!"=="y" echo [*] Disk image deleted.
)
call :pause
goto menu

:change_qemu
echo.
echo Current QEMU path: !QEMU_PATH!
set "newqemu="
set /p "newqemu=Enter the path to qemu's folder, blank cancels: "
if not defined newqemu goto menu
if "!newqemu:~-1!"=="\" set "newqemu=!newqemu:~0,-1!"
if not exist "!newqemu!\qemu-system-x86_64.exe" (
    echo [x] qemu-system-x86_64.exe was not found in that folder.
    call :pause
    goto menu
)
set "QEMU_PATH=!newqemu!"
call :save_qemu_path
echo [*] QEMU path set to !QEMU_PATH!
call :pause
goto menu

:quit
endlocal
exit /b 0

rem ---------------------------------------------------------------
rem Subroutines
rem ---------------------------------------------------------------

:find_qemu
rem 1. QEMU_PATH from the environment
if defined QEMU_PATH if exist "!QEMU_PATH!\qemu-system-x86_64.exe" exit /b 0
rem 2. path saved in settings.cfg
if exist "!SETTINGS!" for /f "usebackq tokens=1,* delims==" %%a in ("!SETTINGS!") do if /i "%%a"=="QEMU" set "QEMU_PATH=%%~b"
if defined QEMU_PATH if exist "!QEMU_PATH!\qemu-system-x86_64.exe" exit /b 0
set "QEMU_PATH="
rem 3. qemu on PATH
for %%q in (qemu-system-x86_64.exe) do set "QEMU_PATH=%%~dp$PATH:q"
if defined QEMU_PATH if "!QEMU_PATH:~-1!"=="\" set "QEMU_PATH=!QEMU_PATH:~0,-1!"
if defined QEMU_PATH if exist "!QEMU_PATH!\qemu-system-x86_64.exe" exit /b 0
set "QEMU_PATH="
rem 4. usual install folders
if exist "C:\Program Files\qemu\qemu-system-x86_64.exe" set "QEMU_PATH=C:\Program Files\qemu"
if not defined QEMU_PATH if exist "C:\Program Files (x86)\qemu\qemu-system-x86_64.exe" set "QEMU_PATH=C:\Program Files (x86)\qemu"
if defined QEMU_PATH exit /b 0
exit /b 1

:save_qemu_path
> "!SETTINGS!" echo(QEMU=!QEMU_PATH!
exit /b 0

:print_vm_list
set "count=0"
for %%f in ("!VM_DIR!\*.cfg") do (
    set /a count+=1
    echo [!count!] %%~nf
)
exit /b 0

:pick_vm
rem %1 is a number from the list or a VM name. Sets picked, vmname and VM_CFG.
set "picked="
set "i=0"
for %%f in ("!VM_DIR!\*.cfg") do (
    set /a i+=1
    if "%~1"=="!i!" set "picked=%%~nf"
)
if not defined picked (
    for %%f in ("!VM_DIR!\*.cfg") do (
        if /i "%%~nf"=="%~1" set "picked=%%~nf"
    )
)
if not defined picked exit /b 1
set "vmname=!picked!"
set "VM_CFG=!VM_DIR!\!picked!.cfg"
exit /b 0

:load_cfg
rem Reads a VM config file into DISK, DISKSIZE, ISO, RAM, CPUS and the VNC
rem settings. Only those keys are read, and numeric fields are validated, so a
rem crafted .cfg cannot inject commands or overwrite other variables.
set "DISK="
set "DISKSIZE="
set "ISO="
set "RAM="
set "CPUS="
set "VNCHOST="
set "VNCPORT="
for /f "usebackq tokens=1,* delims==" %%a in ("%~1") do (
    if /i "%%a"=="DISK" set "DISK=%%~b"
    if /i "%%a"=="DISKSIZE" set "DISKSIZE=%%~b"
    if /i "%%a"=="ISO" set "ISO=%%~b"
    if /i "%%a"=="RAM" set "RAM=%%~b"
    if /i "%%a"=="CPUS" set "CPUS=%%~b"
    if /i "%%a"=="VNCHOST" set "VNCHOST=%%~b"
    if /i "%%a"=="VNCPORT" set "VNCPORT=%%~b"
)
if not defined RAM set "RAM=2048"
if not defined CPUS set "CPUS=2"
set "badnum="
for /f "delims=0123456789" %%x in ("!RAM!") do set "badnum=1"
if defined badnum set "RAM=2048"
set "badnum="
for /f "delims=0123456789" %%x in ("!CPUS!") do set "badnum=1"
if defined badnum set "CPUS=2"
call :norm_vnc
exit /b 0

:norm_vnc
rem Fills in defaults and validates VNCHOST and VNCPORT, then sets VNCDISPLAY.
if not defined VNCHOST set "VNCHOST=127.0.0.1"
set "badnum="
for /f "delims=abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-" %%x in ("!VNCHOST!") do set "badnum=1"
if defined badnum set "VNCHOST=127.0.0.1"
if not defined VNCPORT set "VNCPORT=5901"
set "badnum="
for /f "delims=0123456789" %%x in ("!VNCPORT!") do set "badnum=1"
if defined badnum set "VNCPORT=5901"
set /a "vnctest=VNCPORT" 2>nul
if !vnctest! LSS 5900 set "VNCPORT=5901"
if !vnctest! GTR 5999 set "VNCPORT=5901"
set /a "VNCDISPLAY=VNCPORT-5900"
exit /b 0

:show_cfg
call :load_cfg "%~1"
echo     RAM: !RAM! MB, CPUs: !CPUS!
set "diskinfo=not set"
if defined DISK set "diskinfo=!DISK!"
if defined DISK if not exist "!DISK!" set "diskinfo=!DISK! [file missing]"
echo     Disk: !diskinfo!
set "isoinfo=none"
if defined ISO set "isoinfo=!ISO!"
if defined ISO if not exist "!ISO!" set "isoinfo=!ISO! [file missing]"
echo     ISO:  !isoinfo!
echo     VNC:  !VNCHOST!:!VNCPORT!
exit /b 0

:pause
rem Skipped when QEMUBAT_NO_PAUSE is set, for scripted runs.
if not defined QEMUBAT_NO_PAUSE pause
exit /b 0

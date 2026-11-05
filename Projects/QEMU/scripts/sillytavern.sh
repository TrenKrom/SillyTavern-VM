#!/usr/bin/env bash

QEMU_EXEC='/usr/bin/qemu-system-x86_64'
QEMU_IMG_EXEC='/usr/bin/qemu-img'
NETCAT_EXEC='/usr/bin/busybox nc'
SSH_EXEC='/usr/bin/ssh'

BASE_DIR="${XDG_PROJECTS_DIR:-${HOME}/Projects}/QEMU/images"
BASE_FILE='generic_alpine-3.24.1-x86_64-uefi-cloudinit-r0.qcow2'
BASE_PATH="${BASE_DIR}/${BASE_FILE}"

IMG_DIR="${XDG_PROJECTS_DIR:-${HOME}/Projects}/QEMU/overlays"
IMG_FILE='sillytavern.qcow2'
IMG_PATH="${IMG_DIR}/${IMG_FILE}"

#test -f "${1}" && test -r "${1}" && IMG_PATH="${1}"
test "${1}" && IMG_PATH="${1}"

BIOS_IMG='/usr/share/edk2/x64/OVMF.4m.fd'

#SSH_CONFIG=$(< "${HOME}/.ssh/config.d/sillytavern.conf")
SSH_CONFIG=$(${SSH_EXEC} -G sillytavern)
#SSH_CONFIG="${SSH_CONFIG,,}"
SSH_PORT="${SSH_CONFIG#*port }"
SSH_PORT="${SSH_PORT%%[[:space:]]*}"

HTTP_IP=10.0.2.2
HTTP_PORT=8888
HTTP_URL="http://${HTTP_IP}:${HTTP_PORT}/SillyTavern"

CHARDEV_PATH="${XDG_RUNTIME_DIR}/qemu-monitor-sillytavern.sock"

QEMU_ARGS=(
	'-machine' 'q35'									# Standard PC (Q35 + ICH9, 2009)
	'-bios' "${BIOS_IMG}"									# Use UEFI firmware
	'-cpu' 'host'										# Mimic host CPU
	'-smp' '2'										# Allocate 2 cores to VM
	'-m' '2G'										# Allocate 2GB memory
	'-boot' 'c'										# Boot from first hard drive
	'-accel' 'kvm'										# Enable KVM acceleration
	'-display' 'none'									# Set display mode, none if using SSH, SDL for GUI
	'-daemonize'										# Run as daemon
	#'-nographic'										# Console in terminal w/ `console=ttyS0` kernel parameter
	'-nic' "user,hostfwd=tcp:127.0.0.1:${SSH_PORT}-10.0.2.15:22"				# host port 22222 -> guest port 22 for ssh/sshfs
	'-smbios' "type=1,serial=ds=nocloud;s=${HTTP_URL}"					# Configure cloud image via HTTP server running on host
	#'-smbios' "type=11,value=cloud-init:ds=nocloud;s=${HTTP_URL}"
	'-chardev' "socket,id=char0,path=${CHARDEV_PATH},server=on,wait=off"			# Create a character device as a unix socket
	'-mon' 'chardev=char0,mode=control,pretty=on'						# Enable control mode and pretty-printing
	)

test -S "${CHARDEV_PATH}" && printf '{"execute": "qmp_capabilities"} {"execute": "system_powerdown"}' | ${NETCAT_EXEC} "local:${CHARDEV_PATH}" && exit 0
test ! -f "${IMG_PATH}" && test ! -w "${BASE_PATH}" && ${QEMU_IMG_EXEC} create -f qcow2 -b "${BASE_PATH}" -B qcow2 "${IMG_PATH}" "${2:-2G}"

exec "${QEMU_EXEC}" "${QEMU_ARGS[@]}" "${IMG_PATH}"

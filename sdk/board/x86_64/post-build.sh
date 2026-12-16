#!/bin/sh
# Board (x86_64/UEFI) post-build: install the GRUB config and an initial
# grub environment block onto the ESP image tree that grub2 populated.
set -e
BOARD_DIR="$(dirname "$0")"
EFI_BOOT="${BINARIES_DIR}/efi-part/EFI/BOOT"

[ -d "${EFI_BOOT}" ] || exit 0

cp -f "${BOARD_DIR}/grub.cfg" "${EFI_BOOT}/grub.cfg"

# Seed the grub environment so RAUC has A/B state to update and grub.cfg can
# count boot attempts: save_env only rewrites an existing block, so it is
# written here directly, without needing grub-editenv on the build host. The
# format is GRUB's: a signature, the variables, and "#" up to 1024 bytes.
if [ ! -f "${EFI_BOOT}/grubenv" ]; then
	{
		printf '# GRUB Environment Block\n'
		printf 'ORDER=A B\nA_OK=1\nB_OK=1\nA_TRY=0\nB_TRY=0\n'
		head -c 1024 /dev/zero | tr '\0' '#'
	} | head -c 1024 > "${EFI_BOOT}/grubenv"
fi

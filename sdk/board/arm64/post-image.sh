#!/bin/sh
# Board (arm64/UEFI) post-image: assemble the A/B GPT disk image with
# genimage. Runs with the Buildroot top dir as CWD (like board/aarch64-efi).
set -e
BOARD_DIR="$(dirname "$0")"

cp "${BOARD_DIR}/genimage.cfg" "${BINARIES_DIR}/genimage.cfg"
support/scripts/genimage.sh -c "${BINARIES_DIR}/genimage.cfg"

# Name the artifact per target and write SHA256SUMS.
sh "${BOARD_DIR}/../common/post-image-finalize.sh" "${BINARIES_DIR}" "arm64"

# A signed update bundle, when a signing key is given.
sh "${BOARD_DIR}/../common/make-bundle.sh" "${BINARIES_DIR}" "arm64"

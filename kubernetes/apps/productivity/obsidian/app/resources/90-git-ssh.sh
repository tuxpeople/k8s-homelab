#!/usr/bin/with-contenv bash
# shellcheck shell=bash
# linuxserver custom-cont-init: runs as root on every container start.
# Secret volumes are root-owned, but ssh refuses keys that abc cannot own
# with mode 600, so copy them into abc's HOME (/config) here.
set -euo pipefail

SRC=/secrets/obsidian-git
DST=/config/.ssh

mkdir -p "${DST}"
chown abc:abc "${DST}"
chmod 700 "${DST}"

install -m 600 -o abc -g abc "${SRC}/id_ed25519" "${DST}/id_obsidian_git"
install -m 644 -o abc -g abc "${SRC}/known_hosts" "${DST}/known_hosts_obsidian_git"

# Global git config for abc (HOME=/config); only touches these keys.
as_abc() { s6-setuidgid abc env HOME=/config "$@"; }
as_abc git config --global core.sshCommand \
  "ssh -i ${DST}/id_obsidian_git -o IdentitiesOnly=yes -o UserKnownHostsFile=${DST}/known_hosts_obsidian_git -o StrictHostKeyChecking=yes"
as_abc git config --global user.name "Obsidian (k8s)"
as_abc git config --global user.email "$(cat "${SRC}/user_email")"

echo "**** obsidian-git: ssh key and git config installed ****"

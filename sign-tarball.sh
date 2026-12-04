#!/usr/bin/env bash
set -euo pipefail

usage() {
    cat <<'EOF'
Usage: sign-tarball.sh TARBALL [GPG_KEY]

Create a detached binary signature at TARBALL.sig.
Uses GPG's default signing key unless GPG_KEY (fingerprint, key ID, or
email address) or the GPG_KEY environment variable is provided.
GPG may prompt for your key's passphrase through pinentry.

Example:
  sign-tarball.sh release.tar.gz
  sign-tarball.sh release.tar.gz your@email.com

Verify:
  gpg --verify release.tar.gz.sig release.tar.gz
EOF
}

if [[ ${1:-} == --help || ${1:-} == -h ]]; then
    usage
    exit 0
fi
if (( $# < 1 || $# > 2 )); then
    usage >&2
    exit 2
fi
if ! command -v gpg >/dev/null 2>&1; then
    echo "Error: gpg is required. Install GnuPG first." >&2
    exit 1
fi

# Prefix relative paths so names beginning with '-' are safe for GPG.
tarball=$1
[[ $tarball == /* ]] || tarball="./$tarball"
if [[ ! -f $tarball || ! -r $tarball ]]; then
    echo "Error: tarball is not a readable file: $1" >&2
    exit 1
fi
signature="${tarball}.sig"
if [[ -e $signature || -L $signature ]]; then
    echo "Error: signature already exists: $signature" >&2
    exit 1
fi

key=${2:-${GPG_KEY:-}}
args=(--no-armor --detach-sign --output "$signature")
[[ -z $key ]] || args+=(--local-user "$key")
if [[ -t 0 ]]; then
    GPG_TTY=$(tty)
    export GPG_TTY
fi
gpg "${args[@]}" -- "$tarball"
printf 'Signature created: %s\n' "$signature"

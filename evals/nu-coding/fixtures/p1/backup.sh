#!/bin/sh
# Usage: backup.sh <source-dir> <dest-dir> [days]
# Archives the files under <source-dir> modified in the last [days] days
# (default 7) into <dest-dir>/backup-<stamp>.tar.gz, writes a manifest next
# to it, and prints the archive's path.
set -eu

src="$1"
dest="$2"
days="${3:-7}"

[ -d "$src" ] || { echo "error: $src is not a directory" >&2; exit 1; }
mkdir -p "$dest"

stamp="$(date +%Y%m%d-%H%M%S)"
list="$(mktemp)"
trap 'rm -f "$list"' EXIT

find "$src" -type f -mtime "-$days" > "$list"
count="$(wc -l < "$list" | tr -d ' ')"
if [ "$count" -eq 0 ]; then
    echo "nothing to back up"
    exit 0
fi

tar -czf "$dest/backup-$stamp.tar.gz" -T "$list"
{
    echo "files: $count"
    echo "source: $src"
    cat "$list"
} > "$dest/backup-$stamp.manifest"
echo "$dest/backup-$stamp.tar.gz"

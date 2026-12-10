#!/usr/bin/env bash
# Frees space on the ESP for lanzaboote, which only collects garbage after
# installing and so fails on a full ESP. Keeps the newest $KEEP generations'
# boot entries and the kernels and initrds they reference, removes the rest.
# Dry run unless --delete is given: sudo scripts/clean-initrds.sh [--delete]
set -euo pipefail
KEEP=${KEEP:-3}
ESP=/boot
LINUX=$ESP/EFI/Linux
NIXOS=$ESP/EFI/nixos

df -h $ESP
echo
du -sh $ESP/EFI/* 2>/dev/null
echo

mapfile -t gens < <(ls $LINUX | sed -nE 's/^nixos-generation-([0-9]+).*\.efi$/\1/p' | sort -un)
keep=("${gens[@]: -$KEEP}")
echo "generations on ESP: ${gens[*]}"
echo "keeping: ${keep[*]}"
echo

declare -A wanted
for g in "${keep[@]}"; do
  for stub in $LINUX/nixos-generation-$g-*.efi $LINUX/nixos-generation-$g.efi; do
    [ -e "$stub" ] || continue
    wanted[$(basename "$stub")]=1
    while read -r f; do wanted[$f]=1; done < <({ strings -e l "$stub"; strings "$stub"; } | grep -oE '(kernel|initrd)-[^\\/ ]+\.efi' | sort -u)
  done
done

remove=()
for f in $LINUX/nixos-generation-*.efi $NIXOS/*; do
  [ -e "$f" ] || continue
  [ -n "${wanted[$(basename "$f")]:-}" ] || remove+=("$f")
done

kept_files=$(ls $NIXOS | while read -r f; do [ -n "${wanted[$f]:-}" ] && echo "$f"; done | wc -l)
echo "files in $NIXOS referenced by kept generations: $kept_files"
if [ "$kept_files" -eq 0 ]; then
  echo "found no kernel/initrd references in the kept stubs; refusing to delete anything" >&2
  exit 1
fi

echo "would remove ${#remove[@]} files:"
du -ch "${remove[@]}" 2>/dev/null | tail -1
printf '  %s\n' "${remove[@]}"

if [ "${1:-}" = --delete ]; then
  rm -v -- "${remove[@]}"
  echo
  df -h $ESP
fi

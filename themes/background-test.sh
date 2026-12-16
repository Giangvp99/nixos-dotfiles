#!/bin/sh
cd "$(dirname "$0")" || exit 1
for dir in ./*/; do
  [ -f "${dir}default.nix" ] || continue
  url=$(sed -n 's/^[[:space:]]*backgroundUrl = "\([^"]*\)";.*/\1/p' "${dir}default.nix")
  if curl --output /dev/null --silent --head --fail -- "$url"; then
    printf '%s background successfully downloads\n' "$dir"
  else
    printf '\033[0;31m%s background download fails\033[0m\n' "$dir"
  fi
done

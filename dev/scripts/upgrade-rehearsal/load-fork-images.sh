#!/usr/bin/env bash
# Consume the three extracted Actions artifacts, including on an offline host without Git.
set -euo pipefail

verify_only=false
if [[ ${1:-} == --verify-only ]]; then
  verify_only=true
  shift
fi
if [[ $# != 2 || ! ${2:-} =~ ^[0-9a-f]{40}$ ]]; then
  echo 'Usage: load-fork-images.sh [--verify-only] ARTIFACT_DIRECTORY FULL_COMMIT_SHA' >&2
  exit 2
fi
cd -- "$1"
expected=$2
version=3.37.0
archives=()

# docker load can replace an existing tag. Validate the entire set before touching Docker.
for service in langwatch langwatch_nlp langevals; do
  directory="$service-self-hosted-$version"
  archive="$service-$version.tar.gz"
  (
    cd "$directory"
    for file in SOURCE_COMMIT SHA256SUMS "$archive"; do
      [[ -f $file && -s $file ]] || { echo "Missing or empty $directory/$file" >&2; exit 1; }
    done
    [[ $(<SOURCE_COMMIT) == "$expected" ]] || { echo "Wrong commit for $archive" >&2; exit 1; }
    checksum=$(sha256sum "$archive")
    [[ $checksum == "$(<SHA256SUMS)" ]] || { echo "Checksum mismatch for $archive" >&2; exit 1; }
    printf 'Verified %s from %s\n' "$checksum" "$expected"
  )
  archives+=("$directory/$archive")
done
if [[ $verify_only == true ]]; then exit 0; fi
for archive in "${archives[@]}"; do
  docker load -i "$archive"
done
docker image inspect --format '{{.Id}}' "langwatch-fork:$version" \
  "langwatch-fork-langwatch_nlp:$version" "langwatch-fork-langevals:$version"

#!/usr/bin/env bash
# Builds the images of the five services from this branch, with the tags that src/app/docker-compose.ddot.yml uses.
# Usage: out/compose/build.sh [tag, default: 1.6.3-ddot-compose]
set -euo pipefail
TAG=${1:-1.6.3-ddot-compose}
cd "$(dirname "$0")/../../src"
for svc in checkout catalog cart orders ui; do
  echo "Building retail-store-sample-$svc:$TAG"
  docker build -q -t "retail-store-sample-$svc:$TAG" "$svc"
done

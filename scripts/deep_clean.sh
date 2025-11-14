#!/usr/bin/env bash
set -euo pipefail

if [ -z "${PX4_PROJECT_ROOT:-}" ]; then
  echo "Error: PX4_PROJECT_ROOT is not set. Source scripts/setup.bash first or set PX4_PROJECT_ROOT." >&2
  exit 1
fi

cd "$PX4_PROJECT_ROOT"

echo "This will perform a deep clean of PX4 build artifacts under: $PX4_PROJECT_ROOT/build"
echo
echo "Existing build directories:"
ls -1 build || true
echo
read -p "Remove all build directories under $PX4_PROJECT_ROOT/build ? [y/N] " ans
if [[ "$ans" =~ ^[Yy]$ ]]; then
  echo "Removing build/* ..."
  rm -rf build/*
else
  read -p "Enter a specific build directory name to remove (or leave empty to skip): " subdir
  if [ -n "$subdir" ]; then
    if [ -d "build/$subdir" ]; then
      rm -rf "build/$subdir"
      echo "Removed build/$subdir"
    else
      echo "Directory build/$subdir not found, skipping." >&2
    fi
  else
    echo "Skipping build directory removal."
  fi
fi

echo
read -p "Run conservative submodule cleanup (remove ignored files inside submodules) and re-sync submodules? [y/N] " ans2
if [[ "$ans2" =~ ^[Yy]$ ]]; then
  echo "Cleaning submodules (git clean -dX --force) and updating..."
  git submodule foreach --quiet --recursive git clean -dX --force || true
  git submodule update --quiet --init --recursive --force || true
  git submodule sync --recursive || true
  git submodule update --init --recursive --force --jobs 4 || true
else
  echo "Skipping submodule cleanup."
fi

echo
read -p "Clear ccache? (this will delete cached compile results) [y/N] " ans3
if [[ "$ans3" =~ ^[Yy]$ ]]; then
  if command -v ccache >/dev/null 2>&1; then
    echo "Clearing ccache..."
    ccache --clear || true
  else
    echo "ccache not installed or not in PATH; removing ~/.ccache if present..."
    rm -rf "$HOME/.ccache" || true
  fi
else
  echo "Skipping ccache clear."
fi

echo
echo "Deep clean completed. You can now re-run your build, e.g. ./scripts/make.bash or make <target>."

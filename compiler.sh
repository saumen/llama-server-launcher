#!/usr/bin/env bash
# should be executed in DGX Spark
set -euo pipefail

# Configuration ---------------------------------------------------------- #
# First release tag with NemoChonk support (PR #35028, merged 2026-12-17) is
# b13465 (2026-12-18); v1.2.0 (2026-12-16) predates it. Later `master` builds
# also work. Override with a tag, SHA, or branch.
LLAMA_CPP_TAG="${LLAMA_CPP_TAG:-b13465}"
BASE_DIR="${HOME}/workspace/github/ggml-org"

# Ensure CUDA is on PATH (not set in SSH login by default)
export PATH="/usr/local/cuda/bin:${PATH}"
if [ -n "${LD_LIBRARY_PATH:-}" ]; then
    export LD_LIBRARY_PATH="/usr/local/cuda/lib64:${LD_LIBRARY_PATH}"
else
    export LD_LIBRARY_PATH="/usr/local/cuda/lib64"
fi

# Build directory -------------------------------------------------------- #
today="$(date +%Y-%m-%d)"
tag="${LLAMA_CPP_TAG#v}"          # strip leading 'v' for dir name
build_dir="${BASE_DIR}/${today}-${tag}"
mkdir -p "${build_dir}" || {
    echo "Error: could not create '${build_dir}'"; exit 1; }
cd "${build_dir}" || {
    echo "Error: could not enter '${build_dir}'"; exit 1; }

# Clone / checkout llama.cpp --------------------------------------------- #
if [ -d "llama.cpp/.git" ]; then
    cd llama.cpp
    git fetch --all --tags --prune
    # Branch refs (e.g. master): reset the local branch to origin/, or checkout
    # reuses the stale local branch. Tags/SHAs have no origin/<ref>: plain checkout.
    if [ "${LLAMA_CPP_TAG}" != "HEAD" ] && git show-ref --verify --quiet "refs/remotes/origin/${LLAMA_CPP_TAG}"; then
        git checkout -B "${LLAMA_CPP_TAG}" "origin/${LLAMA_CPP_TAG}" || {
            echo "Error: git checkout ${LLAMA_CPP_TAG} failed"; exit 1; }
    else
        git checkout "${LLAMA_CPP_TAG}" || {
            echo "Error: git checkout ${LLAMA_CPP_TAG} failed"; exit 1; }
    fi
    cd ..
else
    git clone https://github.com/ggml-org/llama.cpp || {
        echo "Error: git clone failed"; exit 1; }
    cd llama.cpp
    git checkout "${LLAMA_CPP_TAG}" || {
        echo "Error: git checkout ${LLAMA_CPP_TAG} failed"; exit 1; }
    cd ..
fi

# Build ------------------------------------------------------------------ #
cmake -S llama.cpp -B llama.cpp/build \
    -DBUILD_SHARED_LIBS=OFF \
    -DGGML_CUDA=ON || { echo "Error: cmake configure failed"; exit 1; }

cmake --build llama.cpp/build \
    --config Release \
    -j \
    --clean-first \
    --target llama-cli llama-server llama-gguf-split || {
        echo "Error: build failed"; exit 1; }

# Copy binaries ---------------------------------------------------------- #
cp llama.cpp/build/bin/llama-* llama.cpp || {
    echo "Error: cp build artifacts failed"; exit 1; }

cd - || { echo "Error: could not return to previous directory"; exit 1; }

realpath "${build_dir}/llama.cpp"

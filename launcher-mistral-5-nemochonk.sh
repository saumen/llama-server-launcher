#!/bin/bash

# Mistral 5 Nano (NemoChonk 95B) on DGX Spark, UD-Q4_K_XL preset.
# https://unsloth.ai/docs/models/mistral-5-nemochonk#run-mistral-nemochonk-in-llama.cpp
# https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md
# This script does not stop other servers.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Layered env: the subdir file sources the base .env.launcher, then overrides
# LLAMA_SERVER_BIN with a NemoChonk-capable (b13465+) build. See
# launchers/mistral-5-nemochonk/README.md (Server requirement & build).
# shellcheck disable=SC1090,SC1091
if [ -f "${SCRIPT_DIR}/launchers/mistral-5-nemochonk/.env.launcher" ]; then
	source "${SCRIPT_DIR}/launchers/mistral-5-nemochonk/.env.launcher"
fi

DATE=$(date +%Y-%m-%d)
PORT=8890

log_dir="/tmp/${DATE}-llama-mistral-5-nemochonk"
mkdir -p "${log_dir}"
preset='mistral-5-nemochonk-catalog'

# Download the preset's files on first run if any are missing.
# MODEL_DIR must match the absolute paths in mistral-5-nemochonk-catalog.ini.
MODEL_DIR="/home/saumen/.cache/huggingface/hub/unsloth/NemoChonk-Nano-95B-A7B-Preview-GGUF"
model_files=(
	"UD-Q4_K_XL/NemoChonk-Nano-95B-A7B-Preview-UD-Q4_K_XL-00001-of-00002.gguf"
	"UD-Q4_K_XL/NemoChonk-Nano-95B-A7B-Preview-UD-Q4_K_XL-00002-of-00002.gguf"
	"mmproj-F16.gguf"
	"mtp-NemoChonk-Nano-95B-A7B-Preview-Q8_0.gguf"
)
missing=()
for f in "${model_files[@]}"; do
	[ -f "${MODEL_DIR}/${f}" ] || missing+=( "${f}" )
done
if [ "${#missing[@]}" -gt 0 ]; then
	echo "Missing model files: ${missing[*]}"
	if ! command -v hf >/dev/null; then
		echo "Error: 'hf' not found on PATH; install huggingface_hub CLI before starting." >&2
		exit 1
	fi
	hf download unsloth/NemoChonk-Nano-95B-A7B-Preview-GGUF "${model_files[@]}" --local-dir "${MODEL_DIR}"
fi

echo "LLAMA_SERVER_BIN = ${LLAMA_SERVER_BIN}"

# Prune cache
echo "Pruning cache ..."
sync
echo 3 | sudo tee /proc/sys/vm/drop_caches

# Start the server
"${LLAMA_SERVER_BIN}" \
	--models-preset "$SCRIPT_DIR/launchers/mistral-5-nemochonk/${preset}.ini" \
	--host 0.0.0.0 \
	--port "${PORT}" \
	--models-max 1 \
	--parallel 2 \
	--kv-unified \
	--kv-unified-per-slot 262144 \
	--cache-ram 4096 \
	--flash-attn on \
	--cont-batching \
	--jinja \
	--reasoning-preserve \
	--gpu-layers all \
	--gpu-layers-draft all \
	--device CUDA0 \
	--spec-draft-device CUDA0 \
	--image-min-tokens 1024 \
	--metrics \
	--log-colors on \
	--log-timestamps \
	--log-file "${log_dir}/${preset}.log"

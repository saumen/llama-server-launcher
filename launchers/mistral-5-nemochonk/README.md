# MEMORY

## Catalog presets (mistral-5-nemochonk-catalog.ini)

One preset inherits from base `[ * ]` defaults (`ctx-size=262144`, `cache-type-k=q8_0`, `cache-type-v=q8_0`,
`temperature=1.0`, `top-p=1.0`, `top-k=0`, `min-p=0.005`, `chat-template-kwargs={"reasoning_effort": "high"}`,
`spec-type=draft-mtp`, `model-draft=mtp-NemoChonk-Nano-95B-A7B-Preview-Q8_0.gguf`, `spec-draft-n-max=1`,
`spec-draft-n-ubatch=64`).

| Preset | Alias | Quant | File |
| --- | --- | --- | --- |
| UD-Q4_K_XL | `mistral-5-nano` | UD-Q4_K_XL | `UD-Q4_K_XL/NemoChonk-Nano-95B-A7B-Preview-UD-Q4_K_XL-00001-of-00002.gguf` (2 shards) |

Vision projector: `mmproj-F16.gguf` (Unsloth also ships `mmproj-BF16.gguf`).

## Chat template (custom, tool-aware)

The launcher passes `--jinja --chat-template-file .../nemochonk_tools.jinja --reasoning-preserve`
(server level, single preset). The template is vendored from
[NielsRogge/harbor-hf-jobs](https://github.com/NielsRogge/harbor-hf-jobs/blob/main/harbor_hf/templates/nemochonk_tools.jinja)
(upstream git blob `f4c215fee55d575c85f5ae2bf343b1cfb6306db1`, 1579 bytes) **with one local patch**:
the assistant branch now emits `[THINK]` + `message['reasoning_content']` + `[/THINK]` before the
content, as the GGUF's built-in template does. The upstream version emits only `text(content)` and
drops `reasoning_content`, which made `--reasoning-preserve` a no-op. The patched file's git blob is
`a4b6bd23b0cf313d54dbc183951bd6eb3ff4fc03`. Do not re-vendor over the patch without re-applying it;
if upstream changes, diff against `f4c215f…` and re-apply. The `nemochonk_tools_max.jinja` sibling
only differs in defaulting `reasoning_effort` to `max` — not used here; effort `high` is set via
`chat-template-kwargs` in the INI.

Why this template plus the patch: on 24 Dec 2026 Daniel Han / Niels Rogge traced apparent 3–4x
overthinking of the UD GGUFs vs vLLM to reasoning being dropped from history each turn
(`preserve_thinking` handling), not to the quants, which are lossless MXFP4 conversions. With the
patch, `--reasoning-preserve` is meaningful: prior `reasoning_content` is re-emitted as `[THINK]`
on each turn. The template reads `reasoning_effort` (low/high/max, default `high`); do not set
`reasoning = on/off` in the INI — that flag is for Qwen-style thinking control.

## Server requirement & build

The `nemochonk` architecture (PR #35028) was merged 2026-12-17, after the `v1.2.0`
tag (2026-12-16). Builds from `v1.2.0` or earlier fail with
`unknown model architecture: 'nemochonk'`. The first release tag with support is
`b13465` (2026-12-18; also includes the MTP PR #35052). Any later `master` build works too.

Build it on DGX Spark from the repo root:

```bash
LLAMA_CPP_TAG=b13465 bash compiler.sh
```

The override is set to the `2026-12-24-b13465` build. If you rebuild, update the date in
`launchers/mistral-5-nemochonk/.env.launcher` to match the date `compiler.sh` printed.

Env layering: `launcher-mistral-5-nemochonk.sh` sources only
`launchers/mistral-5-nemochonk/.env.launcher`, which sources the base
`.env.launcher` (HF dirs, `LLAMA_CACHE`) and then overrides `LLAMA_SERVER_BIN`
with the `b13465` build above. No pinned Unsloth build, unlike Inkling 2 Mini.

## Speculation (MTP Q8_0)

The MTP head is a separate file, `mtp-NemoChonk-Nano-95B-A7B-Preview-Q8_0.gguf` (3.53 GB),
not embedded in the main GGUF. The catalog sets `spec-type = draft-mtp`, `model-draft` to that
file, `spec-draft-n-max = 1`, and `spec-draft-n-ubatch = 64` — tuned on build b13642
([FlorinAndrei gist](https://gist.github.com/FlorinAndrei/9b88c2da3ad984999b54678fd8a13425),
83–92 tok/s vs 78–82 without the draft). The launcher offloads the draft with
`--gpu-layers-draft all --spec-draft-device CUDA0`. Unsloth's llama.cpp example sets no MTP
flags. If the DGX build refuses the drafter, remove the four spec keys from the INI and the
two draft flags from the launcher.

## Server flags

`launcher-mistral-5-nemochonk.sh` sets the port (8890), GPU offload, log path, and the
custom template. The script does not stop other servers. `--models-max 1` exposes the single
preset.

## Download

The launcher checks for the four files below and runs this download automatically if any are missing
(`MODEL_DIR` in the script must match the absolute paths in the catalog). Run it manually only to
pre-fetch. The preset paths are absolute, in the flat `--local-dir` layout. Downloading to the HF
cache snapshot layout does not load.

```bash
hf download unsloth/NemoChonk-Nano-95B-A7B-Preview-GGUF \
    UD-Q4_K_XL/NemoChonk-Nano-95B-A7B-Preview-UD-Q4_K_XL-00001-of-00002.gguf \
    UD-Q4_K_XL/NemoChonk-Nano-95B-A7B-Preview-UD-Q4_K_XL-00002-of-00002.gguf \
    mmproj-F16.gguf \
    mtp-NemoChonk-Nano-95B-A7B-Preview-Q8_0.gguf \
    --local-dir /home/saumen/.cache/huggingface/hub/unsloth/NemoChonk-Nano-95B-A7B-Preview-GGUF
```

UD-Q4_K_XL is 53.38 GB and needs ~64 GB of memory. Unsloth's llama.cpp example uses a 32K
context; this catalog uses 262144. The model supports 1,048,576 tokens.

## Paths

INI paths are absolute. They use the flat Unsloth cache layout:

`/home/saumen/.cache/huggingface/hub/unsloth/NemoChonk-Nano-95B-A7B-Preview-GGUF/`

The `chat-template-file` path is resolved by the launcher from `SCRIPT_DIR`, not from the INI,
so it survives moving the repo.

## Read as needed

- [Unsloth Mistral 5 NemoChonk guide](https://unsloth.ai/docs/models/mistral-5-nemochonk)
- [unsloth/NemoChonk-Nano-95B-A7B-Preview-GGUF](https://huggingface.co/unsloth/NemoChonk-Nano-95B-A7B-Preview-GGUF)
- [NielsRogge nemochonk_tools.jinja](https://github.com/NielsRogge/harbor-hf-jobs/blob/main/harbor_hf/templates/nemochonk_tools.jinja)
- [Daniel Han post on the overthinking correction](https://x.com/danielhanchen/status/2136129345462911311)

# MEMORY

## Catalog presets (mistral-5-nemochonk-catalog.ini)

One preset inherits from base `[ * ]` defaults (`ctx-size=524288` (unified KV pool, two
parallel slots capped at 262144 tokens each via `--kv-unified-per-slot`), `cache-type-k=q8_0`, `cache-type-v=q8_0`,
`temperature=1.0`, `top-p=1.0`, `top-k=0`, `min-p=0.005`, `chat-template-kwargs={"reasoning_effort": "high"}`,
`spec-type=draft-mtp`, `spec-draft-n-max=1`, `spec-draft-n-ubatch=64`).

| Preset | Alias | Quant | File |
| --- | --- | --- | --- |
| UD-Q4_K_XL | `mistral-5-nano` | UD-Q4_K_XL | `UD-Q4_K_XL/NemoChonk-Nano-95B-A7B-Preview-UD-Q4_K_XL-00001-of-00002.gguf` (2 shards) |

Vision projector: `mmproj-F16.gguf` (Unsloth also ships `mmproj-BF16.gguf`).

## Chat template (built-in)

The launcher passes only `--jinja --reasoning-preserve` (server level, single preset). No
`--chat-template-file`: the GGUF's built-in template is used. It reads `reasoning_effort`
(low/high/max, default `high`, set via `chat-template-kwargs` in the INI) and emits
`reasoning_content` as `[THINK]…[/THINK]`, so `--reasoning-preserve` re-emits prior reasoning
on each turn — the llama.cpp equivalent of vLLM `preserve_thinking=True`. Do not set
`reasoning = on/off` in the INI; that flag is for Qwen-style thinking control.

The vendored `nemochonk_tools.jinja` override (NielsRogge `harbor-hf-jobs`) was dropped: it
stripped `reasoning_content` from history, biasing llama.cpp benchmarks vs vLLM
(DeepSWE 54.5% vs 71.2%; 72.2% with the built-in template). See Unsloth's
[HF Local LLM Leaderboard Incorrect Benchmarking](https://unsloth.ai/docs/models/mistral-5-nemochonk#hf-local-llm-leaderboard-incorrect-benchmarking).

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

## Speculation (MTP Q8_0) — restored

Speculative decoding is restored: the four spec keys (`spec-type`, `model-draft`, `spec-draft-n-max`,
`spec-draft-n-ubatch`) are in the INI and `--gpu-layers-draft all` / `--spec-draft-device CUDA0` are in the
launcher. Current values: `spec-type = draft-mtp`, `model-draft` is the separate Q8_0 file
`mtp-NemoChonk-Nano-95B-A7B-Preview-Q8_0.gguf` (3.53 GB, not embedded in the main GGUF),
`spec-draft-n-max = 1`, `spec-draft-n-ubatch = 64`. The drafter file is in the launcher download list.
MTP was dropped 2026-12-25 to measure plain decode speed and restored with the 524288-token
unified KV pool, per-slot cap 262144 (46 KV batch retries in the 2026-12-25 log, when `--parallel`
was auto and `kv_unified` shared one 262144-token pool across four slots without a per-slot cap).
No `--fit*` flags are used: `--gpu-layers all` and
`--ctx-size` are explicit, so `--fit` would not override them, and the memory budget is known
(~100 GB of 128 GB unified with vLLM). `--cache-ram` is 4096 MiB (unified memory, not host RAM).

### Observed acceptance (n-max = 1 vs n-max = 3)

Read from `GET /metrics?model=mistral-5-nano` on the DGX (plain `/metrics` returns 400
"model name is missing" in router mode), cross-checked against the per-task
`draft acceptance = …` lines in `/tmp/<date>-llama-mistral-5-nemochonk/mistral-5-nemochonk-catalog.log`.
Counters reset on model reload, and the workloads differ, so compare **ratios and per-position
rates only — not raw cumulative counter totals**.

| Measure | n-max = 1, vendored template (2026-12-25T02:05:32-08:00) | n-max = 3, built-in template (2026-12-25T02:21:47-08:00) |
| --- | --- | --- |
| Overall acceptance (accepted / draft tokens) | **66.13%** | **46.13%** |
| Accepted per verification step | 0.66 | 1.38 |
| Position 0 acceptance | 66.13% (only position) | 67.52% |
| Position 1 acceptance | — | 43.35% |
| Position 2 acceptance | — | 27.51% |

Notes: both captures on build b13465, `temperature = 1.0`, `spec-draft-n-ubatch = 64`. Per-position
rates divide the per-position accepted counter by `spec_decode_num_drafts_total`; at n-max = 3,
`spec_decode_num_draft_tokens_total` was exactly `3 ×` drafts, so every verification step generated
all 3 positions. The n-max = 3 capture is a small sample (1,407 drafts, 6 completed log tasks,
per-task acceptance 0.39–0.66) — re-capture after more traffic before trusting it. The template
change is a confound between the two captures. The per-position decay above (67.52% / 43.35% /
27.51%) is from our n-max = 3 capture, not from the gist. FlorinAndrei's b13642 tuning reports
aggregate acceptance only: ~50% at n-max = 1 and 20–32% at n-max = 3.

## Server flags

`launcher-mistral-5-nemochonk.sh` sets the port (8890), GPU offload, log path, and
`--jinja --reasoning-preserve` for the built-in template. The script does not stop other
servers. `--models-max 1` exposes the single preset.

## Download

The launcher checks for the three files below and runs this download automatically if any are missing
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
context; this catalog uses a unified KV pool of 524288 tokens with a per-slot cap of 262144
(`--kv-unified --kv-unified-per-slot 262144`, two parallel slots). The model supports 1,048,576 tokens.

## Paths

INI paths are absolute. They use the flat Unsloth cache layout:

`/home/saumen/.cache/huggingface/hub/unsloth/NemoChonk-Nano-95B-A7B-Preview-GGUF/`

No chat-template file is shipped: the GGUF's built-in template is used.

## Read as needed

- [Unsloth Mistral 5 NemoChonk guide](https://unsloth.ai/docs/models/mistral-5-nemochonk)
- [unsloth/NemoChonk-Nano-95B-A7B-Preview-GGUF](https://huggingface.co/unsloth/NemoChonk-Nano-95B-A7B-Preview-GGUF)
- [Daniel Han post on the overthinking correction](https://x.com/danielhanchen/status/2136129345462911311)

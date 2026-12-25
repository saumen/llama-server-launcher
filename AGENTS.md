# llama-server-launcher — Repository Guidelines

## Documentation & File Purposes

This project uses multiple markdown files, each with a distinct audience and scope. Do not duplicate content across
them.

| File | Audience | Scope |
| --- | --- | --- |
| [`README.md`](README.md) | End users | Setup, workspace layout, workflow, feature usage |
| `AGENTS.md` (this file) | Developers & AI assistants | Project structure, conventions, development guidance |
| [`launchers/qwen3.6-mtp/README.md`](launchers/qwen3.6-mtp/README.md) | Developers | Qwen3.6 catalog preset memory: config values, inheritance, trial notes |
| [`launchers/qwen3.6-mtp/docs/qwen3.6-recommendations.md`](launchers/qwen3.6-mtp/docs/qwen3.6-recommendations.md) | Developers | Cached official Qwen3.6 recommended settings from HuggingFace |
| [`launchers/qwen3.8-mtp/README.md`](launchers/qwen3.8-mtp/README.md) | Developers | Qwen3.8 catalog preset memory: config values, per-mode settings |
| [`launchers/inkling-2-mini/README.md`](launchers/inkling-2-mini/README.md) | Developers | Inkling 2 Mini catalog memory: binary, DSpark, paths |
| [`launchers/mistral-5-nemochonk/README.md`](launchers/mistral-5-nemochonk/README.md) | Developers | Mistral 5 NemoChonk catalog memory: built-in template, MTP draft-mtp n-max=1, paths |
| [`launchers/mistral-5-nemochonk/benchmark-report.md`](launchers/mistral-5-nemochonk/benchmark-report.md) | Developers | Mistral 5 NemoChonk decode and prompt speed measurements |
| [`launchers/qwen-hybrid/qwen-hybrid-catalog.ini`](launchers/qwen-hybrid/qwen-hybrid-catalog.ini) | Developers | Hybrid catalog: combined Qwen3.6 + Qwen3.8 presets + base defaults |
| [`.markdownlint.json`](.markdownlint.json) | All developers | Markdown lint config: line length 120, compact style, allowed `<br/>` |

**Rule:** Put user-facing setup and usage content in README. Put developer and AI guidance (standards, conventions,
  structure) here.
Keep Qwen3.6 routing notes in `launchers/qwen3.6-mtp/docs/`.

## Project Structure & Module Organization

```text
llama-server-launcher/
├── .env.launcher.example      # Template for .env.launcher (set LLAMA_SERVER_BIN)
├── .env.launcher              # Git-ignored. Actual server binary path.
├── .gitignore                 # Ignores .env.launcher
├── .markdownlint.json         # Markdown lint configuration
├── README.md                  # User-facing documentation
├── AGENTS.md                  # This file — developer/AI guidelines
├── launcher-qwen3.6.sh        # Root launcher: Qwen3.6 MTP server on port 8036
├── launcher-qwen3.8.sh        # Root launcher: Qwen3.8-27B MTP server on port 8888
├── launcher-qwen-hybrid.sh    # Root launcher: hybrid Qwen3.6+Qwen3.8 server on port 8888
├── launcher-qwen3.5-122b-a10b.sh # Standalone launcher: Qwen3.5-122B-A10B on port 8081, CLI flags only
├── launcher-inkling-2-mini.sh # Root launcher: Inkling 2 Mini on port 8888, Unsloth sibling binary
├── launcher-mistral-5-nemochonk.sh # Root launcher: Mistral 5 NemoChonk UD-Q4_K_XL on port 8890
├── compiler.sh                # Build llama.cpp from source on DGX Spark
│
├── launchers/
│   ├── qwen-hybrid/
│   │   └── qwen-hybrid-catalog.ini # INI preset catalog: Qwen3.6 + Qwen3.8 presets
│   │
│   ├── qwen3.6-mtp/
│   │   ├── README.md          # Dev memory: catalog preset values, inheritance, trial notes
│   │   ├── qwen3.6-catalog.ini # INI preset catalog: 1 Qwen3.6 NT preset + base defaults
│   │   └── docs/
│   │       └── qwen3.6-recommendations.md # Cached official Qwen settings
│   │
│   ├── qwen3.8-mtp/
│   │   ├── README.md          # Dev memory: catalog preset values, per-mode settings
│   │   └── qwen3.8-catalog.ini # INI preset catalog: 1 Qwen3.8 expert preset + base defaults
│   │
│   ├── inkling-2-mini/
│   │   ├── README.md          # Dev memory: binary, DSpark, paths
│   │   └── inkling-2-mini-catalog.ini # Two presets: UD-Q8_K_XL and UD-Q4_K_XL
│   │
│   └── mistral-5-nemochonk/
│       ├── README.md          # Dev memory: built-in template, MTP, paths
│       ├── benchmark-report.md # Decode and prompt speed measurements
│       ├── mistral-5-nemochonk-catalog.ini # One UD-Q4_K_XL preset + base defaults
│       └── .env.launcher      # Sources base .env.launcher, overrides LLAMA_SERVER_BIN (b13465 build)
```

**Note:** The following items were removed in a refactor and are no longer present:

- `launcher-qwen.sh` → replaced by `launcher-qwen3.6.sh` (port changed from 8080 to 8036)
- `launcher-gemma.sh` and `launchers/gemma-4-mtp/` — Gemma launcher consolidated away
- `huggingface-scripts/` — model download script directory removed

## Build, Test, and Development Commands

This is a shell/INI configuration project. The project has no test suite. `compiler.sh` builds llama.cpp from source.

| Command | Purpose |
| --- | --- |
| `./launcher-qwen3.6.sh` | Start Qwen3.6 MTP server on port 8036 |
| `./launcher-qwen3.8.sh` | Start Qwen3.8-27B MTP server on port 8888 |
| `./launcher-qwen-hybrid.sh` | Start hybrid Qwen3.6+Qwen3.8 server on port 8888 (two presets, one server) |
| `./launcher-qwen3.5-122b-a10b.sh` | Start Qwen3.5-122B-A10B MTP server on port 8081 (no INI, CLI flags only) |
| `./launcher-inkling-2-mini.sh` | Start Inkling 2 Mini server on port 8888 (two presets, one load at a time) |
| `./launcher-mistral-5-nemochonk.sh` | Start Mistral 5 NemoChonk UD-Q4_K_XL server on port 8890 (built-in template, MTP draft-mtp n-max=1) |
| `bash compiler.sh` | Build llama.cpp from source on DGX Spark (default `b13465`, first tag with NemoChonk support) |
| `LLAMA_CPP_TAG=vX.Y.Z bash compiler.sh` | Build a specific llama.cpp version |

### Context-Specific Notes

- The Qwen3.6, Qwen3.8, and hybrid launchers source `.env.launcher` from the repo root. Each launcher points at its
  own INI catalog.
- The standalone Qwen3.5-122B launcher (`launcher-qwen3.5-122b-a10b.sh`) has no INI catalog. The launcher hardcodes
  every setting as a command-line flag.
  The launcher builds the model path from `HF_UNSLOTH_DIR` (defined in `.env.launcher`). The launcher does not pass
  `--metrics`, `--image-min-tokens`, `--gpu-layers-draft`, or `--spec-draft-device`.
- The hybrid launcher (`launcher-qwen-hybrid.sh`) points at `launchers/qwen-hybrid/qwen-hybrid-catalog.ini`. The
  launcher uses `--models-max 2` to load both presets into one server on port 8888.
- The Inkling launcher sources `.env.launcher`, then overwrites `LLAMA_SERVER_BIN` with the pinned Unsloth sibling.
  The Mistral launcher sources only `launchers/mistral-5-nemochonk/.env.launcher`.
- INI configs use **hardcoded absolute paths** (`/home/saumen/.cache/huggingface/hub/...`). Those paths fail on other
  machines. Before you deploy on another machine, update all `model` and `mmproj` paths in the INI files.
- Each launcher writes logs to `/tmp/YYYY-MM-DD-llama-<name>/<preset>.log`. The Qwen3.5-122B launcher writes
  `qwen3.5-122b.log` instead of a preset name.
- The Qwen3.6, Qwen3.8, and hybrid launchers set `--device CUDA0` and `--spec-draft-device CUDA0`. The
  Qwen3.5-122B and Inkling launchers set `--device CUDA0` only. Mistral sets both `--device CUDA0`
  and `--spec-draft-device CUDA0`. Before you change the GPU, update the `--device` flags in the launcher scripts.
- The Qwen3.6, Qwen3.8, hybrid, and Mistral launchers include `--image-min-tokens 1024` for vision support. The
  Inkling and Qwen3.5-122B launchers do not.

## Commit & Pull Request Guidelines

- Use conventional commit prefixes (`feat:`, `fix:`, `docs:`, `refactor:`). Imperative mood, subject line under 72
  characters, no trailing period.
- Example: `feat: Add coder tier to Qwen3.6 catalog`
- Each pull request must include a clear description. Link each related issue, and note any environment variable or
  path changes.

## Documentation & Planning

- [Qwen3.6 official recommended settings](launchers/qwen3.6-mtp/docs/qwen3.6-recommendations.md)
- [Unsloth Qwen3.8 recommended settings](https://unsloth.ai/docs/models/qwen3.8#recommended-settings)
- [Unsloth Inkling 2 Mini guide](https://unsloth.ai/docs/models/inkling-2-mini)
- [llama.cpp preset docs](https://github.com/ggml-org/llama.cpp/blob/master/docs/preset.md)
- [llama.cpp speculative decoding docs](https://github.com/ggml-org/llama.cpp/blob/master/docs/speculative.md)

## Agent-Specific Instructions

### Before modifying code

1. Read the relevant INI catalog (`qwen3.6-catalog.ini`, `qwen3.8-catalog.ini`, `qwen-hybrid-catalog.ini`,
   `inkling-2-mini-catalog.ini`, or `mistral-5-nemochonk-catalog.ini`) to understand preset inheritance from the
   `[ * ]` base defaults.
2. Read the corresponding launcher script to understand CLI flags set outside the INI (e.g., `--gpu-layers all` is set
   in the launcher scripts, not the INI).
3. Before you change model tiers, read the routing docs for benchmark data and decision rationale.

### Patterns to follow

- **INI preset inheritance:** All presets inherit from `[ * ]` base defaults. Override only what differs. Do not repeat
  base values in every preset.
- **Thinking mode:** Use `reasoning = on/off` (llama.cpp native flag) for per-preset thinking control on Qwen models.
  Do NOT use `chat-template-kwargs` for Qwen thinking. Exception: Mistral 5 NemoChonk sets
  `chat-template-kwargs = {"reasoning_effort": ...}` because its template reads `reasoning_effort`, not `reasoning`.
- **MTP config:** Both Qwen3.6 and Qwen3.8 use `spec-draft-n-max = 3` (DGX Spark-specific). The MTP head is embedded in
  the main GGUF — `draft-mtp` uses the in-file MTP module, no separate `spec-draft-model`.
- **Model paths:** INI configs use absolute paths. When a model re-download changes the paths, update them manually.
- **Launcher scripts:** Root launchers are self-contained entry points that run `llama-server` directly. The
  `launchers/` directory holds the INI catalogs and routing docs they reference.

### Adding a new launcher

Follow this checklist in one change. The NemoChonk work in December 2026 produced every rule below.

- **Prove the build first.** Check the architecture support merge date against the release tag date. If the
  merge landed after the latest tag, check the first release tag that contains it by ancestry
  (`compare/<merge>...<tag>`: `behind_by = 0`). Do not assume the newest tag works. Do not point
  `.env.launcher` at a build that does not exist yet.
- **Pick a free port.** Do not reuse a port already bound by another launcher. Update every port mention
  (launcher, README table/tree/section, AGENTS tree/commands/domain section) in the same change.
- **Copy vendor sampling exactly.** Use the vendor temperature, top-p, top-k, and min-p. Do not copy
  `ctx-size` from another model without a memory justification for the new quant size.
- **Shards and files.** A multi-shard preset points at shard 1 only. List every required file (all shards,
  `mmproj`, drafter) in the download check and in the dev README. A dropped shard line breaks the download.
- **No dead flags.** When you set `spec-type`, set `--gpu-layers-draft all` so the draft runs on the GPU.
  When a separate drafter file (`model-draft`) needs its own device, set `--spec-draft-device` too.
  The DSpark drafter borrows target embeddings, so the Inkling launcher omits `--spec-draft-device`.
  When the template emits `reasoning_content`, set `--reasoning-preserve`. Do not claim a mitigation that the
  template does not perform.
- **Speculation from evidence.** Do not invent `spec-draft-n-max`. Cite a tuned source. Distinguish
  in-file MTP heads from a separate drafter file. Add speculation only after the build loads the drafter.
- **Custom templates.** Vendor the file verbatim and record the upstream git blob hash. Patch minimally.
  Record the patched blob hash and the exact deviation. Render-test assistant turns with and without
  `reasoning_content`, plus a tool-call turn. Pass the file with `--chat-template-file` from the launcher
  using `SCRIPT_DIR`, with `--jinja` first. Preset paths are not resolved relative to the INI.
- **Env layering.** Give the model its own `launchers/<model>/.env.launcher`. The file sources the base
  `.env.launcher` first and then overrides `LLAMA_SERVER_BIN`. When the file is meant to be tracked, add a
  `.gitignore` exception. Before the first run, replace any `TBD` placeholder.
- **Auto-download.** The launcher checks every required file against the INI's hardcoded directory. When any
  file is missing, the launcher runs `hf download` for all of them. When `hf` is absent, the launcher fails with a
  clear error.
  Keep the download list in sync with the INI.
- **Docs in the same change.** Update the root README (launcher table, tree, model section), this file
  (tree, commands, domain section), and the new dev README. After each edit, grep for stale aliases, ports, and claims.
- **Check before closing.** Run `bash -n`, `shellcheck`, and `markdownlint`. Parse the INI. Test
  download and git-ref logic with stubs. Re-read every edited range to catch duplicated lines and
  dropped lines. Treat review feedback as possibly stale. Check each claim against live files.
  Only the user confirms a live server on the DGX.

### INI config conventions

Section names follow the pattern `[unsloth/<model-name>]` for MTP models.

- `alias` field defines the model name exposed via the API.
- `model` and `mmproj` paths are absolute. For in-file MTP models (Qwen3.6, Qwen3.8, hybrid), do not use
  `model-draft`. The MTP head ships inside the main GGUF. Inkling 2 Mini sets `model-draft` because
  its drafter ships as a separate file. Mistral 5 NemoChonk also uses a separate-file drafter
  (`model-draft`, `spec-type = draft-mtp`, `spec-draft-n-max = 1`).
- Inkling 2 Mini uses `spec-type = draft-dspark` and `spec-draft-n-max = 2`. Do not set `draft-mtp`.
  The root `Q8_0` drafter uses depth 2. `Mainline_Support` uses depth 3.

## Domain-Specific Guidelines

### Qwen3.6 Catalog (`qwen3.6-catalog.ini`)

Verified against `launchers/qwen3.6-mtp/qwen3.6-catalog.ini`:

- **Base `[ * ]` defaults:** `ctx-size=250000`, `cache-type-k=q8_0`, `cache-type-v=q8_0`, `temperature=0.6`,
  `top-p=0.95`, `top-k=20`, `min-p=0.0`, `repeat-penalty=1.0`, `spec-type=draft-mtp`, `spec-draft-n-max=3`,
  `draft-p-min=0.50`, `spec-draft-type-k=q8_0`, `spec-draft-type-v=q8_0`.
- **NT preset (`unsloth/Qwen3.6-35B-A3B`):** The alias is `qwen3.6-35b-a3b`. The preset uses `Q6_K` quantization. These
  values override the base defaults:
  `reasoning=off`, `temperature=0.7`, `top-p=0.80`, `presence-penalty=1.5`.
- GPU offload is set via CLI flags in `launcher-qwen3.6.sh` (`--gpu-layers all`, `--gpu-layers-draft all`), not in the
  INI.

### Qwen3.8 Catalog (`qwen3.8-catalog.ini`)

Verified against `launchers/qwen3.8-mtp/qwen3.8-catalog.ini`:

- **Base `[ * ]` defaults:** `ctx-size=262144`, `cache-type-k=q8_0`, `cache-type-v=q8_0`, `top-k=20`, `min-p=0.0`,
  `repeat-penalty=1.0`, `spec-type=draft-mtp`, `spec-draft-n-max=3`, `draft-p-min=0.50`, `spec-draft-type-k=q8_0`,
  `spec-draft-type-v=q8_0`.
- **Expert preset (`unsloth/Qwen3.8-27B`):** The alias is `qwen3.8-27b`. The preset uses `Q6_K_M` quantization. These
  values override the base defaults:
  `reasoning=off`, `temperature=0.6`, `top-p=0.90`, `presence-penalty=1.5`.
- The expert preset is a proofreading sampler. It does not copy the Unsloth instruct row. See README.md for the
  proofreading note. See the [Unsloth Qwen3.8 recommended
  settings](https://unsloth.ai/docs/models/qwen3.8#recommended-settings) for the instruct row.
- Qwen3.8-27B is a dense Qwen3.5-family model with an MTP head embedded in the main GGUF. `draft-mtp` uses the
  in-file MTP module. The preset needs no separate drafter file.
- `model` path uses the HF cache snapshot layout
  (`models--unsloth--Qwen3.8-27B-GGUF/snapshots/4af51b3542f775b0a8e4b310bfb3f17e01c306c9/`).
- GPU offload is set via CLI flags in `launcher-qwen3.8.sh` (`--gpu-layers all`, `--gpu-layers-draft all`), not the INI.

### Hybrid Catalog (`qwen-hybrid-catalog.ini`)

Verified against `launchers/qwen-hybrid/qwen-hybrid-catalog.ini`:

- **Base `[ * ]` defaults:** Inherits from Qwen3.8 base — `ctx-size=262144`, `cache-type-k=q8_0`, `cache-type-v=q8_0`,
  `top-k=20`, `min-p=0.0`, `repeat-penalty=1.0`, `spec-type=draft-mtp`, `spec-draft-n-max=3`, `draft-p-min=0.50`,
  `spec-draft-type-k=q8_0`, `spec-draft-type-v=q8_0`. (`ctx-size` uses Qwen3.8's 262144, not Qwen3.6's 250000. The base
  also carries Qwen3.6-style `temperature=0.6` and `top-p=0.95`, which both presets override.)
- Contains **both** Qwen3.6 NT preset and Qwen3.8 expert preset in a single file — each is an exact copy of the original
  catalog entries with no modifications.
- GPU offload uses CLI flags in `launcher-qwen-hybrid.sh` (`--gpu-layers all`, `--gpu-layers-draft all`), not the INI.
- Uses `--models-max 2` to load both presets into a single server instance.

### Standalone Qwen3.5-122B Launcher (`launcher-qwen3.5-122b-a10b.sh`)

Verified against `launcher-qwen3.5-122b-a10b.sh`:

- No INI catalog. Every setting is a command-line flag on the `llama-server` invocation.
- Model: `unsloth/Qwen3.5-122B-A10B-MTP-GGUF` `UD-Q4_K_XL` multi-part GGUF (shard 1 of 3). The path is relative to
  `HF_UNSLOTH_DIR` from `.env.launcher`, not a hardcoded absolute path like the INI catalogs use.
- Aliases: `Qwen3.5-122B-A10B-NT` with secondary alias `qwen-122b-a10b-it`.
- Runs on port 8081. Sampling: `temp=0.7`, `top-p=0.80`, `top-k=20`, `min-p=0.0`, `presence-penalty=1.5`.
- MTP: `spec-type=draft-mtp`, `spec-draft-n-max=2` (not 3 like the INI catalogs), `spec-draft-p-min=0.50`.
- `ctx-size=200000`, `cache-type-k/v=q8_0`, `reasoning off`, `--log-verbosity 4`. No `--metrics` flag.

### Inkling 2 Mini Catalog (`inkling-2-mini-catalog.ini`)

Verified against `launchers/inkling-2-mini/inkling-2-mini-catalog.ini`:

- **Base `[ * ]` defaults:** `ctx-size=262144`, `cache-type-k=q8_0`, `cache-type-v=q8_0`, `temperature=1.0`,
  `top-p=1.0`, `top-k=0`, `min-p=0.0`, `spec-type=draft-dspark`, `spec-draft-n-max=2`. The base also sets
  `model-draft` and `mmproj`. Both presets inherit those paths.
- **UD-Q8_K_XL preset (`unsloth/Inkling-2-Mini-UD-Q8_K_XL`):** The alias is `inkling-2-mini-ud-q8-k-xl`. The file is
  `Inkling-2-Mini-UD-Q8_K_XL.gguf`.
- **UD-Q4_K_XL preset (`unsloth/Inkling-2-Mini-UD-Q4_K_XL`):** The alias is `inkling-2-mini-ud-q4-k-xl`. The file is
  `Inkling-2-Mini-UD-Q4_K_XL.gguf`.
- Paths use the flat cache layout `/home/saumen/.cache/huggingface/hub/unsloth/Inkling-2-Mini-GGUF/`. Do not point
  `model` at `Mainline_Support` files.
- The launcher sources `.env.launcher` but overwrites `LLAMA_SERVER_BIN` with the Unsloth sibling, so the
  `.env.launcher` value is ignored. The 23 Nov quants load in mainline llama.cpp. The script still pins
  the Unsloth sibling `/home/saumen/workspace/github/ggml-org/2026-11-23-b12649-mix-c7059d6/llama.cpp/llama-server`.
  That build decodes faster. The directory name follows the `compiler.sh` pattern `YYYY-MM-DD-tag`.
- The launcher binds port 8888. It does not stop other processes. `--models-max 1` lists both aliases and loads one
  model per request.
- GPU offload is set in `launcher-inkling-2-mini.sh` (`--gpu-layers all`, `--gpu-layers-draft all`, `--device CUDA0`),
  not in the INI. The script does not set `--spec-draft-device`. The drafter must use the same device as the target.
- The catalog does not set `reasoning`. Unsloth sampling has no presence penalty and no repeat penalty.

### Mistral 5 NemoChonk Catalog (`mistral-5-nemochonk-catalog.ini`)

Verified against `launchers/mistral-5-nemochonk/mistral-5-nemochonk-catalog.ini`:

- **Base `[ * ]` defaults:** `ctx-size=524288` (unified KV pool, two parallel slots capped at
  262144 tokens each via `--kv-unified-per-slot`), `cache-type-k=q8_0`, `cache-type-v=q8_0`, `temperature=1.0`,
  `top-p=1.0`, `top-k=0`, `min-p=0.005`, `chat-template-kwargs={"reasoning_effort": "high"}`,
  `spec-type=draft-mtp`, `model-draft` (separate Q8_0 file), `spec-draft-n-max=1`,
  `spec-draft-n-ubatch=64`. The catalog tunes those values on build `b13642`. MTP was dropped 2026-12-25 to measure
  plain decode speed and restored with the 524288-token unified KV pool, per-slot cap 262144. See the acceptance
  capture in `launchers/mistral-5-nemochonk/README.md`.
- **UD-Q4_K_XL preset (`unsloth/NemoChonk-Nano-95B-A7B-Preview-UD-Q4_K_XL`):** The alias is
  `mistral-5-nano`. The model is the first shard under `UD-Q4_K_XL/` (2 shards, 53.38 GB).
  `mmproj` is `mmproj-F16.gguf`.
- Paths use the flat cache layout `/home/saumen/.cache/huggingface/hub/unsloth/NemoChonk-Nano-95B-A7B-Preview-GGUF/`.
  Do not use the HF cache snapshot layout.
- The launcher sources `launchers/mistral-5-nemochonk/.env.launcher`. That file sources the base `.env.launcher`
  and overrides `LLAMA_SERVER_BIN` with the `2026-12-24-b13465` build (mainline, no pinned sibling).
  The launcher binds port 8890. The launcher does not stop other processes. The launcher uses `--models-max 1`,
  `--parallel 2`, `--kv-unified`, `--kv-unified-per-slot 262144`, and `--cache-ram 4096`
  (unified memory, not host RAM). No `--fit*` flags: `--gpu-layers all`
  and `--ctx-size` are explicit, so `--fit` would not override them.
  When any required file is missing, the launcher downloads the preset files, including the MTP drafter file, with
  `hf download`. Before it starts the server, the launcher clears the system page cache with `sudo`, so a run needs
  sudo access.
- GPU offload is set in `launcher-mistral-5-nemochonk.sh`, not in the INI. The script also passes
  `--jinja --reasoning-preserve --gpu-layers all --gpu-layers-draft all --device CUDA0`
  `--spec-draft-device CUDA0 --image-min-tokens 1024`.
  No `--chat-template-file`: the GGUF's
  built-in template is used. It emits `[THINK]…[/THINK]` from `message['reasoning_content']` and
  reads `reasoning_effort` via `chat-template-kwargs`, so `--reasoning-preserve` re-emits prior
  reasoning on each turn (llama.cpp equivalent of vLLM `preserve_thinking=True`). The vendored
  `nemochonk_tools.jinja` override (NielsRogge `harbor-hf-jobs`) was dropped: it stripped
  `reasoning_content` from history, biasing llama.cpp benchmarks vs vLLM. See Unsloth's
  [HF Local LLM Leaderboard Incorrect
  Benchmarking](https://unsloth.ai/docs/models/mistral-5-nemochonk#hf-local-llm-leaderboard-incorrect-benchmarking).
- Do not set `reasoning = on/off` in this catalog. Reasoning effort goes through `chat-template-kwargs`.

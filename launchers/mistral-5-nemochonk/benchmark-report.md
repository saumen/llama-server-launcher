# Benchmark report: Mistral 5 NemoChonk on llama.cpp

## Abstract

This report measures decode and prompt-processing speed for the NemoChonk Nano 95B-A7B
Preview model in the UD-Q4_K_XL quantisation. The tests run on a DGX Spark with a co-resident
vLLM server. Sequential context sizes range from 4k to 200k tokens. Concurrency tests use two
parallel requests. The results show that prompt speed stays near 700 to 990 tokens per second
across the full range. Decode speed falls from about 35 tokens per second at short context to
about 22 tokens per second at 200k tokens. Two concurrent requests roughly halve per-request
decode speed. Unified KV and per-slot KV give the same measured performance.

## Hardware and co-resident workload

Table 1 lists the test hardware.

| Item | Value |
| --- | --- |
| Host | NVIDIA DGX Spark (GB10) |
| Unified memory | 128 GiB |
| CPU cores | 20 |
| Client | Mac Studio, HTTP client |
| Co-resident server | vLLM, Muse-Glimmer-1.5-30B-NVFP4, port 8888 |
| vLLM memory cap | `--gpu-memory-utilization 0.35` |
| vLLM KV cache | `--kv-cache-memory 15032385536` bytes (14 GiB) |
| vLLM concurrency | `--max-num-seqs 4` |

The vLLM server runs during all tests. Its load is uncontrolled. The vLLM memory cap stays fixed, so the llama.cpp server
can use the remaining
unified memory.

## Model and server build

Table 2 lists the model and the server build.

| Item | Value |
| --- | --- |
| Model | `unsloth/NemoChonk-Nano-95B-A7B-Preview-UD-Q4_K_XL` |
| Alias | `mistral-5-nano` |
| Main model | 2 shards, 53.38 GiB |
| Vision projector | `mmproj-F16.gguf`, 3.2 GiB |
| MTP drafter | `mtp-NemoChonk-Nano-95B-A7B-Preview-Q8_0.gguf`, 3.53 GiB |
| llama.cpp build | `2026-12-24-b13465` |
| Server mode | Router mode, port 8890 |
| Flash attention | On |
| Continuous batching | On |
| GPU offload | `--gpu-layers all`, `--device CUDA0` |
| Reasoning effort | `high`, set through `chat-template-kwargs` |

The GGUF metadata gives the following architecture facts. The model has 40 layers. Eight layers
use attention with one KV head and a key and value dimension of 256. The other 32 layers use SSM
state. The MoE uses 512 experts and activates 10 experts plus one shared expert. The attention
indexer uses `top_k = 2048`. At `q8_0`, KV storage costs about 4.35 KB per token. A 524288-token
KV allocation costs about 2.3 GiB. KV memory is therefore not the limiting resource.

## Configurations tested

Table 3 lists the four server configurations.

| ID | Parallel slots | `ctx-size` | KV mode | MTP |
| --- | --- | --- | --- | --- |
| C1 baseline | Auto (4) | 262144 total | Unified, shared | Off |
| C2 | 4 | 1048576 | Per-slot (`kv_unified=false`) | On, `n-max=1` |
| C3 | 2 | 524288 | Per-slot (`kv_unified=false`) | On, `n-max=1` |
| C4 | 2 | 524288 | Unified, per-slot cap 262144 | On, `n-max=1` |

All configurations use `cache-type-k=q8_0`, `cache-type-v=q8_0`, `--cache-ram 4096`, and
`reasoning_effort=high`. The baseline C1 log covers 2026-12-25 before the patch. The other
configurations use the patched launcher and catalog.

Explicit `--parallel` sets `kv_unified` to `false` in this build. The server then divides
`ctx-size` by the slot count. Both C2 and C3 therefore give each slot 262144 tokens. C4 adds
`--kv-unified` and `--kv-unified-per-slot 262144`. The unified pool holds 524288 tokens, and
each slot is capped at 262144 tokens.

## Methods

### Request generation

All requests use non-streaming HTTP POST to `http://192.168.4.110:8890/v1/chat/completions`
from the Mac Studio. The model field uses the full repository name. Sampling uses
`temperature=1.0`, `top_p=1.0`, `top_k=0`, and `min_p=0.005`. The generation cap is
`max_tokens=256` for all benchmark runs.

Sequential context tests build filler prompts from indexed sentences. Each sentence carries a
unique section index and a run-specific tag. The target character count is 4.2 times the target
token count. The measured prompt length comes from the `usage.prompt_tokens` field in the
response. A final instruction asks for a two-sentence summary. The filler prevents prompt-cache
reuse between runs. One rerun that reused identical prompt bytes showed `prompt_ms` values of
75 to 118 ms for all sizes. That rerun hit the prompt cache and was discarded.

Concurrency tests use two threads. One test uses short prompts of 28 and 26 tokens. The other
test uses two unique 20k prompts. Both tests use `max_tokens=256`.

### Metrics

Prompt speed is `usage.prompt_tokens` divided by `timings.prompt_ms`. Decode speed is
`usage.completion_tokens` divided by `timings.predicted_ms`. Wall time is the client-side time
for the full request. MTP acceptance comes from the `/metrics` counters
`spec_decode_num_accepted_tokens_total` and `spec_decode_num_draft_tokens_total`. Each
condition runs once. No confidence intervals are reported.

### Scripts

- Sequential context sweep: `bench_ctx.py`
- Concurrency tests: `bench_par.py`

Both scripts live in `~/.hermes/cache/scratch/llama-diag/`.

## Results

### Baseline C1: shared pool, no MTP

Table 4 summarises the 2026-12-25 baseline log. The log contains 120 finished requests.

| Metric | Value |
| --- | --- |
| Finished requests | 120 |
| Median prompt speed | 480 tokens per second |
| Median final decode speed | 16.2 tokens per second |
| Median 100-token decode window | 8.72 tokens per second |
| Best 100-token decode window | 30.0 tokens per second |
| Worst final decode speed | 1.14 tokens per second |
| KV batch retries | 46 |
| `Context size has been exceeded` errors | Present |

The first four requests started in the same second. All four slots processed prompts together,
then decoded together. The slowest request decoded at 1.14 tokens per second.

### Sequential context sweep, C2 and C3

Table 5 reports the clean sequential sweep for C2 (parallel 4) and C3 (parallel 2). The two
configurations match within about 1 token per second at every size. The table shows C3.

| Target | Prompt tokens | Prompt tokens per second | Decode tokens per second | Wall time |
| --- | --- | --- | --- | --- |
| 4k | 3754 | 972 | 34.0 | 11.5 s |
| 8k | 7434 | 987 | 34.8 | 14.9 s |
| 20k | 18354 | 976 | 33.6 | 26.5 s |
| 50k | 45857 | 919 | 31.1 | 58.3 s |
| 100k | 91900 | 822 | 27.3 | 121.4 s |
| 150k | 138189 | 757 | 24.6 | 193.3 s |
| 200k | 184478 | 694 | 23.1 | 277.4 s |

Every run in Table 5 ends with `finish_reason=length` at 256 tokens. The output contains
reasoning only. The model does not produce a final answer within the cap.

### Concurrency, C2, C3, and C4

Table 6 reports two concurrent requests. Short prompts use 28 and 26 tokens. The 20k test uses
18676 prompt tokens per request.

| Configuration | Test | Request 1 decode | Request 2 decode | Wall time |
| --- | --- | --- | --- | --- |
| C2 | Concurrent x4, short | 16.7 to 18.0 tokens per second | 16.7 to 18.0 tokens per second | 14.7 s |
| C3 | Short | 25.8 tokens per second | 27.2 tokens per second | 9.5 s |
| C3 | 20k each | 23.8 tokens per second | 9.8 tokens per second | 50.0 s |
| C4 | Short | 25.4 tokens per second | 25.7 tokens per second | 9.9 s |
| C4 | 20k each | 22.7 tokens per second | 9.3 tokens per second | 52.0 s |

The 20k test is asymmetric in C2, C3, and C4. The request that finishes its prompt first decodes
slowly while the second request processes its prompt. The server log shows the first slot at
5 to 10 tokens per second during that overlap. The second slot decodes at 23 to 24 tokens per
second after its prompt finishes. Prompt processing therefore starves concurrent decode.

### MTP acceptance

Table 7 reports speculative decoding for `n-max=1` on the MTP configuration.

| Metric | Value |
| --- | --- |
| Draft tokens generated | 8376 |
| Draft tokens accepted | 6489 |
| Overall acceptance | 77.5 percent |
| Verification steps | 8376 |
| Mean tokens per step | 1.78 |

Per-task acceptance in the log ranges from 0.62 to 0.85. Most tasks fall between 0.69 and 0.79.
The context sweep holds acceptance between 0.66 and 0.78 at 200k tokens.

## Observations

Prompt speed declines only modestly with context. It stays near 970 tokens per second up to
20k tokens and falls to 694 tokens per second at 200k tokens. Decode speed falls from 34.0 to
23.1 tokens per second over the same range. The decline is consistent with sparse attention
over a 2048-token indexer window rather than full attention over the whole context.

Parallel slot count does not change sequential speed. A sequential run uses one slot at a time.
Both C2 and C3 give that slot 262144 tokens and a private or capped KV allocation. The idle
slots do no work. The slot count only matters under concurrency.

Concurrency halves per-request decode speed. Two short prompts decode at about 26 tokens per
second each, against about 35 tokens per second sequentially. The decode phase reads MoE expert
weights from memory, and concurrent streams share memory bandwidth. The unified KV mode (C4)
gives the same results as per-slot KV (C3), because KV capacity is not the binding constraint
and the per-slot cap prevents pool starvation.

MTP contributes a factor of about 1.7. At `n-max=1`, each verification step yields a mean of
1.78 tokens. The baseline without MTP decodes at a median of 8.72 tokens per second in
100-token windows under four-way concurrency. The MTP configurations reach about 26 tokens per
second per request under two-way concurrency.

`reasoning_effort=high` dominates short generations. At `max_tokens=256`, the model spends the
full budget on reasoning and returns no final content. This affects quality measurement, not
timing measurement. A realistic quality test needs a larger generation cap.

## Discussion: why upstream llama.cpp tops out

The measured ceiling for this setup is 35 to 39 tokens per second for a single stream at
short context. Two concurrent streams decode at about 25 tokens per second each, for an
aggregate of about 51 tokens per second. The sequential sweep in Table 5 shows the same
single-stream range at 4k and 8k tokens. The concurrency tests in Table 6 show the split.

The bottleneck is the non-expert trunk, not the 512 MXFP4 experts. A parse of the GGUF tensor
headers shows 357 trunk tensors in `Q8_0` and 52 expert tensors in `MXFP4`. The trunk covers
the 32 SSM layers, the 8 attention layers, the 4 dense feed-forward blocks, and the output
head. Each token therefore streams several gigabytes of dense `Q8_0` weights through the GB10
memory bus, in addition to the 3.53 GiB `Q8_0` MTP head. The `UD-Q4_K_XL` quantisation keeps
that trunk at `Q8_0` to preserve fidelity. The measured results are consistent with a
memory-bandwidth ceiling for this quantisation on this hardware.

Community reports describe faster paths that leave the upstream `llama.cpp` plus
`UD-Q4_K_XL` combination. Table 8 summarises those reports. The figures are reported by
third parties and are not verified by the measurements in this report.

| Approach | Reported single-stream decode | Reported quality vs. original | Trade-off |
| --- | --- | --- | --- |
| This setup: upstream `llama.cpp`, `UD-Q4_K_XL`, MTP-1 | 35 to 39 tokens per second (about 51 aggregate across 2 streams) | 98.3 percent top-1, KLD 0.0016 | Upstream, audited |
| Patched vLLM (`tonyd2wild` E32 profile) | 47 to 71.5 tokens per second (76.9 aggregate across 2 streams) | 94.5 percent top-1, KLD 0.0278 | Online INT4 trunk quantisation at load time, unofficial vLLM fork |
| Custom GB10 engines (Alzeo v1.70, Relay-Engine, `nemochonk-engine`) | 60.7 to 84.6 tokens per second | Lossless, untouched weights | Third-party bare-metal CUDA and Rust engines, unaudited |

The patched vLLM approach re-quantises the BF16 trunk to INT4 at load time. The reported
per-token memory read falls from 8.21 GB to 3.87 GB. The custom engines keep the original
weights and use kernels tuned for `sm_121`. Reported single-stream figures for those engines
range from 60.7 tokens per second (Alzeo v1.70) to 84.6 tokens per second (Relay-Engine).

The choice is therefore a trade-off between speed and auditability. Upstream `llama.cpp` with
`UD-Q4_K_XL` and MTP-1 gives the highest fidelity in the audited configuration, at the
measured ceiling. Breaking 50 tokens per second without a quality loss requires a custom
GB10 engine for Mistral inference. That move requires an audit of the engine code and its
container security before production use.

## Limitations

Each condition runs once. No variance or confidence interval is available. Sampling uses
`temperature=1.0`, so repeated runs of the same prompt will vary. The filler text is
semantically uniform, which can bias routing and caching behaviour relative to real documents.
The generation cap of 256 tokens truncates reasoning, so the tests measure reasoning decode only.
No concurrency test uses context above 20k tokens per request. vLLM load during the tests is
uncontrolled. Only one llama.cpp build is tested. Power and clock state are not recorded.

## Reproduction

Run the launcher on the DGX Spark:

```bash
./launcher-mistral-5-nemochonk.sh
```

Run the sequential sweep from the client:

```bash
python3 ~/.hermes/cache/scratch/llama-diag/bench_ctx.py
```

Run the concurrency tests from the client:

```bash
python3 ~/.hermes/cache/scratch/llama-diag/bench_par.py
```

Read the server log at `/tmp/YYYY-MM-DD-llama-mistral-5-nemochonk/mistral-5-nemochonk-catalog.log`
for `print_timing` and `draft acceptance` lines. Read MTP counters from:

```bash
curl 'http://192.168.4.110:8890/metrics?model=unsloth/NemoChonk-Nano-95B-A7B-Preview-UD-Q4_K_XL'
```

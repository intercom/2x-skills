# Cost Model Reference

Exact per-token prices change over time and by model. Use the **price ratios** below to compute cost shares from token-count data — the ratios between token types change far less often than absolute prices. Check current per-token prices in the Claude pricing docs before converting to dollars.

## Token Pricing Ratios (per model)

For a given model, the four token types price roughly in this proportion:

| Token Type | Price Ratio | Relative to Input |
|------------|-------------|-------------------|
| Input (uncached) | 1x | baseline |
| Cache write | 1.25x | 25% premium |
| Cache read | 0.10x on most models, lower on some newer ones | **90%+ discount** |
| Output | 5x | 5x input |

The absolute price scales by model tier: a mid-tier model is typically several times cheaper per token than the top-tier model, and a small/fast model anywhere from a few times to an order of magnitude or more cheaper again, depending on generation.

**The cache-read ratio is the one that has moved.** 0.10x holds for most models, but Claude Opus 5.5 and Claude Sonnet 5.5 price a cache read at 0.05x input and Claude Fable 5.2 at 0.025x. Take each model's ratios from its current price list and use those in the weights below; on a cache-read-heavy workload a 2x error in that one ratio moves the whole split.

## Computing Cost Shares from Token Volumes

Given per-model token volumes (from query 1a), compute the **weighted cost contribution** of each token type:

```
weighted_cache_read   = total_cache_read_tokens     × 0.10
weighted_cache_write  = total_cache_creation_tokens × 1.25
weighted_input        = total_input_tokens          × 1.00
weighted_output       = total_output_tokens         × 5.00

total_weighted = sum of above

cache_read_share  = weighted_cache_read  / total_weighted
cache_write_share = weighted_cache_write / total_weighted
output_share      = weighted_output      / total_weighted
```

Apply these shares to the actual total cost to get dollar amounts per token type.

**Compute per model, then combine — never pool raw tokens across models first.** Each model's ratios are relative to *its own* input price, so a raw cache-read token from a small/fast model is not worth the same as one from the top-tier model. Weight each model's totals by that model's own per-token prices before summing across models; a pooled sum silently erases the price difference between models.

**Split a model with prompt-size pricing into two.** Some models bill at a higher rate once a request's prompt crosses a size threshold. Claude Haiku 5.5, for example, bills at its base rate while the prompt (input plus cache reads and writes) stays at or under 100K tokens, and at five times that rate on every token of a request past it. Treat the two bands as separate models: split that model's volumes by each request's prompt size before weighting.

**Compare models on dollars, not token counts.** A newer generation's tokenizer can count the same text as more tokens than the one it replaces (the tokenizer introduced with Claude Opus 4.7 uses roughly 1x to 1.35x as many tokens as earlier ones), so a token-count comparison across generations overstates the newer model's volume.

**Treat self-reported cost fields as an estimate, not billed truth.** A `cost_usd`-style field emitted by the client is typically computed from a price table baked into that client version — it can drift from your actual invoice after a price change, a negotiated rate, or a stale client. Use it for relative comparisons (which model/user/session costs more) and reconcile periodically against your actual billing statement before quoting an absolute dollar figure.

### Illustrative share breakdown

From one large deployment — verify against your own data:

| Token Type | Share of weighted cost |
|------------|-------|
| Cache write | ~47% |
| Cache read | ~44% |
| Output | ~9% |
| Input (uncached) | <1% |

## Caching Savings Estimate

To estimate what the bill WOULD be without caching:

```
without_caching = total_cache_read_tokens × 1.0 (full input price)
with_caching    = total_cache_read_tokens × 0.1 (cache read price)
savings         = without_caching - with_caching

# Cache writes cost 25% more than uncached input:
write_premium = total_cache_creation_tokens × 0.25

net_savings = savings - write_premium
```

Because cache reads typically dominate token volume by an order of magnitude over cache writes, net savings tend to land around **80% of what the bill would be without caching**.

## Per-Call and Per-Session Cost Formulas

Substitute your model's current `$cache_write_price` / `$cache_read_price` (per token) into these. The example dollar figures use a top-tier-model price point purely to illustrate the shape — recompute with live prices.

### Instructions (CLAUDE.md, rules) — loaded at session start

```
per_session_cost = tokens × ($cache_write_price + (avg_turns - 1) × $cache_read_price)
```

### Skills — loaded mid-session

```
per_invocation_cost = tokens × ($cache_write_price + remaining_turns × $cache_read_price)
```

### Tool results — injected at point of call

```
context_cost = (result_bytes / 4) × ($cache_write_price + remaining_turns × $cache_read_price)
```

(The `/ 4` approximates ~4 bytes per token for markdown/text.)

**Cache-TTL caveat:** these formulas assume the context stays warm across consecutive turns. Prompt caches have a minimum TTL (commonly on the order of a few minutes, with longer-lived tiers available at a higher write price), and eviction past that minimum isn't guaranteed. After a long idle gap — a long sleep in a wait/poll loop, or a slow human response — the next request **may** miss cache and re-pay a full write instead of a cheap read. This matters most for exactly the wait/poll turns a waste analysis investigates: check the event's actual cache-write token count when a gap is involved rather than assuming the read-only formula still applies; treat the read-only formula as a lower bound for gapped turns, not a blanket rule.

## Key Ratios for Quick Estimates

| Metric | Top-tier | Mid-tier | Small/fast |
|--------|------|--------|-------|
| Relative $/call | ~2x mid | 1x | ~1/3 to ~1/20 mid, by generation |
| Tokens per byte (markdown) | ~0.25 | ~0.25 | ~0.25 |

The single most useful quick estimate: a large accumulated context re-read every turn is what makes long sessions expensive — cost per call climbs with cache-read volume, not with the work being done that turn.

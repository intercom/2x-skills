# analysis-tools

Statistical rigour checks for conclusions drawn from noisy data.

Part of the [`fin-2x`](../../README.md) marketplace.

## Install

```
/plugin marketplace add intercom/2x-skills
/plugin install analysis-tools@fin-2x
```

## Skills

- **[pedro](./skills/pedro/)** — Left alone, Claude tends to report a change in an average as a finding. `pedro` makes it check power, significance and selection effects first, and treat a before/after comparison as weak evidence for a causal claim. It fires when you claim an effect, compare groups or time windows, or ask whether a change is real or noise. You can also just say "pedro", which works best right after Claude has made a claim.

## License

MIT

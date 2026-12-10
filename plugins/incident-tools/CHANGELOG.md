# Changelog

All notable changes to the `incident-tools` plugin are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.1] - 2026-12-10

### Changed

- `five-whys` — the description now says what the skill builds and when to use something else, instead of naming the fact-checker and cynic subagents. A description that summarised the pipeline let a model improvise it from the summary and skip the body's ordering rules, such as telling each subagent which skill to load before it gathers evidence.

## [0.1.0] - 2026-11-10

### Added

- Initial release of the `incident-tools` plugin.
- `five-whys` skill — builds a five-whys causal chain from impact to actionable root cause, with every factual claim checked against a primary source by fact-checker subagents and every causal link attacked by a cynic subagent before the analysis ships.

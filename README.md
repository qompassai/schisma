# schisma

<a href="./LICENSE"><img src="https://img.shields.io/badge/License-Apache%202.0-blue.svg" alt="License: Apache 2.0"></a>

mcp-name: ai.qompass/schisma

Schisma is the estate's self-verification instrument: an in-situ
self-verification crate that a host surface embeds to answer "is this
working as it should, here, now" — a bounded local probe log, a
registry of declared invariant checks, and verdict records in the
estate gate vocabulary. Local only: zero dependencies, no network
surface.

- **Crate:** `crate/` — the `schisma` library crate (see
  `crate/Cargo.toml`); verdict records use the `schisma/verdict/1`
  schema (the reader also accepts the legacy `proving/verdict/1`).
- **Design of record:** [DESIGN.md](./DESIGN.md).
- **Record:** [RECORD.md](./RECORD.md).

## License

Apache-2.0 — see [LICENSE](./LICENSE). Copyright 2026 Qompass AI.

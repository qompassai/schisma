# Record — self-verification instrument, tranche 1 (design + build)

**Commissioned:** Owner ruling 2026-12-09 07:03 PT, Gumroad tranche-2
walk item #37 (Super Easy Analytics): *"adapt this so that it's able
to help us determine if things are working as they should where we
place it — ie in games, game makers, animation etc."* — an explicit
overrule of the scoping's DISCARD-CANDIDATE verdict.
**Home:** `~/workspace/selfverify-instrument-20261209/`
(`DESIGN.md`, `crate/`, `gates.sh`, `host-baseline/`).
**Host state:** hatch. Toolchain of record: per-project
`rust-toolchain.toml` pin **nightly-2026-10-30** (rustfmt + clippy
components), builds run with `RUSTC_WRAPPER=` (hatch's sccache Redis
backend refuses connections; a cache bypass changes nothing about
the artefacts).

## What was built

1. **DESIGN.md** — the mechanism design: probe log (append-only
   JSONL, justified against a bespoke shape), check registry
   (declared invariants: Equals / InRange / AtLeast / AtMost /
   IsTrue / Contains; on-demand evaluation; PASS/FAIL/**ERROR**
   outcomes, ERROR kept distinct from FAIL), inspection surface
   (verdict record JSON `proving/verdict/1` + human report leading
   with out-of-family items and their evidence), local-only by
   construction, XDG placement, bounded declared retention, and the
   placement-point tables for games / game makers / animation
   (DESIGN.md §6) with the first checks each surface would register.
2. **The crate** (package name `proving` — proposed, §4 below):
   zero-dependency, `std`-only, `#![forbid(unsafe_code)]`, Tiger
   Style Rust (edition 2024, 100-col, typed errors, named bounds:
   256 checks/host, 64 KiB/event line, 16 KiB observed evidence,
   JSON parse ≤ 1 MiB / depth ≤ 32). Modules: `json` (deterministic
   serializer + strict bounded parser), `clock` (ISO-8601 UTC from
   epoch ms, Hinnant civil conversion), `checks`, `report`,
   `store` (rotation + atomic verdict writes + pruning).
3. **Reference embedding** — `decision_scan selfcheck`
   (`decision-queue-guard-20261209/scanner/src/selfcheck.rs`,
   additive; guard RECORD.md carries the dated addendum). Five
   checks: marker-grammar roundtrip on a fixed fixture, sweep-root
   existence, sweep completion, data-dir writability, clock sanity.
   Chosen because the scanner is a small estate CLI whose whole job
   is already reporting whether records are as they should be; its
   self-check is the instrument's first honest use. Dual-usability:
   by hand — the printed report + the Markdown verdict; by code —
   hosts register checks programmatically.

## Gate verdicts

- Crate `cargo fmt --check`: **PASS**
- Crate `cargo clippy --all-targets -- -D warnings`: **PASS**
- Crate tests: **PASS** — 16/16 (json roundtrip/determinism,
  unicode/surrogates, number rendering; adversarial: trailing
  content, duplicate keys, depth 64 nesting, lone surrogates,
  non-finite numbers, raw control chars; clock known epochs incl.
  2000-02-29 and pre-epoch; every expectation kind pass+fail;
  probe error and probe panic → ERROR outcomes, no unwind;
  registry duplicate/cap/bad-id rejection; oversize observation
  capped; event append/parse/sequence-continuation across sessions;
  rotation under a 400-byte × 3-file retention bound; oversize
  event rejected whole with no partial line; verdict record
  well-formedness + gate shape; verdict pruning keeps newest 2;
  XDG resolution + slug validation)
- Zero-egress structural proof: **PASS** — `cargo tree` lists
  exactly one crate (the crate itself); no `[dependencies]` section
  exists; source grep finds no `std::net` / socket / HTTP-client
  identifier. There is no network client in the tree to misuse.
- Host battery (decision_scan): **PASS** — 15/15, unchanged.
- Sweep regression (the embedding must not change the sweep):
  **PASS** — pristine vs embedded release binaries over a frozen
  corpus (guard workspace + decision-walk tree + 2026-12-09 daily
  log, `--today 2026-12-09 --all`) produced **byte-identical**
  output (`host-baseline/sweep-A-after.txt` ==
  `host-baseline/sweep-B-before.txt`). Note: the first attempt at
  this comparison used the *live* corpus and differed — the daily
  log gained genuinely defective markers mid-run (the scanner was
  right; the corpus moved). The frozen-corpus A/B is the proof of
  record; the live-corpus pair was deleted to keep the evidence
  unambiguous, and the frozen corpus copy was removed after the
  proof (task-end cleanup; the two output files are the evidence).
- Selfcheck positive control: **PASS** — over the guard workspace:
  verdict PASS, 5/5 checks, exit 0; verdict record + probe-log
  events written under the data dir.
- Selfcheck negative control: **PASS** — nonexistent root: verdict
  FAIL, `root-1-exists` named out-of-family with its evidence,
  exit 2.
- Gate-culture integration: **PASS** — the emitted Markdown verdict
  classifies **PRESENT** under `lane_record_check` (its `## Gate
  verdicts` section + PASS/FAIL tokens satisfy the existing
  contract; no new tooling needed).
- `gates.sh` end-to-end (all of the above except the one-time A/B):
  **PASS** — "ALL GATES PASS", 2026-12-09.
- Rust diagnostics route (theodolite/bacon-ls session-start check):
  **NOT RUN** — this lane verified through cargo directly (fmt,
  clippy `-D warnings`, tests, release builds). No LSP-session
  zero-diagnostic claim is made; per the bacon-ls cure, an
  unexercised route would make such a claim unverified.

## Naming — proposed, not adopted

**proving** — proof-testing a thing in place; a surface undergoes
proving and earns its verdict. Checked 2026-12-09 (full table in
DESIGN.md §8): crates.io FREE (`owners proving` → 404 via the
registered connector; an observation, not a reservation — a name is
held only once a version publishes); no repo of the name under
qompassai or NTRanch (web search); no bare-name MCP Registry
presence (nearest neighbours are different names in other fields).
Alternates checked: feeler, prooftest (crates.io-free, unencumbered
as far as checked); proofmark, trysquare, gonogo, truing, seatrial
(crates.io-free but occupied in the MCP/product space — footnotes
in DESIGN.md §8).

DECISION-OWED: id=proving-name | programme=selfverify-instrument | raised=2026-12-09 | unblocks=crates.io publication and repo creation under the final name | item=Rule the crate's name: "proving" proposed and checked free; alternates feeler/prooftest; proofmark/trysquare/gonogo/truing/seatrial carry MCP-space neighbours (DESIGN.md §8)

## Follow-on embeddings (Owner acts, not assumed)

DECISION-OWED: id=proving-tranche2-maker-embedding | programme=selfverify-instrument | raised=2026-12-09 | unblocks=the first game-maker embedding (ardor/meister build/export verification, DESIGN.md §6) | item=Commission tranche 2 (first maker embedding), or hold proving at tool surfaces

DECISION-OWED: id=proving-title-embeddings | programme=selfverify-instrument | raised=2026-12-09 | unblocks=in-title self-verification for shipped games (frame/render health, asset completeness, state-machine invariants) | item=Rule per-title embeddings of proving into shipped titles (light-show, MoonDeep, torogao titles) — one ruling per title

## Limits and named remainders

- `seq` is the line index within the active probe-log file and
  resets at rotation (documented in the crate docs and DESIGN.md
  §3.1's schema note in `store.rs`); global order is (rotation
  order, seq). Consumers must not treat `seq` as a primary key.
- An empty registry evaluates to PASS over zero checks; the crate
  reports the run honestly and hosts own the "registered nothing is
  a configuration error" judgement (documented on `Registry`).
- Pre-existing condition, untouched: the scanner tree carries fmt
  drift in `src/main.rs:277` and `tests/battery.rs` that predates
  this embedding (present at baseline, in code this lane did not
  author). Everything this lane added or edited is fmt-clean; a
  tree-wide `cargo fmt` on the scanner is a separate, Owner-visible
  act, not folded into this landing.
- Nothing was published, pushed, or installed to /opt. Repo
  creation for the crate (qompassai/<name>) is an Owner act that
  follows the name ruling.

## Rename addendum — the instrument is named schisma (2026-12-09)

Owner ruling 2026-12-09 09:44 PT: the instrument is named
**schisma** (the ~2-cent interval by which two nearly-identical
tuning routes disagree — the smallest measurable discrepancy
between two honest derivations), chosen from a four-register
checked field. The "Naming — proposed, not adopted" section above
is superseded by this addendum; its DECISION-OWED is closed:

DECISION-RULED: id=proving-name | date=2026-12-09 | ruling=The instrument's name is schisma (not the proposed "proving"); crate, lib target, and reference embedding renamed; repo creation under qompassai/schisma remains an Owner act

### Register completion (firsthand, 2026-12-09, at the rename)

- **crates.io:** `schisma` → 404 "crate `schisma` does not exist"
  (re-verified at rename; the name is held only once a version
  publishes — nothing was published by this lane).
- **GitHub:** the GitHub connector's `search_repositories` for
  `schisma in:name org:qompassai` returned `total_count: 0`, and
  for `schisma in:name org:NTRanch` returned `total_count: 0` —
  no repo of the name in either org. (Repos named `schisma` exist
  under unrelated third-party owners; the register of record is
  the two estate orgs, and both are free.)
- **MCP Registry:** the official registry API returned zero
  servers for `search=schisma` on both `v0.1/servers` and
  `v0/servers` (`{"servers":[],"metadata":{"count":0}}`). Control:
  `search=schism` returned one server (the unrelated SCHISM
  ocean-model server, `io.github.mansurjisan/schism-mcp`),
  proving the search was live and the zero is a true zero.

Both registers free → the rename proceeded.

### The rename

- Crate: `crate/Cargo.toml` package name and `[lib]` name
  `proving` → `schisma`; `Cargo.lock` regenerated (single-crate
  tree, now `schisma v0.1.0`). The crate is library-only, so the
  lib target is the binary artefact whose name changed.
- Source self-references: `lib.rs` doc header, `report.rs`'s
  human-report header ("schisma verdict for …"), and the test
  battery's crate paths / temp-dir prefix / selftest slug.
- Reference embedding: the scanner's dependency key
  (`schisma = { path = … }`), `selfcheck.rs`, and `main.rs`
  doc/usage references now name `schisma`.
- DESIGN.md: header name line updated with the struck proposal
  (rule 13), §8 addendum records the ruling and the registers.
- **Untouched, by name:** every occurrence of the frozen verdict
  schema string `proving/verdict/1` (the schema field, its
  rendering, its comments, and the battery's assertion of it) —
  see the DECISION-OWED below. A repo-wide grep after the rename
  confirms the only remaining `proving` strings in crate +
  scanner source are that schema string.

### Post-rename gate re-proof (2026-12-09)

- `gates.sh` end-to-end: **PASS** — "ALL GATES PASS".
- Crate `cargo fmt --check`: **PASS** · clippy `--all-targets
  -D warnings`: **PASS** · tests: **PASS — 16/16** (same count as
  pre-rename; the battery is the renamed tree's own).
- Zero-egress structural proof: **PASS** — `cargo tree` lists
  exactly one crate, now reading `schisma v0.1.0`; no
  `[dependencies]`; no network identifiers.
- Host battery (decision_scan): **PASS — 15/15** (same as
  pre-rename).
- Selfcheck positive control: **PASS** (exit 0, 5/5 checks);
  negative control: **PASS** (exit 2, FAIL, `root-1-exists`
  named); verdict report classifies **PRESENT** under
  `lane_record_check`.
- Sweep/selfcheck A/B against the pre-rename release binary
  (preserved before the rebuild): over the same roots
  (guard workspace + this workspace, `--today 2026-12-09 --all`)
  the sweep output is **byte-identical** (1,435 bytes, both exit
  0) — the sweep path carries no instrument name. The selfcheck
  A/B differs in exactly one word on the header line
  (`proving verdict for` → `schisma verdict for`) plus the run
  timestamps; classification is identical (PASS, 5 pass / 0 fail
  / 0 error, exit 0), and both verdict records carry schema
  `proving/verdict/1`.

### Named remainder — the verdict schema string

DECISION-OWED: id=schisma-verdict-schema | programme=selfverify-instrument | raised=2026-12-09 | unblocks=nothing (the string is frozen and consumers key on it as-is) | item=Rule whether the frozen verdict schema string `proving/verdict/1` is ever renamed (e.g. to a schisma schema at a version bump, with a consumer migration) or kept permanently as a historical format string under the schisma name — renaming it is a format act, not part of the name ruling

- The follow-on DECISION-OWED markers above
  (`proving-tranche2-maker-embedding`, `proving-title-embeddings`)
  keep their original ids (they are queue identifiers already in
  the sweep) and now refer to schisma.
- Neither workspace (this one, the scanner's) is a git repo, so
  there was nothing to commit; nothing was published, pushed, or
  installed to /opt. Repo creation (qompassai/schisma) remains an
  Owner act.

## Schema-rename addendum — the verdict schema is `schisma/verdict/1` (2026-12-09)

Owner ruling 2026-12-09 13:31 PT: *"Rename it now —
schisma/verdict/1, reader accepts both."* The DECISION-OWED above
(`schisma-verdict-schema`) is closed:

DECISION-RULED: id=schisma-verdict-schema | date=2026-12-09 | ruling=Rename the verdict schema string now: new writes emit `schisma/verdict/1`; the reader accepts both `schisma/verdict/1` and the pre-rename `proving/verdict/1`; records already written are not rewritten (the phlowgard rename pattern)

### What changed

- **Writer:** `report::verdict_json` now emits the schema from the
  new constant `report::SCHEMA` (`schisma/verdict/1`); the
  Markdown twin's footer names the same constant. The scanner's
  `selfcheck` writes through the crate, so its new verdict records
  carry the new string with no scanner-side change.
- **Reader (new):** the crate previously had no verdict-record
  reader at all. `report::parse_verdict_record` now parses a
  record and validates its `schema` field against
  `report::schema_accepted` — `SCHEMA` or `LEGACY_SCHEMA`
  (`proving/verdict/1`) — returning the record unchanged, so a
  legacy record reads back exactly as written. A foreign schema, a
  missing `schema` field, or a non-object is rejected with
  `Error::Invalid`.

### Census of `proving/verdict/1` occurrences (both trees, post-change)

| Site | Class | Disposition |
|---|---|---|
| `crate/src/report.rs` writer (schema field, Markdown footer) | writer | now emits `schisma/verdict/1` via `SCHEMA` |
| `crate/src/report.rs` `LEGACY_SCHEMA` + doc comments; `crate/src/lib.rs` doc header | reader | names the legacy string as accepted-forever; docs updated |
| `crate/tests/battery.rs:368` | fixture | updated to assert `schisma/verdict/1` |
| `crate/tests/battery.rs` legacy tests (new) | fixture | constructs legacy-string records to prove they still read |
| `DESIGN.md` header, §3.3, §4 example | living design doc | updated to the new string; the §8 addendum's "stays" sentence struck through, dated, pointing here (rule 13) |
| `RECORD.md` lines 23, 185, 215, 219 (this file, above) | record-of-record | untouched — historical statements, true when written |
| `decision-queue-guard-20261209/RECORD.md:199` | record-of-record | untouched — historical; the scanner's future writes carry the new string via the crate |
| Verdict records already written under host data dirs | record-of-record | untouched on disk; they read via the dual-accept reader |

### Post-rename gate re-proof (2026-12-09)

- `gates.sh` end-to-end: **PASS** — "ALL GATES PASS".
- Crate `cargo fmt --check`: **PASS** · clippy `--all-targets
  -D warnings`: **PASS** · tests: **PASS — 18/18** (16 of record
  + 2 new: a verdict written under the old string still reads via
  `parse_verdict_record` and returns byte-identical schema; a
  foreign schema / missing schema / non-object is rejected).
- Zero-egress structural proof: **PASS** (unchanged shape).
- Host battery (decision_scan): **PASS — 15/15**; selfcheck
  positive control **PASS** (exit 0, 5/5), negative control
  **PASS** (exit 2, `root-1-exists` named); the fresh selfcheck
  verdict report classifies **PRESENT** under `lane_record_check`.
- Neither workspace is a git repo, so there was nothing to
  commit; nothing was published, pushed, or installed to /opt.

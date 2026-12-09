# Design — an estate self-verification instrument

**Status:** design + tranche-1 build, 2026-12-09.
**Commissioned by:** Owner ruling 2026-12-09 07:03 PT (Gumroad tranche-2
walk, item #37): *"adapt this so that it's able to help us determine if
things are working as they should where we place it — ie in games, game
makers, animation etc."*
**Name:** **schisma** — ADOPTED by Owner ruling 2026-12-09 09:44 PT
(see §8 addendum). Tranche 1 was built under the proposed name
~~proving~~ (struck 2026-12-09) so the rename was a manifest-and-
references change, not a refactor. The verdict schema string was
renamed by the separate format act of 2026-12-09 (Owner ruling
13:31 PT): new writes carry `schisma/verdict/1`, and the reader
accepts the pre-rename `proving/verdict/1` for records already
written, which are never rewritten.

---

## 1. Origin: what transfers from Super Easy Analytics, what does not

SuperEasyAnalytics v1.2.2 (Blender Defender / PidgeonTools), read in
full by inspection-A (`gumroad-extraction-assist-20261208/inspection-A-tools.md`
§8): a Blender add-on that (a) logs usage time per file / render /
freelancer statistics as JSON in a user data folder
(`functions/json_functions.py`, `functions/main_functions.py`,
`functions/handler_functions.py`), and (b) ships scene-inspection
highlight tools (`operators.py`, `panels.py`) that surface items in the
scene for the user's attention.

**Transfers — the instrumentation pattern:**

1. *In-situ logging to a local structured record.* The add-on lives
   inside the host (Blender), observes the host's own activity, and
   writes a structured JSON record into a local user-data folder. The
   record outlives the session and can be read back later.
2. *Inspection highlighting.* The host's own UI names and highlights
   what deserves a second look, where it sits, instead of leaving the
   user to diff raw state by eye.

**Does not transfer:**

- Usage analytics for its own sake (time-per-file statistics, the
  "default cube cemetery" counter). The estate's question is not "how
  much was this used" but "is it working as it should".
- Any vendor-telemetry shape. The estate posture is no telemetry:
  nothing leaves the machine, ever (see §5 — this is enforced by
  construction, not by policy).

## 2. The question the instrument answers

> **Is this working as it should, here, now — in the place where it
> is placed?**

Every estate surface currently answers that question from the outside:
a lane runs gates against it, a checker classifies its record, a human
opens it and looks. Those stay. What is missing is the surface's own
answer, produced *in situ*, on demand, in a record the existing gate
culture can consume: a game that can report its own frame/render
health and asset-load completeness; a game maker that can report its
last build/export actually conformed; an animation pipeline stage that
can report its determinism spot-checks agree. The instrument is the
shared mechanism for producing that answer — one crate, embedded per
surface, each surface registering the checks that mean "working as it
should" *for that surface*.

## 3. Architecture

A small Rust library crate. A host surface embeds it and gets three
mechanisms:

### 3.1 Probe log (the event record)

An append-only **JSONL** log in the host's data directory: one complete
JSON object per line —

```json
{"v":1,"seq":41,"ts_ms":1796832000123,"ts":"2026-12-09T07:20:00.123Z","host":"decision-scan","kind":"selfcheck-start","data":{"roots":2}}
```

*Why JSONL and not a bespoke record shape:* a line is the unit of
append, of damage (a torn final line loses one event, not the log),
of hand inspection (`tail`, `rg`), and of machine consumption — every
estate checker already reads line-oriented text with bounded scans.
One object per line keeps the log streamable and diffable; a single
pretty-printed JSON document would do none of those. Field order is
fixed, object keys are sorted, so two runs over the same events
produce byte-identical lines apart from timestamps and sequence
numbers (determinism discipline).

The host records events at the points where it *does* things
(startup, asset load, export, evaluation). Events are evidence, not
verdicts; verdicts come from checks.

### 3.2 Check registry (declared invariants)

The host registers named checks at startup. A check is:

- an **id** (kebab-case slug, unique per host, ≤ 64 chars),
- a one-line **description** of the invariant,
- an **expectation** over the observed value:
  `Equals(v)` · `InRange{min, max}` (numeric, inclusive) ·
  `AtLeast(min)` · `AtMost(max)` (counts and measures) ·
  `IsTrue` (state predicates) · `Contains(needle)` (substring for
  strings, element for arrays),
- a **probe**: a closure that observes the host's live state and
  returns a JSON value, or an error string when it cannot observe.

Evaluation is **on demand** (`Registry::evaluate()`) — a host calls it
from its own tick, menu action, CLI subcommand, or shutdown hook; the
crate deliberately owns no thread and no timer, so embedding it can
never change the host's scheduling. A probe that errors or panics
produces outcome **ERROR** (the instrument could not measure), kept
distinct from **FAIL** (it measured, and the value is out of family).
The run verdict is PASS only when every check passes; the counts
(pass / fail / error) are always reported, never folded away.

Registry bounds: ≤ 256 checks per host, duplicate ids rejected at
registration — a host that cannot enumerate its invariants has a
design problem the registry surfaces immediately, at startup, not at
evaluation time.

### 3.3 Inspection surface (the highlight, generalised)

An evaluation renders two ways from the same data:

- **Machine:** a verdict record (JSON, schema `schisma/verdict/1`,
  §4), written atomically into the host's data directory.
- **Human:** a text/Markdown report that lists **out-of-family items
  first** — each with check id, expectation, observed value, and the
  probe's note — and summarises the passing set after. This is the
  add-on's scene-highlight generalised: the *data model* is the
  highlight (every out-of-family item is named, located by id, and
  carries its evidence); any richer rendering (a game UI overlay, an
  editor panel painting the offending node) is a host-side view over
  the same evaluation, never a second mechanism.

## 4. The verdict record, and the estate's gate culture

```json
{
  "checks": [
    {"expected": "in-range [2026, 2100]", "id": "clock-in-range",
     "note": null, "observed": 2026, "outcome": "PASS"}
  ],
  "counts": {"error": 0, "fail": 0, "pass": 1},
  "finished_ts": "2026-12-09T07:20:00.456Z", "finished_unix_ms": 1796832000456,
  "host": "decision-scan", "schema": "schisma/verdict/1",
  "started_ts": "2026-12-09T07:20:00.123Z", "started_unix_ms": 1796832000123,
  "verdict": "PASS"
}
```

Integration, not a parallel culture:

- The Markdown twin of every verdict record carries a
  `## Gate verdicts` section whose lines use the estate verdict tokens
  (`PASS` / `FAIL`), so `lane_record_check` classifies a verdict
  report **PRESENT** by its existing contract — a surface's self-check
  becomes a record a coordinator can gate on without new tooling.
- Verdict tokens and counts are the same vocabulary the lane records
  already use; a consolidated accounting can cite a surface's latest
  verdict exactly as it cites a lane's gate section.
- The marker discipline is untouched: anything only the Owner can
  decide that an evaluation surfaces (a permanently failing invariant
  that needs a ruling, not a fix) is raised by the *host's* record as
  a DECISION-OWED marker, as today. The instrument produces evidence;
  it does not queue decisions itself.

## 5. Local-only, by construction

- **Zero dependencies.** The crate is `std`-only — there is no HTTP
  client in its dependency tree because there is no dependency tree.
  `cargo tree` for the crate lists exactly one line: itself.
- **No network surface in the source.** The crate never names
  `std::net` or any socket type; the gate script greps the source for
  network identifiers as a standing structural check, so a future edit
  that reaches for a socket fails the gate, not just a review.
- **Data stays put.** All writes go under a data directory the host
  chooses; the crate offers an XDG resolver
  (`$XDG_DATA_HOME/<app>`, else `$HOME/.local/share/<app>`) and never
  writes anywhere else.
- **Bounded retention, declared.** The probe log rotates by size
  (defaults: 1 MiB per file × 4 files per host, both configurable,
  enforced on append — the oldest file is dropped at rotation). The
  verdict directory keeps the newest 64 verdict records (JSON +
  Markdown twins), pruned on write. A host's total instrument
  footprint is therefore bounded by numbers stated in its own config,
  not by how long it runs.

## 6. Placement points — first checks per surface class

Named now so tranche 2+ embeddings start from a list, not a blank
page. (Embedding into any shipped title or maker is a later, separate
act; tranche 1 embeds in one tool surface only — §7.)

### Games (light-show, MoonDeep, torogao titles)

| Check | Expectation |
|---|---|
| `frame-pacing` — p95 frame time over the last N seconds | InRange under the title's frame budget |
| `render-errors` — GL/renderer error count since start | Equals 0 |
| `assets-complete` — manifest assets loaded vs manifest total | Equals (loaded == total) |
| `state-machine-legal` — current state ∈ declared state set, transitions taken ⊆ declared edges | IsTrue |
| `save-roundtrip` — write probe save, read back, compare digest | Equals |

### Game makers (ardor, meister)

| Check | Expectation |
|---|---|
| `last-build-verdict` — the maker's own build gate result for the open project | Equals "PASS" |
| `export-census-agree` — exported file census (two enumerations) | Equals (counts agree) |
| `template-conformance` — project tree matches its template's declared shape | IsTrue |
| `undo-stack-bounded` — command-stack depth vs its declared cap (editor command-stack standard) | AtMost(cap) |

### Animation (torogao / lumen pipeline)

| Check | Expectation |
|---|---|
| `curve-determinism` — re-evaluate a frozen clip at fixed times, compare against the banked digest | Equals |
| `export-census-agree` — GLB node/morph census, writer vs reader | Equals |
| `rig-invariants` — bone count, named-bone presence, weight-sum per vertex ∈ [1−ε, 1+ε] | InRange |
| `facestate-panel-complete` — declared Fac_ panel entries all present in the export | IsTrue |

## 7. Tranches

- **Tranche 1 (this build):** the crate + one reference embedding in
  `decision_scan`, the decision-queue scanner — chosen because it is
  a small, single-purpose estate CLI whose whole job is already
  "report whether the records are as they should be"; its self-check
  is the instrument's first honest use (the tool proves its own
  marker grammar, its sweep machinery, its data dir, and its clock,
  in situ, and writes the verdict where the daily sweep's operator
  can find it). The embedding is additive: a `selfcheck` subcommand;
  the scanner's existing behaviour is regression-gated byte-identical.
- **Tranche 2 (proposed, Owner-gated):** first maker embedding
  (ardor or meister export verification, §6).
- **Tranche 3 (proposed, per-title Owner acts):** in-title embeddings
  for shipped games.

## 8. Naming

Proposed: **proving** — the act the instrument performs: proof-testing
a thing in place (the proving ground, the proof house; a surface
*undergoes proving* and earns its verdict). Checked 2026-12-09:

| Register | Result |
|---|---|
| crates.io | FREE — `owners proving` → 404 "crate `proving` does not exist" (via the registered crates.io connector; an observation, not a reservation — the name is held only once a version publishes) |
| GitHub (qompassai / NTRanch) | No repo of the name in either org (web search, 2026-12-09); repo creation is an Owner act in any case |
| MCP Registry | No server of the bare name found; nearest neighbours are different names in a different field (Proving Lab, `dev.provinglab/…`, citation capture; Assura / Proof-MCP, formal proof) |

Alternates checked the same day, with their footnotes, so the Owner's
ruling is informed rather than a rubber stamp:

- **proofmark** — crates.io free, but the MCP space is occupied by
  neighbours (`proofmarks`, an AI-writing marker; `proofmark-files`).
- **trysquare** — crates.io free, but an MCP server family
  (TrySquare Reference Tools) and a GitHub project of the name exist.
- **gonogo** — crates.io free, but an official-registry MCP server
  (`team.gonogo/gonogo`, verified publisher) holds the name.
- **truing** — crates.io free, but a hosted MCP service of the exact
  name (Truing, UK company verification) is live.
- **seatrial** — crates.io free, but a PyPI tool of the name already
  applies the same sea-trial metaphor to agent setups.
- **feeler**, **prooftest** — crates.io free; not carried further
  (feeler reads thin for a verdict instrument; prooftest is a blunt
  compound). Available if the Owner prefers them.

### §8 addendum — name ruled: schisma (2026-12-09)

Owner ruling 2026-12-09 09:44 PT: the instrument is named **schisma**
(the ~2-cent interval by which two nearly-identical tuning routes
disagree — the smallest measurable discrepancy between two honest
derivations), chosen from a four-register checked field (quantum /
nautical / musical / Latin). Register completion, firsthand
2026-12-09: crates.io `schisma` → 404 (free, re-verified at rename);
GitHub — `search_repositories` for `schisma in:name org:qompassai`
and `org:NTRanch` both returned `total_count: 0` (no repo of the name
in either org); MCP Registry — the official registry API
(`v0.1/servers?search=schisma`, and `v0`) returned zero servers
(control query `search=schism` returned the unrelated SCHISM ocean-
model server, proving the search was live). The crate, its lib
target, its test battery, and the `decision_scan selfcheck`
reference embedding were renamed accordingly; gate re-proof is in
RECORD.md's rename addendum. ~~The verdict schema string stays
`proving/verdict/1` (frozen format; see the DECISION-OWED there).~~
Superseded 2026-12-09: by Owner ruling 2026-12-09 13:31 PT the
schema string was renamed as a format act — new writes carry
`schisma/verdict/1`; the reader accepts both strings and records
written under `proving/verdict/1` are never rewritten (see
RECORD.md's schema-rename addendum).

## 9. Non-goals

- No telemetry, aggregation, upload, or phone-home — §5 is the whole
  section on that, permanently.
- No MCP surface. Estate doctrine is skill-first, server-on-evidence:
  a crate + the host's own CLI is the surface; an MCP wrapper
  graduates only on demonstrated need from a real consumer.
- No replacement for lane gates. The instrument is the surface's own
  testimony; lane gates remain the independent check on it — the same
  relationship a pilot's instruments have to the ground crew's
  inspection.
- No daemon, no timer thread, no background work of any kind (§3.2).

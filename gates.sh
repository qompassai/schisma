#!/usr/bin/env bash
# gates.sh — every gate for the self-verification instrument
# (selfverify-instrument-20261209), runnable end to end.
#
#   1. crate: fmt, clippy (-D warnings), tests
#   2. zero-egress structural proof: cargo tree is exactly the crate;
#      no network identifiers in the crate source; no [dependencies]
#   3. host (decision_scan): its 15-test battery still passes;
#      selfcheck positive control (exit 0, PASS) and negative control
#      (exit 2, FAIL, failing check named); verdict report classifies
#      PRESENT under lane_record_check
#
# The sweep A/B regression (pristine vs embedded binary over a frozen
# corpus, byte-identical) is a one-time proof recorded in RECORD.md;
# it is not re-runnable from this script because it needs the pristine
# binary, which no longer exists once the embedding lands.
set -euo pipefail

export PATH="$HOME/.cargo/bin:$PATH"
export RUSTC_WRAPPER=

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CRATE="$HERE/crate"
SCANNER="$HOME/workspace/decision-queue-guard-20261209/scanner"
CHECKER="$HOME/workspace/custom-skills/local-lane-record-gate/target/release/lane_record_check"

echo "== crate: fmt =="
cargo fmt --check --manifest-path "$CRATE/Cargo.toml"
echo "== crate: clippy =="
cargo clippy --offline --all-targets --manifest-path "$CRATE/Cargo.toml" -- -D warnings
echo "== crate: tests =="
cargo test --offline --manifest-path "$CRATE/Cargo.toml"

echo "== zero-egress structural proof =="
tree_lines="$(cargo tree --offline --manifest-path "$CRATE/Cargo.toml" | wc -l)"
test "$tree_lines" -eq 1 || { echo "FAIL: cargo tree has $tree_lines lines, want 1"; exit 1; }
if rg -n 'std::net|TcpStream|TcpListener|UdpSocket|SocketAddr|reqwest|hyper|ureq' "$CRATE/src"; then
    echo "FAIL: network identifier found in crate source"
    exit 1
fi
if rg -n '^\[dependencies\]' "$CRATE/Cargo.toml"; then
    echo "FAIL: crate gained a [dependencies] section"
    exit 1
fi
echo "zero-egress: cargo tree = 1 crate, no network identifiers, no [dependencies]"

echo "== host: battery =="
cargo test --offline --manifest-path "$SCANNER/Cargo.toml"
cargo build --release --offline --manifest-path "$SCANNER/Cargo.toml"
BIN="$SCANNER/target/release/decision_scan"

echo "== host: selfcheck positive control =="
DEMO="$(mktemp -d)"
trap 'rm -rf "$DEMO"' EXIT
"$BIN" selfcheck --data-dir "$DEMO/data" "$SCANNER/.." > "$DEMO/positive.txt" 2>/dev/null
grep -q 'PASS — 5 pass, 0 fail, 0 error' "$DEMO/positive.txt"
verdict_md="$(ls "$DEMO"/data/verdicts/*.md)"
echo "== host: verdict report is gate-shaped (lane_record_check) =="
"$CHECKER" "$verdict_md"

echo "== host: selfcheck negative control =="
set +e
"$BIN" selfcheck --data-dir "$DEMO/data" /definitely/not/a/real/root > "$DEMO/negative.txt" 2>/dev/null
rc=$?
set -e
test "$rc" -eq 2 || { echo "FAIL: negative control exit $rc, want 2"; exit 1; }
grep -q 'FAIL' "$DEMO/negative.txt"
grep -q 'root-1-exists' "$DEMO/negative.txt"

echo "ALL GATES PASS"

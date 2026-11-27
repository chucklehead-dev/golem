#!/usr/bin/env bash
# Writes each model's tables into docs/walkthroughs/README.md, between
# the marker lines named for the model: its invariants (the conjuncts of its
# safe val, each with what it means, the code that enforces it and the tests
# that check it, from //quint:enforces and //quint:checks), its actions
# (the connect driver that runs each) and its assumptions (its // @assume
# lines, each with the tests that go past it, //quint:exercises, and the
# production checks that watch it, //quint:monitors). With -check it writes
# nothing and fails when a table is stale (CI). Either way it fails when an
# invariant has no enforcing code or no test, an assumption no test or no
# monitor, an annotation or driver names something the model lacks, or a
# design document's marked claim (a paragraph or list item beginning
# Claim:) cites nothing or what its model lacks.
#
# Needs quint, and the gotogether CLI at the version go.mod requires:
#   go install "github.com/chucklehead-dev/gotogether/cmd/gotogether@$(go list -m -f '{{.Version}}' github.com/chucklehead-dev/gotogether)"
set -euo pipefail
cd "$(dirname "$0")/.."
case ${1:-} in
  "") mode=-write ;;
  -check) mode=-check ;;
  *) echo "usage: model/invariants.sh [-check]" >&2; exit 2 ;;
esac
GOTOGETHER=${GOTOGETHER:-gotogether}

# Each model, what it requires, the design documents whose claims cite it
# (- for none), then the packages it scans. Annotations name their model
# (//quint:enforces attempts.withinBound), so a package may carry several
# models'; a connect driver whose Config names another model's spec is left
# out of this model's actions. A document's claims are checked against one
# model, so a document cites one model's names.
models=(
  "publication enforced,checked,driven,exercised,monitored - ./gateway/snapshot ./gateway/proxy ./gateway/telemetry ./control/... ./cmd/golem-control"
  "exposure enforced,checked,driven,exercised,monitored,cited docs/adr/0031-soft-budgets.md ./gateway/limit ./control/spend ./control/metrics"
  "attempts enforced,checked,driven - ./gateway/proxy ./gateway/route ./gateway/telemetry"
)

fail=0
for entry in "${models[@]}"; do
  read -r m require claims dirs <<<"$entry"
  claimFlags=()
  if [ "$claims" != - ]; then claimFlags=(-claims "$claims"); fi
  # The .md is the source and lmt writes the .qnt (make tangle), so the
  # spec is the .qnt and the document plain Markdown (-literate=false).
  # shellcheck disable=SC2086 # dirs is a list of patterns
  "$GOTOGETHER" invariants -spec "model/$m.qnt" -literate=false -invariant safe \
    -links name -require "$require" "${claimFlags[@]}" "$mode" docs/walkthroughs/README.md $dirs || fail=1
done
exit $fail

# golem: contributing

How to build golem, what to run before a commit, and how its code and
comments are written. What testing exists is in [testing.md](testing.md);
the code's map is the [orientation](walkthroughs/README.md).

## Building

golem builds with Go 1.27.4 or later, the version `go.mod` states (1.27.4
fixes a net/http vulnerability reachable from the gateway's request path).
With `GOTOOLCHAIN=auto`, Go's default, an older `go` downloads it. The
Dockerfile's `GO_VERSION` and CI (`go-version-file: go.mod`) follow
`go.mod`; change them together.

## Before a commit

- `gofmt -l .` prints nothing; `go build ./...` and `go vet ./...` pass.
- `staticcheck ./...` is clean, except the ST1005 findings on error strings
  that start with the proper noun "Entra".
- `go test -short ./...`. The Valkey tests need a server
  (`GOLEM_VALKEY_ADDR=127.0.0.1:6379`); without one they skip. The model
  tests need quint, or the models compiled once with
  `make -C model compiled` (testing.md, The models); without either they
  skip.
- After editing a config kind's field comments in `lib/api/v1alpha1`,
  regenerate the chart's CRDs: `GOLEM_UPDATE_CRDS=1 go test ./internal/crdgen/`.
- `helm lint deploy/charts/*` after a chart change.
- `model/invariants.sh -check` after changing a model's invariants or code
  annotated with them (see Model invariants, below).

`internal/doccheck` fails when a Go comment cites an ADR that is now a
stub, or a doc's section number (see below). `internal/archtest` fails on
an import that crosses the layers.

## Model invariants

A model's invariants are the conjuncts of its `safe` val. A new one needs
three things, or CI's `model/invariants.sh -check` fails:

- a comment directly above the val saying what it means (the table shows
  its first sentence);
- `//quint:enforces <model>.<name>` on the function, type or statement
  whose logic makes it hold, and `//quint:checks <model>.<name>` on each
  Test or Fuzz function that fails if it breaks, in a package
  `model/invariants.sh` scans for that model. The model's name is
  needed because two models have a `withinBound`;
- the tables written again: `model/invariants.sh` (needs quint and the
  gotogether CLI at go.mod's version; the script says how to install it).

A new action that the model's `step` takes needs its connect driver to
run it, in a package the script scans for that model; the check fails on
an action no driver runs. A package may hold several models' connect
tests and annotations: each run leaves out drivers whose `connect.Config`
names another model's spec.

The tables link to files, not lines, so moving code leaves them current.
Renaming or moving an annotated function, or a test, needs the script run
again.

### Model assumptions

What a model leaves out on purpose, and the real system does not, is a
listed assumption: a line of its own in one of the model's quint blocks,
`// @assume <name>: <what the model leaves out, and what the code does>`.
Several of golem's worst bugs were assumptions no model stated (a
counter's retention, one signing key, a restart that keeps state). Each
listed one needs, or CI fails:

- `//quint:exercises <model>.<name>` on a test that goes past it (a
  rotated key, a deleted document, a ledger outage);
- `//quint:monitors <model>.<name>` on the production check that watches
  it: the metric an alert in operations.md reads, or the function that
  classifies the failure for it.

The assumptions tables in the orientation page are generated with the
others. A model change that gives up something the code still has (a
second key, a bounded queue, a counter's retention) adds its line.

### Claims in design documents

A sentence of a design document that the models check is marked: a
paragraph or list item beginning `Claim:`, citing the property that makes
it true, `(prop: withinBound)`, or the assumption it rests on,
`(assume: knownSpendCurrent)`. `model/invariants.sh` lints the documents
it names (now ADR 0031, against the exposure model): a claim citing
nothing, or a name the model lacks, fails, and so does one citing a
property nothing enforces and checks, or an assumption nothing targets.
Unmarked prose is not read. A document's claims cite one model; mark only
claims a model states, and drop the marker from a claim the decision no
longer makes.

## Writing comments

Comments say what the code does and why, in plain sentences of at most
about 25 words, with at most one colon or semicolon a sentence. Shorter is
better.

- No section or issue numbers. Sections are renumbered whenever a doc is
  edited, and an issue is closed. Name the doc, or the section's title, if
  the reader needs it: "(operations.md, Emergency revocation)".
- Cite an ADR by the record that holds the decision now. A superseded or
  consolidated record is a one-line stub (docs/adr/README.md lists them).
  Put the citation at the end of a sentence, in parentheses, never in the
  middle.
- Plans and history go in docs, or in a `TODO(ADR nnnn):` or `TODO:` line,
  not in the description of what the code does now.
- Never a letter for a concept ("B" for the spend boundary), and never a
  word the code also uses for something else. "Lease" is only the
  snapshot's authorization lease; "slice" is only Go's.
- A doc comment starts with the name it documents, in a full sentence:
  "ErrStale means ...", not "ErrStale: ...".

For example, a struct's fields:

```go
// fence is the fence this replica claimed at start; claimed reports
// whether that claim succeeded. deposed becomes true, permanently, once
// another replica holds the fence.
```

The [glossary](walkthroughs/README.md#glossary) has the words the code
uses for golem's concepts.

## JSON

New code uses `encoding/json/v2` and `encoding/json/jsontext`: strict
decoding (`RejectUnknownMembers`), token-level scans, `omitzero`. The v1
`encoding/json` stays only where a dependency needs it, as
`sigs.k8s.io/yaml` does for the config kinds, and in code not yet moved.
Moving existing code is its own change, with its tests.

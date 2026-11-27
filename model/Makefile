# Tangles the literate models with lmt and checks them.
# Needs quint (npm i -g @informalsystems/quint) and lmt (go install github.com/driusan/lmt@latest).
QUINT ?= quint
LMT ?= lmt
GOTOGETHER ?= gotogether
MODELS = publication exposure attempts

.PHONY: all check tangle verify-tangled invariants check-invariants compiled
all: check

%.qnt: %.md
	$(LMT) $<

tangle: $(MODELS:=.qnt)

# Each check script starts with quint typecheck.
check: tangle
	QUINT=$(QUINT) ./check.sh
	QUINT=$(QUINT) ./check-exposure.sh
	QUINT=$(QUINT) ./check-attempts.sh

# CI: the committed .qnt files must match the markdown.
verify-tangled:
	@for m in $(MODELS); do cp $$m.qnt /tmp/$$m.qnt.committed; done
	$(LMT) $(MODELS:=.md)
	@for m in $(MODELS); do diff -u /tmp/$$m.qnt.committed $$m.qnt; done

# Each model's invariant and action tables in docs/walkthroughs/README.md
# (gotogether invariants): invariants writes them, check-invariants fails
# when one is stale or an invariant lacks its //quint:enforces or
# //quint:checks (CI).
invariants:
	./invariants.sh

check-invariants:
	./invariants.sh -check

# Each connect test's model compiled for gotogether's Go evaluator, beside
# its spec and not committed (4 to 8 MB each). Then GOTOGETHER_COMPILED=1
# go test, or go test where quint is not installed, generates the model
# tests' traces without quint, several times faster. A model edit makes a
# compiled model stale: the tests then fail until this is run again.
compiled: tangle
	$(GOTOGETHER) compile -quint $(QUINT) -spec publication.qnt -main design
	$(GOTOGETHER) compile -quint $(QUINT) -spec exposure.qnt -main exposureDesign
	$(GOTOGETHER) compile -quint $(QUINT) -spec attempts.qnt -main gateway
	$(GOTOGETHER) compile -quint $(QUINT) -spec attempts.qnt -main gatewayWide

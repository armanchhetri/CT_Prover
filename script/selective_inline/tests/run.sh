#!/bin/sh
# Runs memfact.bpl three ways and checks the number of Boogie errors:
#   stock (as bam writes it)               0 errors
#   apply.py (default options)             1 error, the obligation in priv
#   apply.py --context-budget 100          0 errors (priv inlined again)
# Needs boogie on PATH, as the pipeline does.
cd "$(dirname "$0")"
T=$(mktemp -d)
fail=0
check() {   # name, expected errors, bpl
	out=$(boogie /doModSetAnalysis /errorLimit 0 "$3")
	n=$(printf '%s\n' "$out" | grep -c "Error:")
	if [ "$n" -eq "$2" ]; then r=ok; else r=FAIL; fail=1; fi
	printf '%-28s %d errors (expected %d)  %s\n' "$1" "$n" "$2" "$r"
	printf '%s\n' "$out" | grep "Error:" | sed 's/^/    /'
}
check stock 0 memfact.bpl
cp memfact.bpl "$T/default.bpl"
python3 ../apply.py "$T/default.bpl" >/dev/null
check "selective, default" 1 "$T/default.bpl"
cp memfact.bpl "$T/budget.bpl"
python3 ../apply.py "$T/budget.bpl" --context-budget 100 >/dev/null
check "selective, budget 100" 0 "$T/budget.bpl"
rm -rf "$T"
exit $fail

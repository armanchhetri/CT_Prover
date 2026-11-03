#!/bin/sh
# Runs every tests/*.bpl three ways, each through the round loop of the
# pipeline (Boogie, then rounds.py until no bam invariant or added clause
# fails), and checks the number of alarms ("This assertion might not hold")
# against the file's first line, `// expect: stock A, no-cell-requires B, default C`:
#   stock              the file as bam writes it
#   no-cell-requires   apply.py --no-cell-requires (contracts restate parameters only)
#   default            apply.py
# Needs boogie on PATH, as the pipeline does.
cd "$(dirname "$0")"
HERE=$(pwd)
T=$(mktemp -d)
fail=0
alarms() {  # bpl -> alarms after the round loop
	i=0
	boogie /doModSetAnalysis /errorLimit 0 "$1" > "$T/r$i.txt"
	cur=$1
	while python3 -c "import sys; sys.path.insert(0, '$HERE/..'); import rounds; sys.exit(0 if rounds.pending('$T/r$i.txt', '$cur') else 1)"; do
		(cd "$T" && python3 "$HERE/../rounds.py" "r$i.txt" "$cur" "$T/b$((i+1)).bpl" > /dev/null)
		i=$((i+1)); cur=$T/b$i.bpl
		boogie /doModSetAnalysis /errorLimit 0 "$cur" > "$T/r$i.txt"
	done
	grep -c "This assertion might not hold" "$T/r$i.txt"
}
check() {   # test, mode, expected, bpl
	n=$(alarms "$4")
	if [ "$n" -eq "$3" ]; then r=ok; else r=FAIL; fail=1; fi
	printf '%-20s %-18s %d alarms (expected %d)  %s\n' "$1" "$2" "$n" "$3" "$r"
}
for f in *.bpl; do
	t=${f%.bpl}
	set -- $(head -1 "$f" | sed 's/[^0-9 ]//g')
	check "$t" stock "$1" "$f"
	cp "$f" "$T/nc.bpl"; python3 ../apply.py "$T/nc.bpl" --no-cell-requires > /dev/null
	check "$t" no-cell-requires "$2" "$T/nc.bpl"
	cp "$f" "$T/d.bpl"; python3 ../apply.py "$T/d.bpl" > /dev/null
	check "$t" default "$3" "$T/d.bpl"
done
rm -rf "$T"
exit $fail

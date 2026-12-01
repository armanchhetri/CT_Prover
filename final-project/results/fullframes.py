import sys, os, json
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "script", "selective_inline"))
import demand, apply
def frames(full):
    entry = apply.find_entry(full)
    prod = demand.Product(full, entry)
    allp = {n for n, p in prod.P.procs.items() if p.has_body}
    return demand.frame_count(prod, allp)
for f in sys.argv[1:]:
    try: print(f, frames(f))
    except Exception as e: print(f, "ERR", e)

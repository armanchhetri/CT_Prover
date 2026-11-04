# Runs findbuginboogie (steps 2 and 3) on a prepared one_and_two_and_three:
# decrypt-bool-0.bpl (bam-7) and decrypt-tmp.bpl (bam-5) from the authors' decrypt.bpl.
import os, sys
sys.argv = ["findbuginboogie.py", "--selinline"]
sys.path.insert(0, os.path.join(os.environ["CT_ROOT"], "script", "vfct_analysis"))
os.chdir(os.path.dirname(os.path.abspath(__file__)))
import findbuginboogie
print(findbuginboogie.findbuginboogie("decrypt"))

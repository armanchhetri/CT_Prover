#!/usr/bin/python3

import os
import pandas as pd
import subprocess
import shlex
import time
import json
import threading
import re

import sys

CT_ROOT = os.environ.get(
    "CT_ROOT",
    os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..")),
)
# arg1 前缀名 arg2 bool or shadow

# Selective inlining (script/selective_inline): before the first Boogie run of
# each stage, the product is rewritten so that only the procedures the
# obligations depend on stay {:inline 1}; the others become verified contracts.
# Switched on by the flag --selinline on the vfct_find_bug.py command line
# (this module runs in that process); without it the pipeline is the stock one.
# CT_SI_OPTS passes options to apply.py (for example "--context-budget 100").
SI = "--selinline" in sys.argv[1:]
SI_DIR = os.path.join(CT_ROOT, "script", "selective_inline")
SI_OPTS = os.environ.get("CT_SI_OPTS", "")
SI_MAX_PROMOTE = 6
if SI:
	sys.path.insert(0, SI_DIR)
	import rounds as si_rounds

errorline = set()
ress = []
res = []
name = []
boolverif = []
shadowverif = []
vetime = []

def runcommand(command, file = subprocess.PIPE, workdir = os.getcwd()+"/one_and_two_and_three"):
    print(command)
    print("")
    args = shlex.split(command)
    if file != subprocess.PIPE:
        with open(workdir+"/"+file, "w") as f:
            file = f
            st = time.time()
            process = subprocess.Popen(args, stdout=file, stderr=subprocess.PIPE, text=True, cwd=workdir)
            process.wait()
            end = time.time()
    else:
        st = time.time()
        process = subprocess.Popen(args, stdout=file, stderr=subprocess.PIPE, text=True, cwd=workdir)
        process.wait()
        end = time.time()
    
    if(process.returncode != 0):
        print(process.communicate()[1])
    return end - st

def Still_has_false_loop_inv(filename):
	filename = "one_and_two_and_three/" + filename
	file_object = open(filename, 'r')
	try:
		lines = file_object.readlines()
	finally:
		file_object.close()

	errs = r'.*Error:.*This loop invariant might not.*'
	posr = r'bpl\(.*,'
	for line in lines:
		if re.match(errs, line):
			return True
	
	return False 

def readerrorline():
	global errorline
	with open("one_and_two_and_three/errorline.txt","r") as file:
		set_str = file.read()
		if set_str == "":
			my_set = set()
		else:
			my_set = set(map(int, set_str.split(',')))
		errorline = errorline | my_set


def si_apply(suffix, promoted):
	"""Rewrite <arg1>-<suffix>-0.bpl by selective inlining (apply.py). The input
	is kept as <arg1>-<suffix>-0-full.bpl; a redo after a promotion starts from
	that copy with the promoted procedures inlined."""
	boogiefile = arg1 + "-" + suffix + "-0.bpl"
	full = arg1 + "-" + suffix + "-0-full.bpl"
	if promoted:
		runcommand("cp " + full + " " + boogiefile)
	cmd = sys.executable + " " + os.path.join(SI_DIR, "apply.py") + " " + boogiefile
	cmd += " --report " + arg1 + "-" + suffix + "-si.json"
	if not promoted:
		cmd += " --save " + full
	else:
		cmd += " --inline " + ",".join(promoted)
	if SI_OPTS:
		cmd += " " + SI_OPTS
	log = arg1 + "-" + suffix + "-si.log"
	time = runcommand(cmd, log)
	with open("one_and_two_and_three/" + log) as f:
		print(f.read())
	return time


def si_promoted(suffix):
	name = "one_and_two_and_three/" + arg1 + "-" + suffix + "-si-promote.txt"
	if not os.path.exists(name):
		return set()
	with open(name) as f:
		return set(l.strip() for l in f if l.strip())


def runtillnoerrloopinv(suffix, vertime):
	global res
	totaltime = 0
	global errorline
	promoted = []
	while True:
		item, txtfile, t = rounds_of(suffix, vertime, promoted)
		totaltime = totaltime + t
		new = sorted(si_promoted(suffix) - set(promoted)) if SI else []
		if not new or len(promoted) >= SI_MAX_PROMOTE:
			break
		# a public-return postcondition failed: redo the stage with it inlined
		promoted = promoted + new
		print("selective-inline: redo " + suffix + " with " + ", ".join(new) + " inlined")
	finish_rounds(suffix, item, txtfile, totaltime)
	return errorline_count()


def rounds_of(suffix, vertime, promoted):
	"""The invariant loop of one stage; returns (rounds - 1, last report, time)."""
	global errorline
	totaltime = 0
	errorline = set()
	txtfile = arg1 + "-"+ suffix + "-0"+ ".txt"
	boogiefile = arg1  + "-"+ suffix +"-0" + ".bpl"
	if SI:
		totaltime = totaltime + si_apply(suffix, promoted)
	# boogiefile2 = arg1 + "-" + suffix + "-2.bpl"
	time = runcommand("boogie /doModSetAnalysis /errorLimit 0 /timeLimit 3600 " + boogiefile, txtfile)
	totaltime = totaltime + time
	with open("one_and_two_and_three/vrtime-use.txt","a") as file:
		file.write(f"{time}\t")
		file.write("\n")
		print(time)
		print("\n")
	vertime.append(time)
	# time = runcommand("SecondAnalysis.py " + txtfile +" "+ boogiefile+" " + boogiefile2)
	# totaltime = totaltime + time
	# readerrorline()
	# txtfile = arg1 + "-" + suffix + "-2.txt"
	# time = runcommand("boogie /doModSetAnalysis /errorLimit 0 /timeLimit 3600 " + boogiefile2 ,  txtfile)
	# totaltime = totaltime + time


	item = 0
	cur = boogiefile
	while Still_has_false_loop_inv(txtfile) or (SI and si_rounds.pending("one_and_two_and_three/" + txtfile, "one_and_two_and_three/" + cur)):
		boogiefile = arg1 + "-" + suffix +"-" + str(item)  +".bpl"
		boogiefile2 = arg1 + "-" + suffix +"-"+ str(item + 1) +".bpl"
		if SI:
			time = runcommand(sys.executable + " " + os.path.join(SI_DIR, "rounds.py") + " " + txtfile + " " + boogiefile + " " + boogiefile2 + " " + arg1 + "-" + suffix + "-si-promote.txt")
		else:
			time = runcommand("SecondAnalysis.py " + txtfile +" "+ boogiefile+" " + boogiefile2)
		cur = boogiefile2
		totaltime = totaltime + time
		readerrorline()
		txtfile = arg1 + "-" + suffix  + str(item + 1) + ".txt"
		time = runcommand("boogie /doModSetAnalysis /errorLimit 0 /timeLimit 3600 " + boogiefile2 ,  txtfile)
		with open("one_and_two_and_three/vrtime-use.txt","a") as file:
			file.write(f"{time}\t")
			file.write("\n")
			print(time)
			print("\n")
		vertime.append(time)
		totaltime = totaltime + time
		item = item + 1
	return item, txtfile, totaltime


def errorline_count():
	with open("one_and_two_and_three/errorline.txt","r") as file:
		set_str = file.read()
		return 0 if set_str == "" else len(set(map(int, set_str.split(','))))


def finish_rounds(suffix, item, txtfile, totaltime):
	global res
	global errorline
	# 在上面的循环中已经做完了最后一次分析
	time = runcommand("geterror_pos_of_boogie_report.py " + txtfile)
	totaltime = totaltime + time
	res.append(totaltime)
	readerrorline()
	#统计一下报错inv 和 asssert个数
	with open("one_and_two_and_three/errorline.txt","r") as file:
		set_str = file.read()
		if set_str == "":
			errshadow = 0
		else:
			my_set = set(map(int, set_str.split(',')))
			errshadow = len(my_set)
		res.append(len(errorline)-errshadow)
		res.append(errshadow)
		res.append(item + 1)
	print("totaltime")
	vetime.append(totaltime)

def trans_bool_to_shadow():
	global res
	mark = "  assume {:VFCTMarked} true;\n"
	dir = "one_and_two_and_three/"

	tmpshadowfile = arg1 + "-tmp.bpl"
	tshadowfile = arg1+"-tmp-2.bpl"
	shadowfile = arg1 + "-shadow-0.bpl"
	shadowiv = r'.*shadow_invariant.*'
	with open(dir+tmpshadowfile, "r") as file:
		lines = file.readlines()
	
	zancun = []
	with open(dir+tshadowfile, "w") as file:
		for idx, line in enumerate(lines):
			if (idx + 1) in errorline:
				file.write(mark)
				file.write(line)
			else:
				if re.match(shadowiv, line):
					zancun.append(line)
				else:
					if len(zancun) != 0:
						for zc in zancun:
							file.write(zc)
						zancun = []
					file.write(line)
					
					
	
	args = "ruby -I " + os.path.join(CT_ROOT, "bam/bam-991/lib") + " " + os.path.join(CT_ROOT, "bam/bam-991/bin/bam") + " --process_mark " + tshadowfile + " -o " + shadowfile
	time = runcommand(args)
	res.append(time)


def findbuginboogie(args):
	global arg1
	global res
	global vetime
	name.append(args)
	arg1 = args
	res = []
	vetime = []
	numoferror = runtillnoerrloopinv("bool", boolverif)
	if numoferror == 0:
		res.append(0)
		res.append(0)
		res.append(0)
		res.append(0)
	else:
		trans_bool_to_shadow()
		runtillnoerrloopinv("shadow", shadowverif)
	with open('one_and_two_and_three/veriftime.txt', 'w') as file:
		file.write("bool verify time:\n")
		for item in boolverif:
			file.write(f"{item}\t")
		file.write("\n\n")
		file.write("shadow verify time:\n")
		for item in shadowverif:
			file.write(f"{item}\t")
	with open('one_and_two_and_three/'+arg1+'vf.txt', 'w') as file:
		print(vetime)
		for item in vetime:
			file.write(f"{item}\t")
	res.append(vetime[0])
	if(len(vetime) == 1):
		vetime.append(0)
	res.append(vetime[1])
	return res

#运行多个item的版本
# def findbuginboogie(args):
# 	global arg1
# 	for arg in args:
# 		name.append(arg)
# 		arg1 = arg
# 		res = []
# 		runtillnoerrloopinv("bool")
# 		trans_bool_to_shadow()
# 		runtillnoerrloopinv("shadow")
# 		ress.append(res)
# 	return ress
	


if __name__ == "__main__":
	...






	
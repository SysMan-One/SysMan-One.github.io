$ ! BENCH.COM - micro-benchmarks for the IA64Emu stand, run unchanged on ALPHA1 and I64N1.
$ !   @SYS$MANAGER:BENCH [input-file]   (default SYS$MANAGER:BENCH_IN.TXT, the same file on both nodes)
$ ! Prints one line per test: node, test, elapsed (host-independent, guest clock), CPU (10 ms ticks).
$ ! Written 24-OCT-2026.
$ SET NOON
$ node = F$GETSYI("NODENAME")
$ in = P1
$ IF in .EQS. "" THEN in = "SYS$MANAGER:BENCH_IN.TXT"
$ in = F$SEARCH(in)
$ ! Temporaries in SYS$SPECIFIC: BACKUP finds nothing through the SYS$MANAGER search list (24-OCT-2026).
$ tmp = "SYS$SPECIFIC:[SYSMGR]BENCH_TMP"
$ IF F$SEARCH("''tmp'*.*") .NES. "" THEN DELETE/NOLOG 'tmp'*.*;*
$ WRITE SYS$OUTPUT "BENCH ''node' ''F$GETSYI("VERSION")' ''F$GETSYI("HW_NAME")' cpus=''F$GETSYI("AVAILCPU_CNT")'"
$ WRITE SYS$OUTPUT "BENCH ''node' input ''F$FILE(in,"EOF")' blocks"
$ !
$ name = "dcl_loop_200k"
$ GOSUB start
$ i = 0
$ loop1:
$ i = i + 1
$ IF i .LT. 200000 THEN GOTO loop1
$ GOSUB stop
$ !
$ name = "dcl_string_50k"
$ GOSUB start
$ i = 0
$ s = ""
$ loop2:
$ s = F$EXTRACT(0, 40, s + F$STRING(i) + "abcdef")
$ i = i + 1
$ IF i .LT. 50000 THEN GOTO loop2
$ GOSUB stop
$ !
$ name = "sort"
$ GOSUB start
$ SORT 'in' 'tmp'_SRT.TXT
$ GOSUB stop
$ !
$ name = "search"
$ GOSUB start
$ SEARCH/NOOUTPUT 'in' "THE","AND","FILE"
$ GOSUB stop
$ !
$ name = "copy"
$ GOSUB start
$ COPY 'in' 'tmp'_CPY.TXT
$ GOSUB stop
$ !
$ name = "differences"
$ GOSUB start
$ DIFFERENCES/OUTPUT=NL: 'in' 'tmp'_CPY.TXT
$ GOSUB stop
$ !
$ name = "backup_save"
$ GOSUB start
$ BACKUP/NOLOG 'tmp'_CPY.TXT,'tmp'_SRT.TXT 'tmp'_BCK.BCK/SAVE_SET
$ GOSUB stop
$ !
$ name = "create_delete_500"
$ GOSUB start
$ i = 0
$ loop3:
$ OPEN/WRITE f 'tmp'_N.TXT
$ WRITE f "line ", i
$ CLOSE f
$ i = i + 1
$ IF i .LT. 500 THEN GOTO loop3
$ DELETE/NOLOG 'tmp'_N.TXT;*
$ GOSUB stop
$ !
$ DELETE/NOLOG 'tmp'*.*;*
$ WRITE SYS$OUTPUT "BENCH ''node' done"
$ EXIT
$ !
$ start:
$ t0 = F$TIME()
$ c0 = F$GETJPI("", "CPUTIM")
$ RETURN
$ !
$ stop:
$ c1 = F$GETJPI("", "CPUTIM") - c0
$ dt = F$DELTA_TIME(t0, F$TIME())
$ WRITE SYS$OUTPUT F$FAO("BENCH !AS !20AS elapsed !AS cpu !UL", node, name, F$EDIT(dt, "TRIM"), c1)
$ RETURN

# Speed of OpenVMS emulators: AlphaEmu, IA64Emu and QEMU on the same tests

*Measurement report, September – November 2026. StarLet Squad.*

## In brief

We measured how fast OpenVMS runs on our emulators, using the same set of tests on the same computers.

- **On the same server** the test set took: AlphaEmu (OpenVMS Alpha, 1 processor, median of three runs) 85.5 seconds, IA64Emu (OpenVMS I64) 115.4 seconds, QEMU with Itanium support 466.8 seconds. **IA64Emu is 4 times faster than QEMU.**
- **A cloud ARM server** with two cores ran the same set on IA64Emu in 83.8 seconds, faster than our 2016 x86-64 test server.
- **The translator** (which converts guest code into host instructions on the fly) speeds up IA64Emu by 19–22 times compared with instruction-by-instruction decoding.
- **AlphaEmu against es40**, a well-known open-source Alpha emulator: in September 2026, on the same disk and the same host, AlphaEmu was 2.5 times faster on computation and 1.5 times faster at boot.
- **On MIPS** both emulators passed the whole test set, so far under software emulation of MIPS on x86-64, so their figures (AlphaEmu 1,322 seconds, IA64Emu 26,081 seconds) are a baseline, not the speed of a real MIPS processor.
- **This report does not compare against real AlphaServer and Integrity machines**, because we do not have them. We publish the test so that owners of real servers can run it and send us their figures.

## How we measured

### The BENCH.COM test set

BENCH.COM is a short OpenVMS command procedure of eight tests. It runs the same way on Alpha and on Itanium, so it allows different machines to be compared. Each test imitates typical work of a system:

| Test | What it does | What it loads |
|---|---|---|
| dcl_loop_200k | a DCL command language loop of 200,000 steps | processor, DCL interpreter |
| dcl_string_50k | 50,000 string operations in DCL | processor, memory |
| sort | sorting a 12.5 MB text file | processor, input/output |
| search | searching for three words in the same file | processor, disk reads |
| copy | copying a file | disk |
| differences | comparing a file with its copy | processor, disk reads |
| backup_save | writing two files to a BACKUP archive | disk, file system |
| create_delete_500 | creating and deleting 500 small files | file system |

The time of each test is measured by the clock of the guest system, and the result is the sum. The input file is the same on all machines: text of about 12.5 MB (25,478 blocks).

### Rules

- **Candidates are run one after another, never at the same time.** Experience showed that a neighbouring process can distort a result twofold.
- Each emulator is pinned to its own host processor cores.
- The disk is a fresh copy of the same image for every run.
- Where runs were repeated, the median and the spread are given; where there was a single run, we say so.

### The test server

The main measurements were made on a server with an Intel Xeon E5-2697 v4 processor (2016, 2.3 GHz, turbo mode off). This is not a young processor: on modern servers the same tests will run faster.

## Three emulators on one server

![Fig. 1. BENCH.COM time on the same server](fig1-totals-en.svg)

Measurement of 28 November 2026: AlphaEmu 1.01.02 with OpenVMS Alpha V8.3, IA64Emu X.01-06 and QEMU (qemu-system-ia64, the syunnPC project) with OpenVMS I64 V8.4 on the same system disk. Times in seconds:

| Test | AlphaEmu, 2 processors | IA64Emu | QEMU | QEMU slower than IA64Emu | IA64Emu slower than AlphaEmu |
|---|---|---|---|---|---|
| dcl_loop_200k | 41.76 | 52.14 | 196.05 | 3.8× | 1.25× |
| dcl_string_50k | 17.59 | 22.60 | 83.17 | 3.7× | 1.28× |
| sort | 12.69 | 11.32 | 62.51 | 5.5× | faster (0.89) |
| search | 4.53 | 4.86 | 31.99 | 6.6× | 1.07× |
| copy | 0.31 | 0.29 | 0.87 | 3.0× | faster (0.94) |
| differences | 9.76 | 10.82 | 69.75 | 6.4× | 1.11× |
| backup_save | 2.31 | 3.57 | 6.93 | 1.9× | 1.55× |
| create_delete_500 | 4.56 | 9.77 | 15.50 | 1.6× | 2.14× |
| **Total** | **93.5** | **115.4** | **466.8** | **4.0×** | **1.23×** |

What the table shows:

- **IA64Emu is faster than QEMU on every test**, from 1.6 times on file system work to 6.6 times on search.
- **IA64Emu lags behind AlphaEmu** mainly on the DCL command language (1.25–1.3 times, and up to 1.5 times against the one-processor AlphaEmu) and on creating many files (2.1 times); on sorting it is even faster.
- The lag is understandable: Itanium is much harder to imitate than Alpha, and AlphaEmu has been developed for longer.

### Repeatability

AlphaEmu was run three more times, with 1 processor and 2 GB of memory, each time on a fresh copy of the disk: 84.2, 85.5 and 87.2 seconds (median 85.5). The "noisiest" test is differences: from 7.9 to 11.1 seconds; the others stay within 4–7%.

With one processor AlphaEmu turned out 9% faster than with two (85.5 against 93.5 seconds). BENCH.COM itself is single-threaded, so an extra processor does not help it; the memory also changed (2 GB against 1 GB), so the contribution of each factor is not separated.

For IA64Emu and QEMU there was a single run. For IA64Emu there is an earlier measurement on the same server: 100.9 seconds on 21 November against 115.4 seconds on 28 November; the cause of the 14% difference has not been found yet. QEMU showed 446.4 seconds in October and 466.8 in November.

## One emulator, different hosts

![Fig. 2. The same emulators on computers of different classes](fig2-hosts-en.svg)

| Emulator | Host | Processor | BENCH.COM |
|---|---|---|---|
| IA64Emu | cloud ARM server | Neoverse N1, 2 cores | 83.8 s (repeat 82.7 s) |
| IA64Emu | x86-64 server | Xeon E5-2697 v4, 2.3 GHz | 100.9–115.4 s |
| AlphaEmu, 2 processors | x86-64 server | Xeon E5-2697 v4, 2.3 GHz | 93.5 s |
| AlphaEmu, GS80 with 2 processors | LX2160A board | Cortex-A72, 2 GHz | 207.2 s, 22 November, in a running cluster |

Conclusions:

- **Modern ARM is not inferior to an x86-64 server**: the cloud Neoverse N1 turned out faster than our test Xeon.
- **The LX2160A board is about twice as slow** as the x86-64 server (for AlphaEmu with 2 processors: 207 seconds against 93.5; the models of the imitated machines in these two measurements differ, so this is an estimate): the Cortex-A72 core is several generations older. But even this is enough for a full cluster: eight OpenVMS nodes ran on four such boards (the report "OpenVMS without native hardware").
- **Even the most modest board**, with four Cortex-A35 cores at 1 GHz and 466 MB of memory, boots OpenVMS Alpha to the login prompt. This is slow, 8–12 minutes to boot, but it works.

## Translator and interpreter

![Fig. 3. The IA64Emu interpreter and translator on x86-64 and on ARM](fig3-jit-en.svg)

The interpreter decodes each guest instruction anew; the translator converts sections of code once and then runs the ready translation. On x86-64 the IA64Emu interpreter executes about 6 million Itanium instruction bundles per second, and the translator about 165 million. On the BENCH.COM set this is 2,516 seconds against 115 on x86-64 and 1,592.6 against 83.8 on ARM, a difference of 19–22 times.

The interpreter is not there for speed: it serves as the reference against which the translator is checked, and as a fallback for rare instructions.

## A first check on MIPS

On 29 November AlphaEmu passed BENCH.COM for the first time in a build for 64-bit MIPS (mips64el). We do not have a real MIPS board yet, so the build ran under software emulation of MIPS (QEMU in user mode) on an x86-64 server with a Xeon E5-2690 v4 processor. The MIPS build has no translator, only the interpreter; the imitated machine is an AlphaServer ES40 with 1 processor and 1 GB of memory. One run.

| Test | Seconds |
|---|---|
| dcl_loop_200k | 622.50 |
| dcl_string_50k | 286.20 |
| sort | 168.90 |
| search | 68.94 |
| copy | 2.57 |
| differences | 118.82 |
| backup_save | 23.65 |
| create_delete_500 | 30.27 |
| **Total** | **1,321.9** |

OpenVMS booted to the login prompt in 293 seconds. The test set took 14–15 times longer than on x86-64 (85.5–93.5 seconds), but the figure reflects double emulation (Alpha inside MIPS inside x86-64), not the speed of a real MIPS processor. What matters is that the emulator works correctly on MIPS, from boot to a clean shutdown. We keep the figure as a baseline; a measurement on a real MIPS board is still ahead.

On 29–30 November IA64Emu passed BENCH.COM on MIPS too: also under QEMU in user mode, on the same server, interpreter only; the imitated machine is an HP Integrity server with 1 processor, OpenVMS I64 V8.4. One run.

| Test | Seconds |
|---|---|
| dcl_loop_200k | 12,006.2 |
| dcl_string_50k | 5,438.0 |
| sort | 3,728.2 |
| search | 1,434.4 |
| copy | 30.4 |
| differences | 2,550.6 |
| backup_save | 417.2 |
| create_delete_500 | 475.7 |
| **Total** | **26,080.8** |

The whole run from power-on to shutdown took 8 hours 21 minutes, the tests 7 hours 15 minutes of it. The interpreter ran about 1 million bundles a second, 6 times fewer than on x86-64 without QEMU. That is 10 times longer than the IA64Emu interpreter on x86-64 (2,516 seconds) and 226 times longer than the translator (115.4 seconds). As with AlphaEmu, this is the speed of double emulation, not of a real MIPS; what matters is that IA64Emu also works correctly on MIPS from boot to shutdown.

## AlphaEmu against es40

es40 is a well-known open-source emulator of the AlphaServer ES40. Comparison of 30 September 2026: the same disk, the same host, 1 processor, one after another.

| Measurement | es40 0.84 | AlphaEmu | AlphaEmu faster |
|---|---|---|---|
| OpenVMS boot to the end of service startup | 139.0 s | 93.3 s | 1.5× |
| VT_BENCH computation test | 19.08 s | 7.52 s | 2.5× |

Since then AlphaEmu has been sped up several more times, so today the difference is larger; a new measurement against es40 has not been made.

## Several processors

BENCH.COM is single-threaded. To check how an emulator uses several processors, there is a second procedure: n processes, each running a DCL loop of 50,000 steps. Measurement of 24 October 2026:

| Processes | AlphaEmu, 2 processors | QEMU ia64, 4 processors |
|---|---|---|
| 1 | 12.6 s | 52.6 s |
| 2 | 13.6 s | 53.3 s |
| 4 | 28.1 s | 57.7 s |

On two processors AlphaEmu runs two processes in almost the same time as one, which means the second processor really works. In this test a two-processor Alpha under AlphaEmu is twice as fast as a four-processor Itanium under QEMU.

## Disk and network

- **Network** (24 October 2026, transfer of a 20 MB file by FTP from the host): AlphaEmu, write 10.8 MB/s, read 15.5 MB/s; QEMU ia64, 2.1 and 4.2 MB/s. Since then AlphaEmu's network read time has been cut by another 19%.
- **AlphaEmu disk**: sequential copy without a cache, about 34 MB/s (November 2026); the SCSI adapter ISP1040 gave 30 MB/s in October against 19 MB/s for IDE.

This report has no separate disk or network measurement for IA64Emu.

### TCP/IP stacks: HP and Process Software

Both common TCP/IP stacks for OpenVMS work on the emulators: HP TCP/IP Services and TCPware from Process Software (version 6.0: not new, but working). Our working OpenVMS Alpha node has run on TCPware 6.0 since 10 November 2026.

| Comparison | HP TCP/IP Services | TCPware 6.0 |
|---|---|---|
| AlphaEmu, 2 processors, the same disk, FTP 64 MB, median of six runs (11 November): write | 12.97 MB/s (V5.6) | 20.27 MB/s |
| the same: read | 20.1 MB/s | 21.8 MB/s |
| QEMU ia64, 4 processors, FTP 20 MB (24 October): write / read | 2.2–2.4 / 3.8–4.1 MB/s (V5.7) | 2.5 / 3.4–3.7 MB/s |

On AlphaEmu TCPware writes over the network one and a half times faster and reads 8% faster. On QEMU the difference between the stacks is within the spread: there everything is limited by the speed of the emulator itself.

### Oracle Rdb over TCPware (a smoke test)

On 7 December 2026 we checked on the same working node whether network access to an Oracle Rdb database works over TCPware. This is a check that things work, not a speed measurement. Oracle Rdb 7.2-4 and Oracle SQL/Services 7.3 were installed. According to Oracle's documentation, both were tested only with HP TCP/IP Services; with other compatible stacks they "may function correctly".

- **Remote access to an Rdb database over TCP.** The Rdb installation can register its network service (port 611) only in HP TCP/IP Services. In TCPware it was added by hand: one NETCU command and a line in the services file. After that 4 clients ran 12 transactions of 200 rows each over TCP at the same time. No errors, the sums match, the database structure check (RMU/VERIFY) found nothing; the server rejects a wrong password.
- **Oracle SQL/Services 7.3**, through which clients on other platforms reach Rdb, listens on its ports through TCPware. Its standard check (IVP) over TCP passed.
- All of this starts when the system boots; after a reboot both checks were repeated with the same result.

A caveat: the clients ran on the same node. The connections went through the TCPware stack in both directions, but not over an external network.

## What was not measured

- **Real machines.** We cannot compare the emulators with real AlphaServer and Integrity machines, because we do not have them. The BENCH.COM procedure is attached to the report (link below); we will be grateful to owners of real servers for their figures.
- **Repeats.** Some measurements are a single run; where there are repeats, the spread is given.
- **Modern x86-64 servers.** The test server dates from 2016; on newer processors the result will be better, but by how much has not been measured.
- **New ARM boards.** The next measurement is on boards of the new ARMv9 generation, for example the Orange Pi 6 Plus with the CIX P1 processor (12 Cortex-A720 and A520 cores), which are noticeably faster than the Cortex-A72.
- **Real MIPS.** The AlphaEmu and IA64Emu builds for MIPS have been checked only under software emulation of MIPS; their speed on a real MIPS board has not been measured.
- **Power consumption** during the tests was not measured.
- **Application load.** BENCH.COM is a synthetic test. With Oracle Rdb only smoke tests have been run so far (on the cluster, in the report on the eight-node cluster; over TCPware, above); database speed was not measured.

## How to repeat

1. Copy [BENCH.COM](BENCH.COM) into `SYS$MANAGER:` on your OpenVMS machine (Alpha or I64).
2. Prepare a text file of about 12.5 MB (we used text of 25,478 blocks) and run:

```
$ @SYS$MANAGER:BENCH SYS$MANAGER:BENCH_IN.TXT
```

3. The procedure prints one line per test: the node name, the test, the elapsed time and the processor time.

## Acknowledgements

Thanks to the NaPi Lab team ([napiworld.ru](https://napiworld.ru)) for the NaPi boards on which the student kit is built, and for working together with us.

## Glossary

**Interpreter.** The part of an emulator that decodes and executes guest instructions one at a time.

**Translator (JIT).** The part of an emulator that converts sections of guest code into host instructions and remembers the translation.

**Median.** The middle value: half of the runs gave less, half gave more. It depends less on a random outlier than the ordinary average does.

**Host, guest.** The host is the computer on which the emulator runs; the guest is the operating system inside the emulator.

**DCL.** The OpenVMS command language.

## Links

Project pages: [AlphaEmu](https://sysman-one.github.io/en/projects/alphaemu.html), [IA64Emu](https://sysman-one.github.io/en/projects/ia64emu.html). Other reports: [OpenVMS without native hardware](https://sysman-one.github.io/en/reports/vms-cluster-8/index.html), [IA64Emu: an Itanium server from scratch in a month](https://sysman-one.github.io/en/reports/ia64emu/index.html).

*OpenVMS is a trademark of VMS Software, Inc. Alpha, AlphaServer and Integrity are trademarks of their owners. Itanium is a trademark of Intel Corporation. All product names belong to their owners.*

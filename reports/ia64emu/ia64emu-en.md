# IA64Emu: an Itanium server that is no longer made — from scratch in a month

*Development and test report, 25 October – 28 November 2026. StarLet Squad.*

## In brief

IA64Emu is our emulator of HP Integrity servers with the Itanium 2 processor. OpenVMS I64 V8.4 boots and runs on it without a single change. This is the same system that runs on real rx2660 and rx8640 servers.

In one month the emulator went from its first instruction to a complete machine:

- **Accuracy proven by comparison with references**: zero differences over hundreds of thousands of instructions checked one by one, and over 64 million floating-point arithmetic checks.
- **Our own firmware, with no HP code**: everything that OpenVMS expects from the server's built-in software was written anew from open specifications.
- **Four times faster than the open QEMU emulator with Itanium support**, which also boots OpenVMS: 115 seconds against 467 on the same computer and the same test.
- **From 1 to 32 processors**, the entry-level rx2660 and the high-end rx8640, up to 8 disks, up to 4 network cards.
- **Runs on both x86-64 and ARM**; on an ARM cloud server the test finishes in 84 seconds.
- **Does everything needed in production**: installing OpenVMS from a disk image onto an empty disk, rebooting without leaving the emulator, snapshots of a running system, network boot, a shared disk for two nodes, and work in one cluster with Alpha nodes.

The details of the tests of the eight-node cluster (four of its nodes are IA64Emu) are in a separate report, "OpenVMS without native hardware"; the speed figures are in the report "Speed of the emulators". This report is about how the emulator is built, how it was developed and how it was checked.

## Why emulate Itanium

In the 2000s many organizations moved their OpenVMS systems from Alpha processors to HP Integrity servers with the Itanium processor. These servers still work today in banks, in manufacturing, in transport and in government systems. But shipments of Itanium processors ended in 2021, there are no new servers, and the existing ones are getting old.

For OpenVMS I64, an emulator is a way to keep working without rewriting anything: the same programs, the same data, the same system disk, but on a modern computer. This was exactly the goal: **to boot, without changes, from a ready-made disk** a system that was installed on a real rx2660.

![Fig. 1. The path of IA64Emu: from the first instruction to the third release](fig1-timeline-en.svg)

## Why this is hard

Itanium is one of the most complex processor architectures ever produced in volume. To imitate it exactly, we have to reproduce things that ordinary processors do not have:

- **instructions come in bundles of three**, and the processor itself decides which of them to execute at the same time;
- **128 integer and 128 floating-point registers**, and some of the registers "rotate" and are saved to memory automatically when procedures are called; this is the register stack mechanism;
- **64 one-bit predicate flags**, by which any instruction may or may not be executed;
- **"deferred" errors**: the processor can read data from memory in advance and report an error later, only if the result is really needed;
- **82-bit floating-point numbers** instead of the usual 64 bits.

Among open emulators, before IA64Emu only QEMU with Itanium support (the syunnPC project) could boot OpenVMS I64. It works, but slowly: 4 to 7 times slower than our Alpha emulator on the same tests. We did not modify it and did not take code from it; we needed it as a reference for behavior and as a starting point for speed.

## How it was built: stages and gates

The work went in stages, and each stage had a **gate**, an automatic check that reports in one line whether the stage is passed or not. Until the gate is passed, the next stage does not begin.

| Stage | What was done | Gate passed |
|---|---|---|
| Processor | All Itanium instructions, system mode, interrupts, virtual memory, floating-point arithmetic | 25–26 October: zero differences from the reference |
| Platform and firmware | Chipset, disk adapter, console, our own firmware up to the OpenVMS loader | 27 October: the firmware call log matches the reference log |
| OpenVMS on 1 processor | Boot to the "$" prompt, the speed test runs through | 28 October |
| 4 processors, network, cluster, snapshots | Network card, a cluster with an Alpha node, saving and resuming work from a snapshot | 29–31 October; two 4-hour runs without errors |
| Translator | Translating Itanium code into x86-64 instructions on the fly | 1–3 November: 30 times faster than the interpreter |
| Machine models | Montvale processors, the high-end rx8640 with up to 32 processors, up to 4 network cards | 9–12 November |
| Installation and reboot | Installing OpenVMS from an ISO image onto an empty disk, rebooting without leaving the emulator | 14–15 November |
| ARM | Translator for ARM processors | 21–22 November |
| Network boot | A diskless node boots from another OpenVMS node and from MSCP-Hub | 23–24 November |
| Shared disk | Two nodes on one system disk through a shared SCSI bus | 27 November |

In parallel, releases came out: the third binary kit (X.01-06, for x86-64 and ARM) was prepared on 27–28 November.

## How accuracy was checked

The main question for any emulator is: how do we know that it behaves like the real machine? We had no real Integrity servers, so we relied on three independent sources of truth.

![Fig. 2. The three references and what was checked against them](fig2-verify-en.svg)

**The Ski simulator** is a software model of the Itanium processor that HP made in its time. At the processor stage, every program was run both in Ski and in IA64Emu, and then a special program compared the result **after every instruction**: which registers changed and what was written to memory. The result: zero differences over 230,381 instructions of a sample program and over 2.3 million instructions from a thousand automatically generated programs. Floating-point arithmetic was additionally checked with 64 million comparisons against the arithmetic of the host processor, in all four rounding modes.

**A QEMU stand** with a model of the rx2660 and the same OpenVMS. From it we took a full log: which firmware services OpenVMS calls during boot and in what order, which registers of which devices it accesses, and which messages it prints. Our emulator had to produce the same log. At the firmware stage, all 546 lines of the call log matched.

**Intel documentation** (the architecture developer's manual, almost 1,900 pages) is the highest judge. If the reference and the documentation disagreed, the document was right: the project rules forbade fitting the emulator to the errors of a reference.

Starting from the boot of the OpenVMS kernel, comparing "instruction by instruction" loses its meaning: the interrupts and the timing of two machines never coincide exactly. So from there on we compared the boundaries: firmware calls, device accesses, messages and boot milestones.

## Our own firmware

Before a real Integrity server boots OpenVMS, it runs built-in software, firmware made of several parts (EFI, SAL, PAL, FPSWA). In the QEMU emulator this is about 54,000 lines of Itanium code that the emulator is forced to execute.

We did it differently: **all the firmware of IA64Emu is written in the C language and runs directly on the host**. When OpenVMS calls a firmware service, the emulator intercepts the call and performs it itself. Only what OpenVMS really uses is implemented; the list was taken from the log of the reference stand.

What this gives:

- **no HP code**: the firmware does not have to be taken from a real server, so there are no questions about its license;
- **faster boot**: no time is spent on emulating the firmware;
- **everything is visible**: every firmware call can be written to a log and analyzed.

For the same reason, not a single fragment of code from QEMU, Ski or other GPL-licensed programs got into the emulator: they could be read as a reference book, but not copied.

## What the emulator imitates

![Fig. 3. The structure of the machine that OpenVMS sees](fig3-machine-en.svg)

| Model | Processors | Disks | Features |
|---|---|---|---|
| HP Integrity rx2660 (default) | 1–4, Itanium 2 Montecito or Montvale | SAS1068 adapter, up to 8 disks | an exact copy of the reference stand |
| HP Integrity rx8640 | up to 16 in one cell, up to 32 in 2–4 cells | LSI 53C1030 adapter, a shared SCSI bus for two nodes | the high-end model, for heavy loads |

Common to both models:

- up to 4 Intel 82540EM network cards: OpenVMS I64 knows this card and has a driver for it;
- a CD/DVD drive with an ISO image for installing the system;
- an operator console on a serial port, available over the network;
- snapshots of a running system: for example, a system with 2 processors is saved to a file of 234 MB in 0.22 seconds and then continues working from the same point;
- rebooting OpenVMS inside the same emulator process, as on a real server.

## Speed: from an hour to a minute and a half

The measure of speed is one and the same set of tests, BENCH.COM: command language loops, sorting, searching, comparing and copying files, creating and deleting files. The first version of the emulator decoded Itanium instructions one at a time (this is called an interpreter) and ran the set in 3,560 seconds, almost an hour, 8 times slower than the reference QEMU.

Then we built a **translator**: it converts whole sections of Itanium code into host processor instructions and remembers the translation, so that frequently executed code is no longer decoded again.

![Fig. 4. The time of the BENCH.COM test set as the emulator developed](fig4-speed-en.svg)

- 1 November: the first translator, 548 seconds;
- 3 November: a new code generator, 120 seconds;
- 21 November: 101 seconds on an x86-64 server;
- 22 November: 84 seconds on an ARM cloud server.

The result: **35–40 times faster than at the start, and about 4 times faster than QEMU** on the same computer. A detailed comparison for each test, for different hosts and with the Alpha emulator is in the report "Speed of the emulators".

## Reliability tests

- **Two simultaneous 4-hour runs** (31 October): 4 processors, a member of a cluster with an Alpha node, a load of command language and files, the speed test, a network check every 10 minutes: 24 rounds without a single error.
- **An eight-node cluster** (25 November): four IA64Emu nodes together with four AlphaEmu nodes, an hour of load under hard failures: not a single data error (a separate report).
- **Network boot** (24 November): a diskless node booted from the MSCP-Hub server. For the check, all the files that the node requests during boot were compared with what a real OpenVMS boot server returns: 143 files, 75 MB, a byte-for-byte match.
- **Installation from scratch** (15 November): OpenVMS I64 V8.4 was installed from an ISO image onto an empty disk, after which the machine rebooted and entered the installed system, without leaving the emulator.
- **Shared disk** (27 November): two rx8640 nodes booted from one system disk through a shared SCSI bus; a file created on one node is visible on the other and matches by checksum; after both were shut down, the disk structure check found no errors.

## What we found on the way

**A bug in the USB driver of OpenVMS itself.** The driver sometimes "loses a wake-up", and the system stops responding. On a real server this almost never shows up, but on an emulator, especially a slow one, it shows up more often: the window of the error is measured in guest instructions, while the USB time ran by the host clock. In release X.01-06 the clocks of the USB controllers run at the pace of the guest system. The check: 0 hangs in 158 boots with the fix against 1 in 160 without it. This is enough to consider the fix useful, but not enough as proof, so for servers we still recommend switching USB off: they do not need a keyboard or a mouse.

**A bug in the OpenVMS disk driver** when a two-processor node boots over the network; we worked around it in the MSCP-Hub disk server. The details are in the cluster report.

**An unexpected spread in speed**: on 28 November the same test on the same computer took 115 seconds instead of the 101 of a week earlier. The cause has not been found yet; the speed report gives both figures.

## Limitations

- OpenVMS I64 V8.4 from HP (with the V11.0 update) was tested. VSI versions have not yet been tested on this emulator.
- Models: rx2660 and rx8640. The rx2800 servers, with their own disk controllers, are not supported.
- The network card is the Intel 82540EM, not the Broadcom of real servers; for OpenVMS this means a different device name (EIA0 instead of EWA0).
- The CD/DVD drive is attached to the disk adapter, not through USB as on a real rx2660.
- The goal "not slower than the Alpha emulator" (about 97 seconds) was reached on ARM (84 seconds); on an x86-64 server the result is 101–115 seconds.
- There is no comparison with real Integrity servers: we do not have any.
- OpenVMS media and licenses are not supplied with the emulator; they must be obtained from the rights holder.

## What next

- Oracle Rdb database tests on the cluster nodes, to see how a real application load with a database runs on the Alpha and Itanium emulators at the same time.
- Further speeding up of the translator on x86-64.
- Overnight runs of the cluster under load, to gather statistics on rare events.

## Acknowledgements

Thanks to the NaPi Lab team ([napiworld.ru](https://napiworld.ru)) for the NaPi boards on which the student kit is built, and for working together with us.

## Glossary

**Gates.** An automatic check at the end of a stage; until it is passed, the work does not go further.

**Interpreter.** The part of the emulator that decodes and executes guest instructions one at a time. Simple and accurate, but slow.

**Translator (JIT).** The part of the emulator that converts sections of guest code into host instructions and remembers the translation. Many times faster than an interpreter.

**Firmware.** The built-in software of a server that runs before the operating system and provides services to it: EFI, SAL, PAL, FPSWA on Itanium servers.

**Bundle.** A group of three Itanium instructions that the processor reads as a whole.

**Snapshot.** A file with the full state of a running machine: memory, processors, devices. Work can be resumed from it at the same point.

**Reference.** An independent model or log against which the behavior of the emulator is compared.

## Links

Project page: [IA64Emu](https://sysman-one.github.io/en/projects/ia64emu.html). Other reports: [OpenVMS without native hardware](https://sysman-one.github.io/en/reports/vms-cluster-8/index.html), [Speed of the emulators](https://sysman-one.github.io/en/reports/vms-bench/index.html).

*OpenVMS is a trademark of VMS Software, Inc. Integrity is a trademark of Hewlett Packard Enterprise. Itanium is a trademark of Intel Corporation. All product names belong to their owners.*

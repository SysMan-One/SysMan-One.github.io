# OpenVMS without native hardware: testing an eight-node cluster on emulators

*Test report, 25–29 November 2026. StarLet Squad.*

## In brief

We built an OpenVMS cluster of eight nodes that contains not a single "real" Alpha or Itanium computer. Four nodes are DEC Alpha servers and four are HP Integrity servers with Itanium processors. All of them run as emulator programs on four small boards with ARM processors, and their system disks are ordinary files on one Linux server.

We then set out to break this cluster on purpose. We wrote data from all eight nodes at once, shut nodes down, instantly "pulled the plug" on the disk server and on two nodes at once in the middle of a cluster reconfiguration, and cut the network. The result:

- **The data was never damaged.** The final comparison of checksums from all eight nodes gave 64 matches out of 64 after every stage.
- **One hour of continuous load under hard failures: 3,222 operations, 0 errors.** The heaviest failure (a sudden stop of the disk server) paused writing for 73 seconds, after which all eight nodes resumed work on their own, without human intervention.
- **The cluster behaved exactly as the OpenVMS developers intended**: when it lost the majority of votes, it stopped work to protect the data, and a node cut off from the network did not try to work alone.
- **Over four days the "virtual hardware" of the nodes was updated four times**, one node at a time, without stopping the cluster.
- **The whole cluster ran on boards that in everyday life serve as network routers**, not on powerful servers. The same emulators also run on multi-core x86 servers, on ARM cloud servers, and on small boards that do not even need a fan.

The main conclusion: the OpenVMS operating system and the applications on it can run indefinitely, without depending on physical machines that wear out and go out of production. The computer that runs the emulator becomes a consumable: it can be replaced like a disk or a power supply, and the system itself will not notice.

## Why this matters

OpenVMS is an operating system created in 1977 by Digital Equipment Corporation (DEC). It is valued for its reliability and for its clusters: several computers work as one system, and the failure of any one of them does not stop the work. For this reason OpenVMS has run for decades wherever downtime is expensive: in stock exchanges and banks, on railways and in the power industry, in manufacturing, in medicine and in government systems. Many of these systems were written long ago, have been proven by years of operation and need no changes.

The problem is not the programs but the hardware they run on:

- the last new Alpha servers were sold in 2007, and shipments of Itanium processors ended in 2021;
- in old servers the power supplies, fans, capacitors and disks wear out, and spare parts have to be sought on the secondary market;
- there are fewer and fewer specialists who can repair these machines.

For the owner of a system this means a choice between several paths. The applications can be rewritten for another platform, which is expensive, slow and risky. They can be moved to the new version of OpenVMS for x86-64 processors, released by VMS Software; this is a good path, but it requires recompilation, sometimes changes to the programs, and testing them again. The old machines can also be kept running for as long as that succeeds.

Emulation offers one more path: **the same system, with the same programs and the same data, bit for bit, keeps running on a modern computer**. Nothing is recompiled and nothing is rewritten. This report shows how reliable this path is in the most demanding mode of OpenVMS: the cluster.

Emulation is not our invention. Commercial emulators of DEC machines have existed for a long time; the best-known example is Stromasys and its Charon family of products, and there are others. These teams have built up enormous expertise, industrial systems run on their products, and they do very useful work. **We do not aim to compete with them.** We offer a simple and accessible alternative: for teaching, for experiments, for small systems and for those who want to try it themselves first.

## What an emulator is

An emulator is a program that imitates a whole computer: the processor, memory, disks, network cards and the operator console. An operating system running in an emulator "sees" the server it is used to and cannot tell it from a real one. It executes the same machine instructions, reads the same disks and answers on the network in the same way as on its native hardware.

The computer on which the emulator runs is called the **host**, and the system inside the emulator is called the **guest**. The host can be anything: an ordinary server with an Intel or AMD processor, a board with an ARM processor, or a virtual machine in the cloud.

![Fig. 1. The layers: the applications and OpenVMS do not change, only what lies beneath them changes](fig1-layers-en.svg)

Two of our emulators took part in the tests:

- **AlphaEmu** imitates DEC/Compaq/HP AlphaServer ES40 and GS80 servers with the Alpha processor;
- **IA64Emu** imitates HP Integrity rx2660 and rx8640 servers with the Itanium 2 processor.

The third program, **MSCP-Hub**, is a disk server. It runs on ordinary Linux and serves disks to the OpenVMS nodes over their native protocol, so that to OpenVMS it looks like one more cluster member that serves disks.

## What the emulators run on: from a student board to the cloud

The emulators do not require special hardware. They are written in the portable C language, and on both x86-64 and ARM they can translate guest code into host instructions on the fly (this is called JIT translation), rather than only decoding it one instruction at a time. For this reason the same OpenVMS node can be run on a computer of any class. **There is no upper limit here, only budget and choice.**

![Fig. 2. The range of hosts: the same OpenVMS node on hardware of any class](fig2-tiers-en.svg)

| Level | Hardware | What it gives |
|---|---|---|
| **Student kit** | NaPi boards with Rockchip (ARM) processors, industrial grade, with natural cooling | Every student gets their own OpenVMS node: on the desk, without noise and without a machine room. Our MSCP-Hub disk server already runs on NaPi; the emulator itself has booted OpenVMS even on a more modest board (4 Cortex-A35 cores, 1 GHz, 466 MB of memory) |
| **Teacher's kit** | Boards with NXP LX2160A (16 ARM Cortex-A72 cores) | A whole cluster for a class: the entire cluster in this report, eight nodes, ran on four such boards, two nodes per board |
| **Enterprise and cloud** | Multi-core x86-64 servers (ours have 56–72 cores), ARM cloud servers (tested on Neoverse N1) and x86 | Maximum speed and many nodes on one server. Our working OpenVMS Alpha node has run on an x86-64 server every day since September 2026 |

An important side of this range is **energy**. The original AlphaServer and Integrity servers consumed from hundreds of watts to several kilowatts, and needed racks, air-conditioned machine rooms and noisy fans. The ARM boards on which the cluster in this report ran consume tens of watts per board, including two OpenVMS nodes. Small ARM boards consume a few watts; they are made as industrial computers with natural (fanless) cooling, which work for years in a cabinet next to the equipment. An OpenVMS node stops being a "cabinet in a machine room" and becomes a box on a DIN rail.

The emulator code is not tied to the host processor. Our libraries and utilities, on which the emulators are built, already run in industrial gateways with MIPS processors; a first check of the emulators for 64-bit MIPS has passed: both build and boot OpenVMS to the login prompt, so far under software emulation of MIPS rather than on a real board.

## Why ARM: continuity from DEC

Running OpenVMS Alpha on ARM processors is not a random choice of platform, but a return to the native family.

![Fig. 3. One engineering school: from DEC Alpha to ARM](fig3-lineage-en.svg)

- **1992.** DEC releases the Alpha 21064 processor, one of the first 64-bit microprocessors and one of the fastest processors of its time. Its development was led by Dan Dobberpuhl, and Richard Witek was one of the architects of Alpha.
- **1996.** DEC engineers, led by the same Dobberpuhl, create the **StrongARM** processor under license from ARM. It applied to the ARM architecture the design methods worked out on Alpha, and it caused a sensation: high speed for its time at a power consumption below one watt.
- **1997–1998.** StrongARM, together with DEC's semiconductor manufacturing, passes to Intel and becomes the basis of the Intel XScale processors, which powered a whole generation of handheld computers and network equipment.
- **2011.** ARM announces the 64-bit architecture ARMv8 (AArch64). Today phones, cloud servers and industrial computers all run on it.

The kinship here is not only historical but also technical. Alpha, Itanium and modern 64-bit ARM are architectures of one philosophy: simple instructions of fixed length, many registers, memory access only through separate load and store instructions, and a "weak" memory ordering model, in which the processor is allowed to reorder memory accesses for the sake of speed. The load-acquire and store-release instructions that Itanium has have direct counterparts in ARMv8. For this reason it is easy for an ARM processor to keep all the guarantees on which the guest system relies, and the emulator does not have to imitate what the host lacks.

In other words, the ideas that DEC engineers built into Alpha and then carried over to StrongARM meet again thirty years later in one computer: OpenVMS Alpha runs on ARM, a descendant of the same engineering school.

## What an OpenVMS cluster is

An OpenVMS cluster is several computers that work as one system. They share disks, a common list of users and common job queues; a program on any node sees the same files. If one node fails, the others continue to work.

For several computers to write to one disk at the same time without corrupting the data, the cluster keeps track of who is changing what at any moment (this is called the **distributed lock manager**). And to keep the cluster from splitting into two halves when the connection is broken, each half considering itself the main one and writing to the shared disk in its own way, voting is used:

- every node has a **vote**;
- only the part of the cluster that has more than half of all votes is allowed to work; this is called the **quorum**;
- if there are fewer votes, the nodes pause their work and wait until a majority gathers.

OpenVMS clusters are valued precisely for these mechanisms. In April 1997 the independent analyst firm Technology Business Research (TBR) compared the clusters of the leading vendors of that time (Digital, IBM, HP, Sun, NCR) against six groups of criteria: scalability, availability, configuration flexibility, connectivity, installation and management, and application support. The total scores ranged from 39 to 88% of the maximum, and **Digital OpenVMS took first place with 88%**; IBM HACMP was second with 77% and NCR third with 62%. The authors explained the result by the fact that in OpenVMS the cluster is not an add-on but a part of the operating system itself. In 2002 the analysts of Illuminata called OpenVMS clusters the "gold standard" of clustering and disaster tolerance, and in the industry they have long carried the informal nickname "king of clusters". Little has changed since then; only the place where the king lives has changed.

Much of what earned OpenVMS its top marks in 1997 we tested on the emulators:

| Criterion of the TBR study, 1997 | What was tested on the emulators |
|---|---|
| Failover with no preparation: no scripts and no changes to applications | Nodes were switched off without warning; work on the others continued by itself, without human intervention |
| Different versions of the operating system in one cluster | OpenVMS Alpha V8.3 and OpenVMS I64 V8.4 in one cluster, and on two different architectures at that |
| A common system disk for the whole cluster | One system disk for four Alpha nodes, one for four Itanium nodes |
| Updating nodes one at a time without stopping the cluster | Four emulator updates in four days; the cluster never stopped |
| Connection over ordinary Ethernet | The whole cluster runs over the ordinary office network |

Our cluster has eight nodes, each with one vote, and the quorum is five votes. This means the cluster must keep working when any three nodes are lost and must stop when a fourth is lost. This is what we tested.

## The test stand

![Fig. 4. The stand: eight OpenVMS nodes on four ARM boards and one disk server](fig4-stand-en.svg)

**Hosts.** Four boards with NXP LX2160A processors (16 ARM Cortex-A72 cores, 2 GHz). In everyday life these boards work as network routers in our laboratory; three of them have only 5 GB of memory each. On each board two cluster nodes run at the same time: one Alpha and one Itanium. That is, an ARM processor imitates two architectures foreign to it at once.

**Nodes.**

| Node | Host | Imitated machine | Processors | Memory | System |
|---|---|---|---|---|---|
| ANVIL | board 1 | AlphaServer ES40 | 1 | 1 GB | OpenVMS Alpha V8.3 |
| HAMMER | board 2 | AlphaServer ES40 | 1 | 1 GB | OpenVMS Alpha V8.3 |
| DELTA | board 3 | AlphaServer GS80 | 2 | 1 GB | OpenVMS Alpha V8.3 |
| SYSMAN | board 4 | AlphaServer GS80 | 2 | 1 GB | OpenVMS Alpha V8.3 |
| I64A | board 1 | Integrity rx2660 | 1 | 1.5 GB | OpenVMS I64 V8.4 |
| I64B | board 2 | Integrity rx2660 | 1 | 1.5 GB | OpenVMS I64 V8.4 |
| I64C | board 3 | Integrity rx8640 | 2 | 1.5 GB | OpenVMS I64 V8.4 |
| I64D | board 4 | Integrity rx8640 | 2 | 2 GB | OpenVMS I64 V8.4 |

**Disks.** No node has a disk of its own. All the disks of the cluster are three files on one Linux server, served by MSCP-Hub:

- the Alpha system disk (it holds four "roots", one for each Alpha node);
- the Itanium system disk (likewise, four roots);
- the shared data disk DATA1, 2 GB in size, to which all eight nodes write.

The Alpha system disk is a file of 16 GB, of which less than 1 GB is used. It can be copied, saved to an archive or moved to another server like any other file.

**Network boot.** Nodes without disks are called **satellites** in OpenVMS terminology: they boot over the network from a boot server. Here this role is also played by MSCP-Hub. The Alpha nodes boot over the MOP protocol, as the real AlphaServers did, and the Itanium nodes over the BOOTP and TFTP protocols, as the real Integrity servers do.

![Fig. 5. How a diskless node joins the cluster](fig5-boot-en.svg)

**Network.** All the nodes and the disk server are connected into one virtual Ethernet segment, laid over the ordinary office network of the laboratory. No separate network infrastructure was needed for the cluster.

**Two architectures in one cluster.** OpenVMS Alpha V8.3 and OpenVMS I64 V8.4 run in the cluster at the same time: two different architectures and two different versions of the system. Such a mixed cluster is an ordinary OpenVMS configuration, and this is exactly how organizations moved from Alpha to Itanium in their time: gradually, node by node, without stopping work.

## Test program

The tests took place on 25 November 2026 and continued over the following days. Each test answered one question.

### 1. Can eight nodes write to one disk at the same time without losses?

The shared disk DATA1 was prepared (initialized) and mounted on all eight nodes at once (the mounting took 12.5 seconds). Then all the nodes, on a single command, began writing at the same time into one directory: each wrote one large file of 20,000 lines and 100 small files. In all, 808 files in 357 seconds.

After that each node read the files of all the other nodes and calculated their **checksums**, short "fingerprints" that change if even one bit changes. Eight nodes checked eight files each: **64 matches out of 64**. Device errors: zero. Network retransmissions at the disk server: zero.

These same 64 checksums served as the reference until the end of the tests: after each following stage we checked again that all eight nodes see the same data.

### 2. Does the quorum work correctly?

![Fig. 6. The quorum test: the number of votes in the cluster over time](fig6-quorum-en.svg)

- We shut down three of the four Itanium nodes in the normal way. Five votes remained in the cluster, exactly the quorum. **The cluster kept working**, and writing to the shared disk continued.
- We shut down the fourth Itanium node. There were now four votes, fewer than the quorum. All the remaining nodes reported "quorum lost, work suspended" and **stopped any changes to the data**. This is the correct behavior: the cluster cannot know whether the other nodes are still running somewhere, and it takes no risk.
- After 2 minutes 41 seconds we booted one node. 47 seconds after a key was pressed on its console it joined the cluster, there were five votes again, and **the cluster resumed work by itself from the point where it had stopped**.
- Then the three remaining nodes were booted at the same time; four minutes later the cluster had eight nodes again.

### 3. Do the nodes come back after a reboot?

We rebooted the nodes one at a time: first all the Itanium nodes in turn, then Alpha and Itanium in a mixed order, twelve reboots in all. Each time the node booted by itself over the network from the disk server and joined the cluster:

| Machine | From the shutdown command to joining the cluster |
|---|---|
| AlphaServer GS80 | 53–67 seconds |
| AlphaServer ES40 | about 85 seconds |
| Integrity rx2660 and rx8640 | 70–95 seconds (full start of all services: 3–5 minutes) |

After all the reboots the checksums from all eight nodes were again 64 out of 64.

### 4. What happens in sudden failures under load?

This is the main test. On each of the eight nodes we started a background process that, in a loop and without a break:

1. copies its file to the shared disk;
2. calculates the checksum of the copy and compares it with the reference;
3. searches the copy for lines and sorts it;
4. deletes the copy;
5. appends a line with the result to **one shared log**, a file to which all eight nodes write at the same time.

One loop took about 7 seconds on the Alpha nodes and 10–18 seconds on the Itanium nodes. The load ran for 68 minutes. During this time, without warning, we staged three hard failures. A "hard failure" here means an instant forced termination of the emulator program or of the disk server. For the guest system this is the same as suddenly switching off the power: no orderly shutdown and no saved buffers.

![Fig. 7. How long the writing pause lasted on all nodes in each hard failure](fig7-failures-en.svg)

| Failure | What happened | Writing pause on all nodes |
|---|---|---|
| The disk server was switched off; started again after 60 seconds | All eight nodes restored the connection to it within 6 seconds, and the disks returned to service by themselves | 73 seconds |
| Two Alpha nodes (DELTA and SYSMAN) were switched off at the same time | Six votes out of eight remained, so the quorum was kept; the cluster removed both nodes | 28 seconds |
| Node ANVIL was switched off, and 10 seconds later HAMMER, while the cluster was still reconfiguring after the first failure | The cluster removed both nodes in one reconfiguration | 41 seconds |

After each failure the nodes that had been switched off were started again, booted over the network, joined the cluster and resumed the load. When the shared disk was mounted for the first time after such a failure, OpenVMS itself rebuilt the service structures of the volume; it does the same on real hardware after a power loss.

**Result of the hour of load:**

- the shared log holds 3,222 records, every one of them with zero errors: there was not a single checksum mismatch, not a single copy or sort error, and not a single failure to open the shared log;
- the Itanium nodes worked the whole hour without a single break;
- the checksums of the reference files from all eight nodes: 64 out of 64.

During this hour the disk server received 4.0 million and sent 1.7 million network frames, without a single error and without a single retransmission. On the shared disk it performed 37,629 reads (on average 1.8 milliseconds) and 218,571 writes (on average 4.7 milliseconds); the longest operation took 94 milliseconds.

### 5. What happens when the network is cut?

We separately checked the behavior when the connection is lost:

- **a node's network disappeared for 10 seconds**: the node remained a member of the cluster; OpenVMS reported the loss and the restoration of the connection, and work continued without errors;
- **a node's network disappeared for 90 seconds**: after the set time limit the cluster removed this node and continued to work. The cut-off node itself, left alone without a quorum, **did not write to the shared disk**, and when the connection returned it terminated abnormally and restarted, after which it joined the cluster again. This is exactly how OpenVMS protects itself against a "split" of the cluster. The data of this node written before the break turned out to be intact.

### 6. Does a real database shared by several nodes work?

On 6 December we ran a smoke test on the cluster with the Oracle Rdb 7.2 database, the same database system on which many OpenVMS application systems still run. This is not a performance measurement: a stand of inexpensive ARM boards is not meant for that, and speed figures mean nothing here. The goal was different: to make sure that the database mechanisms that depend on the cluster work correctly on emulators.

The database was kept on the shared disk of the cluster and was opened at the same time by all four Alpha nodes. (On the Itanium nodes with OpenVMS V8.4 the Rdb version we have, 7.2.4, does not start: it needs V8.3 or a newer Rdb release. This is a limitation of that version of the database system, not of the emulator.)

- **Simultaneous writing from four nodes.** Each node wrote its own rows in batches, one transaction per batch. In the first run the nodes competed for the same internal record of the database, and Rdb correctly detected a deadlock between different machines: it rejected the transaction of one side while the other continued. Exactly what had been committed was written. In the second run the nodes took a shared table lock and waited for each other through the cluster lock manager: 4 nodes × 1000 rows = 4000 rows, not a single error, and the database structure check (RMU/VERIFY) found nothing.
- **Sudden death of a node in the middle of a transaction.** On node SYSMAN we opened a transaction, wrote 300 rows and did not commit them, and then "pulled the plug": the emulator of that node was stopped instantly. After 26 seconds the cluster removed the node, and Rdb on the remaining nodes automatically rolled back its uncommitted work: the 300 rows disappeared, all 4000 committed rows stayed in place, the database accepted new writes at once, and the structure check was clean. The node was then booted again and rejoined the cluster.
- **What the test found.** On the first attempt the rollback failed: the rollback journal of the dead process was kept in the private system directory of the failed node, which the other nodes cannot see, and Rdb closed the database. This is a known configuration mistake of Rdb in a cluster, not an emulator fault: the journals must be on a disk that all nodes can reach (the logical name RDMS$RUJ). After the journals were moved to the shared disk, a repeat of the same scenario passed cleanly. A good example of why such checks are needed before moving a real system.

## Updating the "hardware" without stopping

After the main tests the cluster kept running, and over four days (26–29 November) we updated the emulator on all the Alpha nodes four times, installing new versions of AlphaEmu with fixes and improvements. For the guest system this is equivalent to replacing the server with a new one.

The update went one node at a time: the node was stopped in the normal way, the emulator program was replaced, and the node booted and joined the cluster again. Only after that did we move on to the next one. For example, on 28 November all four Alpha nodes were updated in about a quarter of an hour; during all this time the cluster had at least seven nodes, and after each step eight again, with the shared disk mounted on all of them.

![Fig. 8. Updating the emulator on four Alpha nodes on 28 November: the cluster never lost its quorum](fig8-rolling-en.svg)

The host itself can be replaced in the same way: move the configuration file and start the emulator on the new computer. The guest system will see the same machine with the same network address and the same disk.

## What we found and fixed

Tests exist to find errors. We consider it important to tell honestly what we found: this shows better than any promise how the work is done.

**A crash when booting a two-processor Itanium.** Node I64D sometimes terminated abnormally during boot. The analysis showed that this is a long-standing synchronization error in the disk driver of OpenVMS itself: it appears when the disk server reports a foreign system disk earlier than the node's own system disk. The error was also reproduced on an ordinary x86 server, so the emulator is not to blame. We worked around it on the MSCP-Hub side: for a node that has its own system disk defined, the server now names that disk first. After the fix: 7 boots out of 7 for I64D and not a single failure on the stand, where the old version of the server gave 13 failures in two series.

**A rare looping of the network boot** (about one boot in 110). If a service message from the disk server reached the booting node within a window of about 20 milliseconds, the boot loader lost contact with the server and repeated its request endlessly. To find the cause, we automatically ran hundreds of boots in a row, recording all the network traffic. The fix in MSCP-Hub: while a node is booting, the server does not send this message. Verification: 488 boots out of 488 in a specially stressed mode, in which every sixth boot looped without the fix, and 539 out of 539 in the normal mode.

**A hang in the USB driver.** Once during the day node I64A, a single-processor rx2660, stopped responding. The cause is a race in the USB driver of OpenVMS itself, which shows up more often on a slow guest. For the time of the tests the USB controller on the stand was switched off. On 27 November a fix came out in IA64Emu (release X.01-06): the clock of the USB controllers runs at the pace of the guest system, and since 28 November the nodes of the stand run with USB switched on.

**An ES40 stopping after shutdown.** An ES40 node with the original Alpha console did not restart after the reboot command but stopped completely. The error in AlphaEmu was fixed the same day, and now the node reboots by itself.

Emulation has an important advantage over hardware here: a rare failure can be reproduced hundreds of times in a row, the full state of the machine can be captured at any moment, and every network frame can be recorded. On real servers such diagnostics are often simply impossible.

## What this means

**For owners of OpenVMS systems.**

- The guest system sees the same server models as before: ES40, GS80, rx2660, rx8640. The applications, the data and the administration procedures remain the same.
- The host can be any modern computer, x86 or ARM, and is replaced when it wears out, without reinstalling the system.
- Disks become files: they are easy to copy, save, move and keep on modern reliable storage.
- A cluster on emulators withstands the same failures as a cluster on hardware, and recovers in the same way.
- Alpha and Itanium nodes work in one cluster, so the transition can be made gradually, one node at a time, without stopping work.
- Power consumption falls from hundreds of watts and kilowatts per server to tens of watts per board, and a machine room with air conditioning can be replaced by a cabinet with fanless industrial computers.

**For students and teachers.** The Student kit on a NaPi board gives each student their own OpenVMS node, and the Teacher's kit on LX2160A gives a whole cluster for a group. Those who studied at a Soviet university in the 1980s will remember the Elektronika 100/25, a PDP-11-compatible machine of the DEC school running the RSX-11 operating system. The NaPi box is its modern, colourful alternative that fits in the palm of a hand: the same DEC engineering line, only a board on the desk instead of a cabinet. A real OpenVMS cluster with all its mechanisms (voting, shared disks, network boot, recovery after failures) can be studied live, not from books.

**For investors.** OpenVMS still runs critically important systems, and the original hardware for it is no longer produced. Emulators that can reliably hold a full cluster are a way to keep these systems going for years ahead without costly and risky rework. The tests show that our products already withstand the most demanding mode today, and do so on inexpensive, energy-efficient ARM hardware that is mass-produced and will not disappear from the market.

## Limitations and honest reservations

- The tests were carried out on OpenVMS Alpha V8.3 and OpenVMS I64 V8.4. Other versions were not tested on this stand.
- The load was a test load: copying, checking, sorting, a shared log, a smoke test with Oracle Rdb. Real application systems with their own databases are tested separately, on a copy of the customer's system.
- The ARM boards on the stand are inexpensive and not the fastest. On modern x86 servers the emulator runs noticeably faster; a comparison of speeds is the subject of a separate report.
- The emulator does not replace the licenses for OpenVMS and its software products: they must be obtained from the rights holder on the usual terms.
- The fix of the hang in the USB driver was checked with hundreds of boots (0 hangs in 158 against 1 in 160 without it), but that is not yet a proof; for servers we still advise switching USB off.
- The emulators have been tested on x86-64 and ARM. For 64-bit MIPS they build and boot OpenVMS under software emulation of MIPS on x86; AlphaEmu passes all its tests, IA64Emu all but the check of floating-point results against the host processor, which does not apply on this kind of MIPS; they have not yet run on a real MIPS board, and their speed there has not been measured. This report has no separate measurement of the emulator's speed on NaPi boards.
- The power consumption figures in the report are orders of magnitude based on the rated data of the equipment classes, not our own measurements.

## What next

- Oracle Rdb on the Itanium nodes (needs Rdb release 7.3 or newer) and longer runs with the database: the smoke test on the Alpha nodes has already passed (part 6 of the test program).
- An overnight run: eight hours of continuous load with failures on a schedule, to gather statistics on rare events.
- A model of the Fibre Channel adapter (QLogic ISP2312) for AlphaEmu, for systems that keep their data in storage area networks.
- Larger clusters and heavier application loads.

## In place of a conclusion

Thirty years ago an OpenVMS cluster meant a machine room: racks of AlphaServers, cabinets of disk arrays, air conditioners and a separate budget for electricity. The AlphaServer GS series, to which the GS80 of our stand belongs, was the top of the DEC line: it also ran the OpenVMS Galaxy technology, which made it possible to run several copies of OpenVMS in one machine with shared memory. Today a machine of the same class, as part of a full cluster, fits on a desk, on a board that does not even need a fan.

The DEC universe has not disappeared. Its ideas live on in ARM processors, the heirs of StrongARM, and its systems, OpenVMS and the applications proven by decades of operation, go on living in emulators, on any hardware their owner chooses.

## Acknowledgements

Thanks to the NaPi Lab team ([napiworld.ru](https://napiworld.ru)) for the NaPi boards on which the student kit is built, and for working together with us.

## Glossary

**Vote, quorum.** Every node of the cluster has a vote; the cluster works only while it has more than half of all votes (the quorum). This protects against the situation in which two halves of the cluster, cut off from each other, change the shared data at the same time.

**Guest, host.** The host is the real computer on which the emulator runs. The guest is the operating system inside the emulator.

**Hard failure.** An instant forced stop of the emulator program or of the server; for the guest it is equivalent to a loss of power.

**Checksum.** A short number calculated from the contents of a file. If even one bit in the file changes, the checksum becomes different. We used the MD5 algorithm.

**OpenVMS cluster.** Several computers that work as one system, with shared disks and shared management.

**MOP, BOOTP, TFTP.** Network boot protocols: MOP is used by DEC Alpha computers, BOOTP and TFTP by HP Integrity.

**MSCP.** The protocol over which the nodes of an OpenVMS cluster access one another's disks. MSCP-Hub implements its server on Linux.

**Satellite.** A cluster node without a system disk of its own; it boots over the network.

**Emulator.** A program that imitates a whole computer in such a way that the operating system cannot tell it from a real one.

## Programs used

- **AlphaEmu**: an emulator of AlphaServer ES40 and GS80 servers; during the tests, builds of November 2026, after which the nodes were moved to versions 1.01.01–1.01.03.
- **IA64Emu**: an emulator of HP Integrity rx2660 and rx8640 servers.
- **MSCP-Hub**: a disk and boot server for OpenVMS nodes on Linux; versions X.01-25ECO02 and X.01-25ECO03 (with the fixes described above).

Project pages: [AlphaEmu](https://sysman-one.github.io/en/projects/alphaemu.html), [IA64Emu](https://sysman-one.github.io/en/projects/ia64emu.html), [MSCP-Hub](https://sysman-one.github.io/en/projects/mscp-hub.html).

*OpenVMS is a trademark of VMS Software, Inc. Alpha, AlphaServer and Integrity are trademarks of their owners. Itanium is a trademark of Intel Corporation. Stromasys and Charon are trademarks of Stromasys. All product names belong to their owners.*

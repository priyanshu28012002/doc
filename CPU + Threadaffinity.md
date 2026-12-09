CPU affinity (also called processor affinity or core pinning) ==restricts a process or thread to run only on specific CPU cores or logical processors==. 

Thread affinity applies this specifically at the individual thread level so threads stay on designated cores instead of bouncing between them. [1, 2, 3, 4, 5]

## How It Works

- Soft / Natural affinity: The OS scheduler naturally tries to keep a thread on the same core it recently used to preserve warm CPU caches.
- Hard affinity: You explicitly set a bitmask or core list that forces the OS to schedule the thread only on allowed CPUs. [2, 4, 6, 7]

## Why Use It

- Better cache locality: Keeps working data in L1/L2/L3 caches and reduces cache-line bouncing or remote NUMA memory access.
- More predictable latency: Cuts down cross-core migrations and jitter in low-latency, real-time, or high-frequency workloads.
- Resource isolation: Keeps heavy background tasks or noisy neighbors off dedicated cores. [1, 4, 5, 6, 8, 9]

## Trade-Offs

- Poor load balancing: Pinned cores can get overloaded while other cores sit idle if workloads shift.
- Fragility: Hardcoding core IDs can hurt performance across different CPU topologies (like P-cores vs. E-cores or hyperthreading siblings) or changing system loads. [4, 10]

## Common Tools & APIs

- Linux: `taskset` and `numactl` from the CLI; `sched_setaffinity` or `pthread_setaffinity_np` in C/C++.
- Windows: Task Manager (_Details_ tab → right-click process → _Set affinity_), or `SetProcessAffinityMask` / `SetThreadAffinityMask` in code.
- High-level runtimes: OpenMP affinity settings for parallel loops, or runtime/JVM tuning (such as Thread-Local Allocation Buffers and `@Contended` in HotSpot). [1, 4, 6, 10, 11, 12]

You can read more in the [Processor affinity](https://en.wikipedia.org/wiki/Processor_affinity) overview on Wikipedia or this guide on [CPU Core Affinity: Controlling Threads for Low-Latency Systems](https://medium.com/@mukesh61112/cpu-core-affinity-controlling-threads-for-low-latency-systems-864c721050b9). [1, 4]

If you share your:

- Operating system and programming language or tool
- Workload type (gaming, low-latency service, HPC/parallel compute, general app)

I can give you exact commands, code snippets, or a pinning layout for your setup.

  

[1] [https://en.wikipedia.org](https://en.wikipedia.org/wiki/Processor_affinity)

[2] [https://www.haproxy.com](https://www.haproxy.com/glossary/what-is-cpu-affinity)

[3] [https://www.youtube.com](https://www.youtube.com/watch?v=iMK6xrzLF1s)

[4] [https://medium.com](https://medium.com/@mukesh61112/cpu-core-affinity-controlling-threads-for-low-latency-systems-864c721050b9)

[5] [https://amperecomputing.com](https://amperecomputing.com/glossary/core-pinning)

[6] [https://docs.redhat.com](https://docs.redhat.com/en/documentation/red_hat_enterprise_linux_for_real_time/7/html/reference_guide/chap-affinity)

[7] [https://www.ibm.com](https://www.ibm.com/docs/en/aix/7.3.0?topic=architecture-processor-affinity-binding)

[8] [https://www.youtube.com](https://www.youtube.com/watch?v=95fFNzV4sd0)

[9] [https://docs.nersc.gov](https://docs.nersc.gov/jobs/affinity/)

[10] [https://learn.arm.com](https://learn.arm.com/learning-paths/servers-and-cloud-computing/pinning-threads/background_info/)

[11] [https://stackoverflow.com](https://stackoverflow.com/questions/19587323/what-does-thread-affinity-mean)

[12] [https://www.youtube.com](https://www.youtube.com/watch?v=ivLIBidTw1c)
---
name: performance-optimization
description: Find and verify a performance improvement. Use for slow workloads, hot loops, throughput, latency, memory, or allocations.
---

# Performance Optimization

Define a representative workload and baseline.
Profile before choosing an optimization.
Check repeated work, unnecessary I/O, allocations, concurrency bottlenecks, and inactive paths.
Compare candidates for measured benefit, correctness, complexity, and compatibility.
Exercise the same warmup, inputs, and environment before and after.
Report the metric, sample count, variance where relevant, and any trade-offs.
Verify expected behavior and related regressions through CI.

# kernel

Use this package when you need operating system calls from Swift under one name on macOS, Linux and Windows, with typed errors and no retry or buffering added.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/kernel", branch: "main")`
- `.product(name: "Kernel UUID", package: "kernel")`
- `.product(name: "Kernel Loader", package: "kernel")`
- `.product(name: "Kernel Dependency", package: "kernel")`
- `.product(name: "Kernel System", package: "kernel")`
- `.product(name: "Kernel Thread", package: "kernel")`
- `.product(name: "Kernel File", package: "kernel")`
- `.product(name: "Kernel Event", package: "kernel")`
- `.product(name: "Kernel Completion", package: "kernel")`
- `.product(name: "Kernel Terminal", package: "kernel")`
- `.product(name: "Kernel Signal", package: "kernel")`
- `.product(name: "Kernel", package: "kernel")`
- `.product(name: "Kernel Memory Map", package: "kernel")`
- `.product(name: "Kernel Memory Allocation", package: "kernel")`
- `.product(name: "Kernel Memory Allocation Benchmark", package: "kernel")`
- `.product(name: "Kernel Test Support", package: "kernel")`

## Products

- `Kernel UUID` (library)
- `Kernel Loader` (library)
- `Kernel Dependency` (library)
- `Kernel System` (library)
- `Kernel Thread` (library)
- `Kernel File` (library)
- `Kernel Event` (library)
- `Kernel Completion` (library)
- `Kernel Terminal` (library)
- `Kernel Signal` (library)
- `Kernel` (library)
- `Kernel Memory Map` (library)
- `Kernel Memory Allocation` (library)
- `Kernel Memory Allocation Benchmark` (library)
- `Kernel Test Support` (library)

## Traits

- `Terminal`
- `Dependency`
- `RFC9562`
- `Loader`
- `Benchmark`
- `Glob`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Kernel

- `Kernel` (typealias)
- `POSIX.Kernel.Application` (enum)
- `POSIX.Kernel.Descriptor` (typealias)
- `POSIX.Kernel.Socket.Descriptor` (typealias)
- `Random.System` (struct)

### Kernel_Completion

- `POSIX.Kernel.Completion` (struct)
- `POSIX.Kernel.Completion.Buffer` (enum)
- `POSIX.Kernel.Completion.Buffer.Group` (typealias)
- `POSIX.Kernel.Completion.Buffer.Provided` (struct)
- `POSIX.Kernel.Completion.Buffer.Provided.Index` (typealias)
- `POSIX.Kernel.Completion.Buffer.Registered` (struct)
- `POSIX.Kernel.Completion.Buffer.Registered.Operation` (enum)
- `POSIX.Kernel.Completion.Buffer.Registered.Slot` (typealias)
- `POSIX.Kernel.Completion.Buffer.Supply` (struct)
- `POSIX.Kernel.Completion.Buffer.Supply.Ring` (class)
- `POSIX.Kernel.Completion.Capabilities` (struct)
- `POSIX.Kernel.Completion.Capabilities.Buffers` (struct)
- `POSIX.Kernel.Completion.Driver` (struct)
- `POSIX.Kernel.Completion.Error` (enum)
- `POSIX.Kernel.Completion.Event` (struct)
- `POSIX.Kernel.Completion.Event.Count` (typealias)
- `POSIX.Kernel.Completion.Event.Options` (struct)
- `POSIX.Kernel.Completion.Event.Result` (struct)
- `POSIX.Kernel.Completion.Event.Timeout` (struct)
- `POSIX.Kernel.Completion.Notification` (struct)
- `POSIX.Kernel.Completion.Submission` (struct)
- `POSIX.Kernel.Completion.Submission.Count` (typealias)
- `POSIX.Kernel.Completion.Submission.Opcode` (enum)
- `POSIX.Kernel.Completion.Submission.Options` (struct)
- `POSIX.Kernel.Completion.Token` (typealias)
- `POSIX.Kernel.Completion.Wait` (enum)
- `POSIX.Kernel.Completion.Wait.End` (struct)
- `POSIX.Kernel.IO.Uring` (typealias)

### Kernel_Event

- `ISO.9945.Kernel.Descriptor.Interest` (typealias)
- `POSIX.Kernel.Event` (struct)
- `POSIX.Kernel.Event.Count` (typealias)
- `POSIX.Kernel.Event.Driver` (struct)
- `POSIX.Kernel.Event.Driver.Error` (enum)
- `POSIX.Kernel.Event.Driver.Timer` (struct)
- `POSIX.Kernel.Event.ID` (typealias)
- `POSIX.Kernel.Event.Interest` (struct)
- `POSIX.Kernel.Event.Options` (struct)
- `POSIX.Kernel.Event.Source` (struct)
- `POSIX.Kernel.Event.Trigger` (enum)
- `POSIX.Kernel.Event.Wait` (struct)
- `POSIX.Kernel.Event.Wait.Outcome` (enum)
- `POSIX.Kernel.Process.Descriptor` (struct)
- `POSIX.Kernel.Process.Descriptor.Error` (enum)
- `POSIX.Kernel.Wakeup` (enum)
- `POSIX.Kernel.Wakeup.Channel` (struct)

### Kernel_File

- `POSIX.Kernel.Copy` (enum)
- `POSIX.Kernel.Copy.Clone` (enum)
- `POSIX.Kernel.Copy.Error` (enum)
- `POSIX.Kernel.Copy.Range` (enum)
- `POSIX.Kernel.File.Attributes.Extended` (typealias)
- `POSIX.Kernel.File.Clone` (enum)
- `POSIX.Kernel.File.Clone.Behavior` (enum)
- `POSIX.Kernel.File.Clone.Capability` (enum)
- `POSIX.Kernel.File.Clone.Error` (enum)
- `POSIX.Kernel.File.Clone.Error.Operation` (enum)
- `POSIX.Kernel.File.Clone.Error.Syscall` (enum)
- `POSIX.Kernel.File.Clone.Metadata` (enum)
- `POSIX.Kernel.File.Clone.Result` (enum)
- `POSIX.Kernel.File.Copy` (enum)
- `POSIX.Kernel.File.Copy.Error` (enum)
- `POSIX.Kernel.File.Copy.Options` (struct)
- `POSIX.Kernel.File.Direct` (enum)
- `POSIX.Kernel.File.Direct.Capability` (enum)
- `POSIX.Kernel.File.Direct.Capability.Bypass` (struct)
- `POSIX.Kernel.File.Direct.Capability.Direct` (struct)
- `POSIX.Kernel.File.Direct.Error` (enum)
- `POSIX.Kernel.File.Direct.Error.Operation` (enum)
- `POSIX.Kernel.File.Direct.Error.Operation.Cache` (enum)
- `POSIX.Kernel.File.Direct.Error.Operation.Sector` (enum)
- `POSIX.Kernel.File.Direct.Error.Syscall` (enum)
- `POSIX.Kernel.File.Direct.Mode` (enum)
- `POSIX.Kernel.File.Direct.Mode.Policy` (enum)
- `POSIX.Kernel.File.Direct.Mode.Resolved` (enum)
- `POSIX.Kernel.File.Direct.Requirements` (enum)
- `POSIX.Kernel.File.Direct.Requirements.Alignment` (struct)
- `POSIX.Kernel.File.Direct.Requirements.Alignment.Buffer` (struct)
- `POSIX.Kernel.File.Direct.Requirements.Alignment.Length` (struct)
- `POSIX.Kernel.File.Direct.Requirements.Alignment.Offset` (struct)
- `POSIX.Kernel.File.Direct.Requirements.Reason` (enum)
- `POSIX.Kernel.File.Handle` (struct)
- `POSIX.Kernel.File.Handle.Error` (typealias)
- `POSIX.Kernel.File.Handle.Operation` (typealias)
- `POSIX.Kernel.File.Open.Configuration` (struct)

### Kernel_Memory_Allocation

- `Memory.Allocation.Count` (struct)
- `Memory.Allocation.Count.Error` (enum)
- `Memory.Allocation.Histogram` (struct)
- `Memory.Allocation.Histogram.Bucket` (struct)
- `Memory.Allocation.Leak` (enum)
- `Memory.Allocation.Leak.Detector` (class)
- `Memory.Allocation.Leak.Detector.Net` (struct)
- `Memory.Allocation.Leak.Error` (enum)
- `Memory.Allocation.Peak` (enum)
- `Memory.Allocation.Peak.Tracker` (class)
- `Memory.Allocation.Peak.Tracker.Peak` (struct)
- `Memory.Allocation.Profiler` (class)
- `Memory.Allocation.Profiler.Allocations` (struct)
- `Memory.Allocation.Profiler.Bytes` (struct)
- `Memory.Allocation.Statistics` (struct)
- `Memory.Allocation.Statistics.Availability` (enum)
- `Memory.Allocation.Statistics.Bytes` (struct)
- `Memory.Allocation.Statistics.Delta` (struct)
- `Memory.Allocation.Statistics.Instrumentation` (enum)
- `Memory.Allocation.Statistics.Net` (struct)
- `Memory.Allocation.Statistics.Scope` (enum)
- `Memory.Allocation.Tracker` (enum)

### Kernel_Memory_Map

- `Memory.Allocation.Align` (enum)
- `Memory.Error` (enum)
- `Memory.Map.Completion` (enum)
- `Memory.Map.Index` (typealias)
- `Memory.Map.Offset` (typealias)
- `Memory.Map.Page` (enum)
- `Memory.Map.Page.Align` (enum)
- `Memory.Map.Page.Lock` (enum)
- `Memory.Map.Page.Lock.All` (enum)
- `Memory.Map.Page.Lock.All.Options` (typealias)
- `Memory.Map.Range` (enum)
- `Memory.Shared.Mode` (struct)
- `Memory.Shared.Mode.Create` (enum)

### Kernel_Signal

- `POSIX.Kernel.Signal.Termination` (enum)
- `POSIX.Kernel.Signal.Termination.Error` (enum)

### Kernel_System

- `POSIX.Kernel.Name` (typealias)

### Kernel_Terminal

- `Terminal.Mode.Raw.Token` (struct)

### Kernel_Test_Support

- `POSIX.Kernel.Event.Test` (enum)
- `POSIX.Kernel.Event.Test.Error` (struct)
- `POSIX.Kernel.File.Test` (enum)
- `POSIX.Kernel.File.Test.Error` (struct)
- `POSIX.Kernel.File.Test.Failure` (enum)
- `POSIX.Kernel.File.Test.Temporary` (struct)
- `POSIX.Kernel.Temporary` (enum)
- `POSIX.Kernel.Thread.Test` (enum)
- `POSIX.Kernel.Thread.Test.Box` (class)
- `POSIX.Kernel.Thread.Test.Harness` (class)
- `POSIX.Kernel.Thread.Test.Timeout` (struct)
- `Toolchain` (enum)

### Kernel_Thread

- `ISO.9945.Kernel.Thread.Handle.Join` (enum)
- `ISO.9945.Kernel.Thread.Handle.Reference` (class)
- `POSIX.Kernel.Thread.Affinity` (struct)
- `POSIX.Kernel.Thread.Affinity.Error` (enum)
- `POSIX.Kernel.Thread.Affinity.Failure` (enum)
- `POSIX.Kernel.Thread.Affinity.Kind` (enum)
- `POSIX.Kernel.Thread.Affinity.Support` (enum)
- `POSIX.Kernel.Thread.Count` (typealias)
- `POSIX.Kernel.Thread.ID` (typealias)
- `POSIX.Kernel.Thread.Local` (class)
- `POSIX.Kernel.Thread.Spawn` (struct)
- `POSIX.Kernel.Thread.Spawn.Options` (struct)
- `POSIX.Kernel.Thread.Spawn.Options.Stack` (typealias)
- `POSIX.Kernel.Thread.Trap` (struct)

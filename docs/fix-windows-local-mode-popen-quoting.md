# Fix: Windows Local Mode — callShellCommandForStdout

## Problem

After switching to C++ (cpp-cellframe), local mode stopped working on Windows.

### Symptoms

1. All `callShellCommandForStdout` calls failed with:
   ```
   "C:/Program" не является внутренней или внешней командой
   ```
2. Flashing console window (`cmd.exe`) appeared every time a command was executed
3. Child process stderr leaked into the app console (e.g. `schtasks` errors from
   `cellframe-node-config.exe`)

### Cascading failures

- `nodeRunning()`, `nodeServiceLoaded()`, `networks()`, `configValue()` — all returned empty/false
- `openNotificationChannel()` failed with `Bad configuration: listen-address`
- Node version could not be retrieved
- Wallet list polling returned no data

## Root Cause

`callShellCommandForStdout()` used `popen()` to run shell commands.
On Windows, `popen()` internally invokes `cmd.exe /c <command>`, which:

1. **Breaks paths with spaces**: `cmd.exe /c` strips the first and last quote when
   the command starts with `"`, breaking `"C:/Program Files/..."` into `C:/Program`
2. **Opens a visible console window**: `popen` creates a child process without
   `CREATE_NO_WINDOW`, causing a `cmd.exe` window to flash on screen
3. **Leaks child stderr**: child process stderr (e.g. `schtasks` errors from
   `cellframe-node-config.exe`) goes directly to the parent app's console

## Fix

Replaced `popen()` on Windows with `CreateProcess` + pipe-based stdout capture:

- `CREATE_NO_WINDOW` flag — no visible console window
- `STARTF_USESTDHANDLES` — stdout piped back via `CreatePipe`
- stderr redirected to `NUL` — suppresses stray child error output
- No `cmd.exe` intermediary — paths with spaces work correctly without extra quoting
- Linux/macOS path unchanged (`popen`/`pclose`)

## Fix Location

**File:** `cpp-cellframe/NodeInterface/fs_based/CellframeNodeFsBasedImpl.cpp`
**Function:** `callShellCommandForStdout()`

## Affected Functionality

All local-mode operations that call `callShellCommandForStdout`:
- `nodeVersion()`
- `nodeServiceLoaded()` / `nodeRunning()`
- `networks()`
- `configValue()` / `setConfigValue()`
- `nodeCommand()` (non-jsonrpc mode)
- `toolCommand()` / `configCommand()`
- `nodeServiceLoad()` / `nodeServiceUnload()`
- `nodeProcessStart()` / `nodeProcessStop()`
- `openNotificationChannel()` (indirectly via `configValue`)

## Platform Impact

- **Windows**: Fixed (paths with spaces, no flashing window, no stderr leak)
- **Linux/macOS**: No change (still uses `popen`/`pclose`)
- **iOS**: Not affected (shell commands disabled)

---

## Fix #2: ThreadPool Shutdown Deadlock on Windows (MinGW)

### Problem

Application hangs on shutdown in `ThreadPool::shutdown()`. Any heap operation
(join, detach, `new std::thread(move)`) from the main thread deadlocks.

### Root Cause

Classic **loader lock + heap lock** deadlock in MinGW/MSYS2 environment:

1. Worker threads exit simultaneously after `m_stop = true`
2. Thread A: `~_State_impl()` → `free()` → acquires **heap lock**, then
   `RtlRegisterSecureMemoryCacheCallback` → `RtlGetFullPathName_UstrEx` → needs **loader lock**
3. Thread B: `_endthreadex` → `LdrShutdownThread` → acquires **loader lock**,
   then `DllMain(DLL_THREAD_DETACH)` → Qt6Core → pcre2 → needs **heap lock**
4. **Circular dependency**: heap lock ↔ loader lock
5. Main thread and all other workers wait for the poisoned heap lock forever

### Fix

**File:** `cellframe-ui-sdk/wallet/handlers/Factory/DapTaskRunner.cpp`

Three coordinated changes on Windows (`#ifdef _WIN32`):

1. **Worker lambda**: call `ExitThread(0)` instead of `return` — skips
   `_State_impl` destructor and CRT `_endthreadex` cleanup, eliminating
   heap lock acquisition outside of loader lock context
2. **`shutdown()`**: skip thread cleanup entirely (no join/detach/new) —
   avoids any heap operations from the main thread
3. **`pool()`**: allocate `ThreadPool` with `new` (intentional leak) —
   prevents `~ThreadPool` → `~std::thread` → `std::terminate` for
   workers that exited via `ExitThread` (still appear "joinable")

### Why ExitThread Works

- `ExitThread` calls `LdrShutdownThread` (DLL_THREAD_DETACH under loader lock)
  but does NOT free `_State_impl` or CRT tiddata
- Without any `free()` calls outside the loader lock, no thread holds
  heap lock while needing loader lock → circular dependency is broken
- Each thread's DLL_THREAD_DETACH runs under loader lock (serialized),
  and any heap operations inside it happen while holding the loader lock
  (same thread holds both → no deadlock)

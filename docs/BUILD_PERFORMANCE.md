# Build Performance Analysis

This document describes critical factors affecting project compilation speed and provides a list of problematic files.

## Project Statistics

| Metric | Value |
|--------|-------|
| Total source files (.cpp + .h) | 3061 |
| CMakeLists.txt files | 186 |
| Static libraries | 123 |
| QML files | 563 |
| C files in cellframe-sdk | 1218 |
| C++ files in cellframe-ui-sdk/wallet/handlers | 155 |

---

## Critical Issues

### 1. Debug Build with Maximum Debug Information

**Location:** `cellframe-sdk/dap-sdk/cmake/OS_Detection.cmake` (lines 110, 169, 181, 224)

**Current flags:**
```cmake
-g3 -ggdb -fno-eliminate-unused-debug-symbols -fno-strict-aliasing
```

**Impact:**
- `-g3` includes maximum debug info (macros, all variables)
- Increases compilation time by 30-50%
- Generates very large .o files (up to 10x larger)
- Significantly slows down linking

**Recommendation:**
```cmake
# Replace -g3 with -g or -g1 for regular development
-g -ggdb -fno-strict-aliasing
```

---

### 2. Missing Precompiled Headers (PCH)

**Location:** All CMakeLists.txt files in `cellframe-ui-sdk/wallet/handlers/`

**Impact:**
- 607 Qt header inclusions (`<Q...>`) in handlers alone
- Each .cpp file re-parses Qt headers (~0.5-1 sec per file)
- Estimated loss: 100-150 seconds on full build (handlers only)

**Recommendation:**
Add to `cellframe-ui-sdk/wallet/handlers/CMakeLists.txt`:
```cmake
target_precompile_headers(dap-wallet-handlers PRIVATE
    <QObject>
    <QString>
    <QVariant>
    <QVariantMap>
    <QJsonObject>
    <QJsonDocument>
    <QJsonArray>
    <QDebug>
    <memory>
    <functional>
)
```

---

### 3. Heavy Cryptographic Headers

These headers are extremely large and slow to parse. Any change to files that include them triggers full recompilation.

| File | Lines | Category |
|------|-------|----------|
| `cellframe-sdk/dap-sdk/crypto/src/GOST/table.h` | 8204 | Crypto tables |
| `cellframe-sdk/dap-sdk/3rdparty/libmdbx/mdbx.h` | 6653 | Database |
| `cellframe-sdk/dap-sdk/crypto/src/sig_shipovnik/streebog/gost3411-2012-precalc.h` | 1426 | Crypto |
| `cellframe-sdk/dap-sdk/core/include/dap_common.h` | 1248 | Core utilities |
| `cellframe-sdk/dap-sdk/3rdparty/uthash/src/uthash.h` | 1138 | Hash macros |
| `cellframe-sdk/dap-sdk/3rdparty/uthash/src/utlist.h` | 1073 | List macros |
| `cellframe-sdk/dap-sdk/3rdparty/json-c/json_object.h` | 1077 | JSON |

**Recommendation:**
- Consider wrapping these in dedicated compilation units
- Use forward declarations where possible
- Add these to PCH if frequently included

---

### 4. Release Build with Heavy Optimizations

**Location:** `cellframe-sdk/dap-sdk/cmake/OS_Detection.cmake` (lines 134, 156, 173)

**Current flags:**
```cmake
-O3 -ffast-math -ftree-vectorize -ffunction-sections
```

**Impact:**
- `-O3` enables aggressive optimizations (loop unrolling, vectorization, inlining)
- Compilation 2-3x slower compared to `-O0`
- Beneficial for production, but slows development builds

**Recommendation:**
For development, consider using `-O1` or `-O2` instead of `-O3`.

---

## Problematic Files List

### Large Headers (>1000 lines)

These files significantly impact compilation time when included:

```
cellframe-sdk/dap-sdk/crypto/src/GOST/table.h                                    (8204 lines)
cellframe-sdk/dap-sdk/3rdparty/libmdbx/mdbx.h                                    (6653 lines)
cellframe-ui-sdk/qrscanner/zxing-cpp/core/src/libzueci/zueci_gbk.h               (4047 lines)
cellframe-ui-sdk/qrscanner/zxing-cpp/core/src/libzueci/zueci_big5.h              (3884 lines)
cellframe-ui-sdk/qrscanner/zxing-cpp/core/src/libzueci/zueci_ksx1001.h           (2932 lines)
cellframe-ui-sdk/qrscanner/zxing-cpp/core/src/libzueci/zueci_gb2312.h            (2381 lines)
cellframe-ui-sdk/qrscanner/zxing-cpp/core/src/libzueci/zueci_sjis.h              (2286 lines)
cellframe-sdk/dap-sdk/3rdparty/secp256k1/src/wycheproof/ecdsa_secp256k1_sha256_bitcoin_test.h (1564 lines)
cellframe-sdk/dap-sdk/crypto/src/sig_shipovnik/streebog/gost3411-2012-precalc.h  (1426 lines)
cellframe-sdk/3rdparty/monero_crypto/crypto_ops_builder/ref10CommentedCombined/base.h (1344 lines)
cellframe-sdk/3rdparty/monero_crypto/crypto_ops_builder/ref10/base.h             (1344 lines)
cellframe-sdk/dap-sdk/core/include/dap_common.h                                  (1248 lines)
cellframe-sdk/dap-sdk/3rdparty/secp256k1/src/field_10x26_impl.h                  (1243 lines)
cellframe-sdk/dap-sdk/core/include/dap_fnmatch_loop.h                            (1223 lines)
cellframe-sdk/dap-sdk/crypto/src/falcon/inner.h                                  (1166 lines)
cellframe-sdk/dap-sdk/3rdparty/uthash/src/uthash.h                               (1138 lines)
cellframe-ui-sdk/qrscanner/zxing-cpp/core/src/libzueci/zueci_sb.h                (1112 lines)
cellframe-sdk/dap-sdk/3rdparty/json-c/json_object.h                              (1077 lines)
cellframe-sdk/dap-sdk/3rdparty/uthash/src/utlist.h                               (1073 lines)
cellframe-sdk/dap-sdk/3rdparty/secp256k1/src/modules/schnorrsig/tests_impl.h     (1017 lines)
```

### CMake Files Using file(GLOB)

These may cause issues with incremental builds and MOC:

```
cellframe-ui-sdk/wallet/TransactionModule/CMakeLists.txt
cpp-cellframe/NodeInterface/CMakeLists.txt
cpp-cellframe/SDKInterface/CMakeLists.txt
cellframe-ui-sdk/wallet/handlers/Xchange/CMakeLists.txt
cellframe-ui-sdk/wallet/handlers/TxCond/CMakeLists.txt
cellframe-ui-sdk/wallet/handlers/VPN/CMakeLists.txt
cellframe-ui-sdk/wallet/handlers/SrvStake/CMakeLists.txt
cellframe-ui-sdk/wallet/handlers/Remove/CMakeLists.txt
cellframe-ui-sdk/wallet/handlers/NetSrv/CMakeLists.txt
cellframe-ui-sdk/wallet/handlers/Node/CMakeLists.txt
cellframe-ui-sdk/wallet/handlers/Poll/CMakeLists.txt
cellframe-ui-sdk/wallet/handlers/Queue/CMakeLists.txt
```

### Template-Heavy Headers

These headers contain templates that are instantiated in every .cpp that includes them:

```
cellframe-ui-sdk/wallet/handlers/Core/CommandRegistry.h
cellframe-ui-sdk/wallet/handlers/Core/QuotaFactory.h
cellframe-ui-sdk/wallet/handlers/Factory/DapWorkerFactory.h
cellframe-ui-sdk/wallet/handlers/Factory/CommandRegistration.h
cellframe-ui-sdk/wallet/TransactionModule/UIFormatters/DapUIFormatterFactory.h
cellframe-ui-sdk/wallet/models/generic/DapGenericModel.h
cellframe-ui-sdk/wallet/models/generic/DapGenericModelImpl.h               (795 lines)
cellframe-ui-sdk/wallet/models/generic/DapGenericItem.h
```

---

## Quick Fixes

### 1. Install and Configure ccache

```bash
# Install
sudo apt install ccache

# Configure (add to ~/.bashrc or build script)
export CC="ccache gcc"
export CXX="ccache g++"

# Or configure via CMake
cmake -DCMAKE_C_COMPILER_LAUNCHER=ccache \
      -DCMAKE_CXX_COMPILER_LAUNCHER=ccache \
      ..
```

**Expected improvement:** 70-90% on repeated builds

### 2. Reduce Debug Info Level

Edit `cellframe-sdk/dap-sdk/cmake/OS_Detection.cmake`:

```cmake
# Line 110: Replace -g3 with -g
-set(_CCOPT "-DDAP_DEBUG ${CFLAGS_WARNINGS} -g3 -ggdb ...")
+set(_CCOPT "-DDAP_DEBUG ${CFLAGS_WARNINGS} -g -ggdb ...")

# Apply same change to lines 169, 181, 224
```

**Expected improvement:** 20-30% on Debug builds

### 3. Verify Parallel Jobs

```bash
# For make
make -j$(nproc)

# For ninja
ninja -j$(nproc)

# Or via CMake
cmake --build build -j$(nproc)
```

### 4. Use Faster Linker (mold or lld)

```bash
# Install mold
sudo apt install mold

# Use with CMake
cmake -DCMAKE_EXE_LINKER_FLAGS="-fuse-ld=mold" \
      -DCMAKE_SHARED_LINKER_FLAGS="-fuse-ld=mold" \
      ..
```

**Expected improvement:** 2-5x faster linking

---

## Priority Matrix

| Priority | Action | Expected Effect | Complexity |
|----------|--------|-----------------|------------|
| 1 | Install ccache | -70-90% repeated builds | Low |
| 2 | Use `-g` instead of `-g3` | -20-30% Debug build | Low |
| 3 | Add PCH for Qt headers | -30-40% | Medium |
| 4 | Use mold/lld linker | -50-80% link time | Low |
| 5 | Enable Unity Build | -20-30% | Medium |
| 6 | Replace file(GLOB) with explicit lists | Stable incremental builds | Medium |

---

## Appendix: Full List of Large Headers (>500 lines)

```
8204  cellframe-sdk/dap-sdk/crypto/src/GOST/table.h
6653  cellframe-sdk/dap-sdk/3rdparty/libmdbx/mdbx.h
4047  cellframe-ui-sdk/qrscanner/zxing-cpp/core/src/libzueci/zueci_gbk.h
3884  cellframe-ui-sdk/qrscanner/zxing-cpp/core/src/libzueci/zueci_big5.h
2932  cellframe-ui-sdk/qrscanner/zxing-cpp/core/src/libzueci/zueci_ksx1001.h
2381  cellframe-ui-sdk/qrscanner/zxing-cpp/core/src/libzueci/zueci_gb2312.h
2286  cellframe-ui-sdk/qrscanner/zxing-cpp/core/src/libzueci/zueci_sjis.h
1564  cellframe-sdk/dap-sdk/3rdparty/secp256k1/src/wycheproof/ecdsa_secp256k1_sha256_bitcoin_test.h
1426  cellframe-sdk/dap-sdk/crypto/src/sig_shipovnik/streebog/gost3411-2012-precalc.h
1344  cellframe-sdk/3rdparty/monero_crypto/crypto_ops_builder/ref10CommentedCombined/base.h
1344  cellframe-sdk/3rdparty/monero_crypto/crypto_ops_builder/ref10/base.h
1248  cellframe-sdk/dap-sdk/core/include/dap_common.h
1243  cellframe-sdk/dap-sdk/3rdparty/secp256k1/src/field_10x26_impl.h
1223  cellframe-sdk/dap-sdk/core/include/dap_fnmatch_loop.h
1166  cellframe-sdk/dap-sdk/crypto/src/falcon/inner.h
1138  cellframe-sdk/dap-sdk/3rdparty/uthash/src/uthash.h
1112  cellframe-ui-sdk/qrscanner/zxing-cpp/core/src/libzueci/zueci_sb.h
1077  cellframe-sdk/dap-sdk/3rdparty/json-c/json_object.h
1073  cellframe-sdk/dap-sdk/3rdparty/uthash/src/utlist.h
1017  cellframe-sdk/dap-sdk/3rdparty/secp256k1/src/modules/schnorrsig/tests_impl.h
966   cellframe-sdk/dap-sdk/3rdparty/secp256k1/src/scalar_4x64_impl.h
953   cellframe-sdk/dap-sdk/core/include/dap_math_ops.h
939   cellframe-sdk/dap-sdk/crypto/src/falcon/fpr.h
924   cellframe-sdk/dap-sdk/3rdparty/secp256k1/src/group_impl.h
909   cellframe-sdk/dap-sdk/3rdparty/secp256k1/include/secp256k1.h
863   cellframe-sdk/dap-sdk/3rdparty/secp256k1/src/ecmult_impl.h
811   cellframe-sdk/dap-sdk/crypto/src/falcon/falcon.h
804   cellframe-sdk/dap-sdk/3rdparty/secp256k1/src/scalar_8x32_impl.h
795   cellframe-ui-sdk/wallet/models/generic/DapGenericModelImpl.h
794   cellframe-sdk/dap-sdk/3rdparty/secp256k1/src/modinv64_impl.h
738   cellframe-sdk/dap-sdk/3rdparty/secp256k1/src/modinv32_impl.h
694   cellframe-sdk/dap-sdk/crypto/src/iaes/iaes_tables.h
647   cellframe-sdk/3rdparty/libzip/lib/zipint.h
601   cellframe-sdk/modules/net/include/dap_chain_ledger.h
599   cellframe-sdk/dap-sdk/crypto/XKCP/lib/high/Keccak/SP800-185/SP800-185.h
589   cellframe-sdk/dap-sdk/3rdparty/secp256k1/src/modules/ellswift/main_impl.h
579   cellframe-sdk/modules/common/include/dap_chain_datum_token.h
566   cellframe-sdk/dap-sdk/3rdparty/secp256k1/src/modules/extrakeys/tests_impl.h
533   cellframe-sdk/dap-sdk/3rdparty/secp256k1/src/field_5x52_impl.h
504   cellframe-sdk/dap-sdk/3rdparty/secp256k1/src/field_5x52_asm_impl.h
503   cellframe-sdk/modules/net/include/dap_chain_node_cli_cmd.h
503   cellframe-sdk/dap-sdk/io/include/dap_events_socket.h
```

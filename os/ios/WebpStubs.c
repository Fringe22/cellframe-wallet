/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 *
 * WebP and Qt NEON stubs for iOS Simulator
 * Qt's libqwebp.a and QtGui reference NEON-optimized functions that may not work on simulator.
 * These stubs provide empty implementations to satisfy the linker.
 */

#if defined(__APPLE__)
#include <TargetConditionals.h>
#endif

#if TARGET_OS_SIMULATOR

// WebP NEON stubs
void VP8DspInitNEON(void) {}
void VP8EncDspInitNEON(void) {}
void VP8FiltersInitNEON(void) {}
void VP8LDspInitNEON(void) {}
void VP8LEncDspInitNEON(void) {}
void WebPInitAlphaProcessingNEON(void) {}
void WebPInitConvertARGBToYUVNEON(void) {}
void WebPInitUpsamplersNEON(void) {}
void WebPRescalerDspInitNEON(void) {}
void InitSharpYuvNEON(void) {}

#endif // TARGET_OS_SIMULATOR

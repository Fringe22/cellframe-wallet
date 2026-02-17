/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 *
 * Qt NEON stubs for iOS Simulator
 * QtGui references NEON-optimized functions that may not be available on iOS Simulator.
 * These stubs provide fallback implementations.
 */

#if defined(__APPLE__)
#include <TargetConditionals.h>
#endif

#if TARGET_OS_SIMULATOR

#include <cstdint>
#include <cstring>
#include <QtCore/QFlags>
#include <QtCore/Qt>

// Forward declarations
class QRgba64;
template<class T> class QList;
struct QDitherInfo;
struct Operator;
struct QSpanData;
struct QImageData;
namespace QImageScale { struct QImageScaleInfo; }

// qt_memfill32 - fills memory with 32-bit value
void qt_memfill32(unsigned int* dest, unsigned int value, long long count) {
    for (long long i = 0; i < count; ++i) {
        dest[i] = value;
    }
}

// Composition function stubs
void comp_func_Plus_neon(unsigned int*, const unsigned int*, int, unsigned int) {}
void comp_func_solid_SourceOver_neon(unsigned int*, int, unsigned int, unsigned int) {}

// Fetch function stubs
const unsigned int* fetchARGB32ToARGB32PM_neon(unsigned int* buffer, const unsigned char*, int, int, 
                                                const QList<unsigned int>*, QDitherInfo*) { return buffer; }
const QRgba64* fetchARGB32ToRGBA64PM_neon(QRgba64* buffer, const unsigned char*, int, int,
                                          const QList<unsigned int>*, QDitherInfo*) { return buffer; }
const unsigned int* fetchRGBA8888ToARGB32PM_neon(unsigned int* buffer, const unsigned char*, int, int, 
                                                  const QList<unsigned int>*, QDitherInfo*) { return buffer; }
const QRgba64* fetchRGBA8888ToRGBA64PM_neon(QRgba64* buffer, const unsigned char*, int, int,
                                            const QList<unsigned int>*, QDitherInfo*) { return buffer; }

// Store function stubs
void storeRGBXFromARGB32PM_neon(unsigned char*, const unsigned int*, int, int, const QList<unsigned int>*, QDitherInfo*) {}
void storeRGB32FromARGB32PM_neon(unsigned char*, const unsigned int*, int, int, const QList<unsigned int>*, QDitherInfo*) {}
void storeARGB32FromARGB32PM_neon(unsigned char*, const unsigned int*, int, int, const QList<unsigned int>*, QDitherInfo*) {}
void storeRGBA8888FromARGB32PM_neon(unsigned char*, const unsigned int*, int, int, const QList<unsigned int>*, QDitherInfo*) {}

// Convert function stubs
void convertARGB32ToARGB32PM_neon(unsigned int*, int, const QList<unsigned int>*) {}
void convertARGB32ToRGBA64PM_neon(QRgba64*, const unsigned int*, int, const QList<unsigned int>*, QDitherInfo*) {}
void convertRGBA8888ToARGB32PM_neon(unsigned int*, int, const QList<unsigned int>*) {}
void convertRGBA8888ToRGBA64PM_neon(QRgba64*, const unsigned int*, int, const QList<unsigned int>*, QDitherInfo*) {}
bool convert_RGB888_to_RGB32_neon(QImageData*, const QImageData*, QFlags<Qt::ImageConversionFlag>) { return false; }

// Blend function stubs  
void qt_blend_rgb32_on_rgb32_neon(unsigned char*, int, const unsigned char*, int, int, int, int) {}
void qt_blend_argb32_on_argb32_neon(unsigned char*, int, const unsigned char*, int, int, int, int) {}
void qt_blend_argb32_on_argb32_scanline_neon(unsigned int*, const unsigned int*, int, unsigned int) {}

// Misc function stubs
void qt_fetch_radial_gradient_neon(unsigned int*, const Operator*, const QSpanData*, int, int, int) {}
void qt_fetchUntransformed_888_neon(unsigned int*, const Operator*, const QSpanData*, int, int, int) {}
void qt_convert_rgb888_to_rgb32_neon(unsigned int*, const unsigned char*, int) {}

// Image scaling stubs with template parameters
template<bool T> void qt_qimageScaleAARGBA_down_xy_neon(QImageScale::QImageScaleInfo*, unsigned int*, int, int, int, int) {}
template<bool T> void qt_qimageScaleAARGBA_down_x_up_y_neon(QImageScale::QImageScaleInfo*, unsigned int*, int, int, int, int) {}
template<bool T> void qt_qimageScaleAARGBA_up_x_down_y_neon(QImageScale::QImageScaleInfo*, unsigned int*, int, int, int, int) {}

// Explicit template instantiations
template void qt_qimageScaleAARGBA_down_xy_neon<false>(QImageScale::QImageScaleInfo*, unsigned int*, int, int, int, int);
template void qt_qimageScaleAARGBA_down_xy_neon<true>(QImageScale::QImageScaleInfo*, unsigned int*, int, int, int, int);
template void qt_qimageScaleAARGBA_down_x_up_y_neon<false>(QImageScale::QImageScaleInfo*, unsigned int*, int, int, int, int);
template void qt_qimageScaleAARGBA_down_x_up_y_neon<true>(QImageScale::QImageScaleInfo*, unsigned int*, int, int, int, int);
template void qt_qimageScaleAARGBA_up_x_down_y_neon<false>(QImageScale::QImageScaleInfo*, unsigned int*, int, int, int, int);
template void qt_qimageScaleAARGBA_up_x_down_y_neon<true>(QImageScale::QImageScaleInfo*, unsigned int*, int, int, int, int);

#endif // TARGET_OS_SIMULATOR

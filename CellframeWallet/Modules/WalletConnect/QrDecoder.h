/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef QR_DECODER_H
#define QR_DECODER_H

#include <QString>

/**
 * @brief Decode QR code from image file
 * @param imagePath Path to image file
 * @return Decoded string or empty string if decoding failed
 */
QString decodeQRFromImageFile(const QString& imagePath);

#endif // QR_DECODER_H

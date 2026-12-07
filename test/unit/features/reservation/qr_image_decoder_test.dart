import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:optimeal/features/reservation/data/services/qr_image_decoder.dart';
import 'package:zxing2/qrcode.dart';

void main() {
  test('đọc được mã QR từ ảnh PNG đã chọn', () {
    const code = 'OPTIMEAL-PICKUP-reservation-1-claimer-1';
    final matrix = Encoder.encode(code, ErrorCorrectionLevel.m).matrix!;
    const scale = 8;
    const margin = 4;
    final image = img.Image(
      width: (matrix.width + margin * 2) * scale,
      height: (matrix.height + margin * 2) * scale,
    );
    img.fill(image, color: img.ColorRgb8(255, 255, 255));
    for (var y = 0; y < matrix.height; y++) {
      for (var x = 0; x < matrix.width; x++) {
        if (matrix.get(x, y) != 1) continue;
        img.fillRect(
          image,
          x1: (x + margin) * scale,
          y1: (y + margin) * scale,
          x2: (x + margin + 1) * scale - 1,
          y2: (y + margin + 1) * scale - 1,
          color: img.ColorRgb8(0, 0, 0),
        );
      }
    }

    expect(
        QrImageDecoder.decode(Uint8List.fromList(img.encodePng(image))), code);
  });

  test('ảnh không có QR trả về null', () {
    final image = img.Image(width: 100, height: 100);
    img.fill(image, color: img.ColorRgb8(255, 255, 255));
    expect(QrImageDecoder.decode(Uint8List.fromList(img.encodePng(image))),
        isNull);
  });
}

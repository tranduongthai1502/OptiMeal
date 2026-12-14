import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:zxing2/qrcode.dart';

/// Đọc QR từ ảnh đã chọn, chạy trên cả mobile và web.
class QrImageDecoder {
  static String? decode(Uint8List bytes) {
    final image = img.decodeImage(bytes);
    if (image == null) return null;

    final rgba = image.convert(numChannels: 4);
    final pixels =
        rgba.getBytes(order: img.ChannelOrder.abgr).buffer.asInt32List();
    final source = RGBLuminanceSource(image.width, image.height, pixels);
    final bitmap = BinaryBitmap(GlobalHistogramBinarizer(source));

    try {
      return QRCodeReader().decode(bitmap).text;
    } catch (_) {
      return null;
    }
  }
}

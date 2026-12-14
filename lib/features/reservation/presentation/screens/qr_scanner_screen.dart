import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:optimeal/core/localization/app_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/services/qr_image_decoder.dart';
import '../providers/reservation_provider.dart';

class QrScannerScreen extends ConsumerStatefulWidget {
  final String reservationId;

  const QrScannerScreen({super.key, required this.reservationId});

  @override
  ConsumerState<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends ConsumerState<QrScannerScreen> {
  final MobileScannerController _scannerController = MobileScannerController();
  bool _isProcessing = false;

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _handleBarcode(BarcodeCapture capture) async {
    if (_isProcessing) return;
    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final rawValue = barcodes.first.rawValue;
    if (rawValue == null || rawValue.isEmpty) return;

    await _processCode(rawValue);
  }

  Future<void> _processCode(String code) async {
    setState(() => _isProcessing = true);

    final success = await ref
        .read(reservationNotifierProvider.notifier)
        .confirmPickup(widget.reservationId, code);

    if (!mounted) return;

    if (success) {
      ref.invalidate(reservationByIdProvider(widget.reservationId));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              AppText('Xác nhận giao nhận thành công! Đã hoàn tất chia sẻ.'),
          backgroundColor: AppColors.primary,
        ),
      );
      context.pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: AppText(ref.read(reservationNotifierProvider).errorMessage ??
              'Mã QR không khớp với lượt giữ chỗ này.'),
          backgroundColor: AppColors.error,
        ),
      );
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _pickQrImage() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);
    try {
      final image = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (image == null) return;

      final code =
          await compute(QrImageDecoder.decode, await image.readAsBytes());
      if (!mounted) return;
      if (code == null || code.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: AppText('Ảnh này không có mã QR đọc được.'),
          backgroundColor: AppColors.error,
        ));
        return;
      }
      await _processCode(code);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: AppText('Không mở hoặc đọc được ảnh đã chọn.'),
          backgroundColor: AppColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const AppText('Quét mã QR xác nhận'),
        actions: [
          IconButton(
            icon: ValueListenableBuilder<MobileScannerState>(
              valueListenable: _scannerController,
              builder: (context, state, child) {
                return Icon(
                  state.torchState == TorchState.on
                      ? Icons.flash_on
                      : Icons.flash_off,
                  color: state.torchState == TorchState.on
                      ? Colors.amber
                      : Colors.grey,
                );
              },
            ),
            onPressed: () => _scannerController.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _scannerController,
            onDetect: _handleBarcode,
          ),

          // Focus Target Overlay
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.primaryLight, width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),

          Positioned(
            bottom: 40,
            left: 24,
            right: 24,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const AppText(
                    'Hướng camera về phía mã QR trên điện thoại người nhận',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: _isProcessing ? null : _pickQrImage,
                  icon: _isProcessing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.photo_library_outlined),
                  label: const AppText('Chọn ảnh QR từ máy'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

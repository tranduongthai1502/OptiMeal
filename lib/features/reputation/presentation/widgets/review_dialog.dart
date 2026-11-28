import 'package:flutter/material.dart';
import 'package:optimeal/core/localization/app_text.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/review.dart';

class ReviewDialog extends StatefulWidget {
  final String reservationId;
  final String reviewerId;
  final String targetUserId;
  final String targetUserName;
  final void Function(Review review) onSubmit;

  const ReviewDialog({
    super.key,
    required this.reservationId,
    required this.reviewerId,
    required this.targetUserId,
    required this.targetUserName,
    required this.onSubmit,
  });

  @override
  State<ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<ReviewDialog> {
  int _rating = 5;
  final _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: AppText('Đánh giá ${widget.targetUserName}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const AppText(
              'Giao dịch tự lấy thực phẩm diễn ra thế nào?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondaryLight,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                final starIndex = index + 1;
                return IconButton(
                  icon: Icon(
                    starIndex <= _rating
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    color: Colors.amber,
                    size: 32,
                  ),
                  onPressed: () => setState(() => _rating = starIndex),
                );
              }),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _commentController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: localizeAppText(
                  context,
                  'Nhận xét về độ tươi ngon, đúng hẹn, thái độ...',
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const AppText('Bỏ qua'),
        ),
        ElevatedButton(
          onPressed: () {
            final review = Review(
              id: 'rev-${DateTime.now().millisecondsSinceEpoch}',
              reservationId: widget.reservationId,
              reviewerId: widget.reviewerId,
              targetUserId: widget.targetUserId,
              rating: _rating,
              comment: _commentController.text.trim(),
              createdAt: DateTime.now(),
            );
            widget.onSubmit(review);
            Navigator.pop(context);
          },
          child: const AppText('Gửi đánh giá'),
        ),
      ],
    );
  }
}

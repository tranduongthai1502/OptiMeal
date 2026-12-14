import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:optimeal/features/map_search/presentation/widgets/map_pin_widgets.dart';

void main() {
  const pin = MapPinData(
    id: 'food-1',
    label: 'Một món ăn có tên rất dài trên bản đồ',
    icon: Icons.fastfood_rounded,
    pinColor: Colors.orange,
    ringColor: Colors.yellow,
    isPulsing: true,
  );

  testWidgets('food map pin fits its 72 pixel marker even while pulsing',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 72,
              height: 72,
              child: MapPinWidget(
                data: pin,
                animation: AlwaysStoppedAnimation<double>(0.99),
                showLabel: false,
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text(pin.label), findsNothing);
  });
}

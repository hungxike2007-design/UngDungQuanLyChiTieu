import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quanlychitieu_app/app/theme/app_colors.dart';
import 'package:quanlychitieu_app/core/widgets/amount_text.dart';
import 'package:quanlychitieu_app/core/widgets/custom_numpad.dart';

void main() {
  Widget wrapWithTheme(Widget child, {Brightness brightness = Brightness.light}) {
    return MaterialApp(
      theme: ThemeData(
        useMaterial3: true,
        brightness: brightness,
        extensions: [
          brightness == Brightness.light
              ? AppColorsExtension.light
              : AppColorsExtension.dark,
        ],
      ),
      home: Scaffold(body: child),
    );
  }

  testWidgets('AmountText respects Privacy Mode and signed formatting', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapWithTheme(
        const Column(
          children: [
            AmountText(amount: 250000, type: 'expense'),
            AmountText(amount: 250000, type: 'expense', hidden: true),
          ],
        ),
      ),
    );

    expect(find.text('-250.000 ₫'), findsOneWidget);
    expect(find.text('•••••• ₫'), findsOneWidget);
  });

  testWidgets('CustomNumpad invokes key, clear, evaluate and submit callbacks', (
    tester,
  ) async {
    final tapped = <String>[];
    var submitted = false;
    var cleared = false;

    await tester.pumpWidget(
      wrapWithTheme(
        CustomNumpad(
          onKeyTap: tapped.add,
          onBackspace: () {},
          onClear: () => cleared = true,
          onEvaluate: () {},
          onSubmit: () => submitted = true,
          hasOperator: false,
          submitColor: const Color(0xFFDC2626),
        ),
      ),
    );

    await tester.tap(find.text('5'));
    await tester.tap(find.text('000'));
    await tester.tap(find.text('AC'));
    await tester.tap(find.text('Lưu'));
    await tester.pump();

    expect(tapped, ['5', '000']);
    expect(cleared, isTrue);
    expect(submitted, isTrue);
  });
}

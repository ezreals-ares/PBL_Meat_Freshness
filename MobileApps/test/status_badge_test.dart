import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meatfresh_ai/presentation/theme/theme.dart';
import 'package:meatfresh_ai/presentation/widgets/status_badge.dart';

void main() {
  testWidgets('Unknown and non-meat badges never use fresh styling', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              StatusBadge.fromResult('non_meat'),
              StatusBadge.fromResult('unrecognized'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('NON-MEAT'), findsOneWidget);
    expect(find.text('UNKNOWN'), findsOneWidget);
    final nonMeat = tester.widget<StatusBadge>(
      find.ancestor(
        of: find.text('NON-MEAT'),
        matching: find.byType(StatusBadge),
      ),
    );
    final unknown = tester.widget<StatusBadge>(
      find.ancestor(
        of: find.text('UNKNOWN'),
        matching: find.byType(StatusBadge),
      ),
    );
    expect(nonMeat.backgroundColor, isNot(AppColors.statusFreshSoft));
    expect(unknown.backgroundColor, isNot(AppColors.statusFreshSoft));
    expect(nonMeat.textColor, AppColors.textSecondary);
    expect(unknown.textColor, AppColors.textSecondary);
  });
}

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hci_flutter/widgets/button_loading_blob.dart';

void main() {
  testWidgets('blob menyatu, berputar saat terpisah, lalu menyatu kembali', (
    tester,
  ) async {
    Widget app({bool reduceMotion = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: const Center(
          child: FilledButton(
            onPressed: null,
            child: ButtonLoadingBlob(label: 'Menyimpan'),
          ),
        ),
      ),
    );

    final blob = find.byType(ButtonLoadingBlob);
    final artwork = find.descendant(
      of: blob,
      matching: find.byType(CustomPaint),
    );
    List<Invocation> paintFrame() {
      final canvas = TestRecordingCanvas();
      tester
          .widget<CustomPaint>(artwork)
          .painter!
          .paint(canvas, const Size(28, 24));
      return canvas.invocations.map((call) => call.invocation).toList();
    }

    List<Object?> circleCenters(List<Invocation> frame) => [
      for (final call in frame)
        if (call.memberName == #drawCircle) call.positionalArguments.first,
    ];

    await tester.pumpWidget(app());
    expect(find.bySemanticsLabel('Menyimpan'), findsOneWidget);
    expect(circleCenters(paintFrame()), [Offset.zero, Offset.zero]);

    await tester.pump(const Duration(milliseconds: 700));
    final split = paintFrame();
    expect(circleCenters(split), [const Offset(-7, 0), const Offset(7, 0)]);
    expect(
      split
          .singleWhere((call) => call.memberName == #rotate)
          .positionalArguments
          .first,
      closeTo(math.pi, 0.001),
    );

    await tester.pump(const Duration(milliseconds: 650));
    expect(circleCenters(paintFrame()), [Offset.zero, Offset.zero]);
    expect(tester.getSize(blob), const Size(28, 24));

    await tester.pumpWidget(app(reduceMotion: true));
    final still = circleCenters(paintFrame());
    await tester.pumpAndSettle();
    expect(circleCenters(paintFrame()), still);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}

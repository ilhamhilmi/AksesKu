import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hci_flutter/widgets/living_blob.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('semua pose Living Blob terdaftar sebagai aset', () async {
    for (final state in LivingBlobState.values) {
      final bytes = await rootBundle.load(
        'assets/living_blob/${state.assetName}.png',
      );
      expect(bytes.lengthInBytes, greaterThan(0), reason: state.name);
    }
  });

  testWidgets('Reduce Motion menghentikan animasi tanpa menghilangkan pose', (
    tester,
  ) async {
    Widget loading({required bool reduceMotion}) => MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: const Directionality(
        textDirection: TextDirection.ltr,
        child: LivingBlob(state: LivingBlobState.loading),
      ),
    );

    await tester.pumpWidget(loading(reduceMotion: false));
    await tester.pump(const Duration(milliseconds: 450));
    final slide = tester.widget<SlideTransition>(find.byType(SlideTransition));
    expect(slide.position.value.dy, lessThan(0));

    await tester.pumpWidget(loading(reduceMotion: true));
    expect(find.byType(SlideTransition), findsNothing);
    expect(
      tester.widget<Image>(find.byType(Image)).excludeFromSemantics,
      isTrue,
    );
  });
}

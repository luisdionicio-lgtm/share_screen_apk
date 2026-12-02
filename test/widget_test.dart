import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:scream_link/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('screenlink/platform'),
          (call) async => call.method == 'info'
              ? {'wifi': true, 'tv': false, 'sdk': 36}
              : null,
        );
  });
  testWidgets('Home and settings remain usable on a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const ScreenLinkApp());
    await tester.pumpAndSettle();
    expect(find.text('Buscar televisores'), findsOneWidget);
    expect(find.text('AppCast'), findsOneWidget);
    await tester.tap(find.text('Configuración'));
    await tester.pumpAndSettle();
    expect(find.text('Video y audio originales'), findsOneWidget);
    expect(find.text('Usar este dispositivo como receptor'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Ayuda'));
    await tester.pumpAndSettle();
    expect(find.text('Tu pantalla, en grande'), findsOneWidget);
  });
}

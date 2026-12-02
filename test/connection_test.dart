import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:scream_link/features/connection_page.dart';
import 'package:scream_link/models/link_device.dart';
import 'package:scream_link/services/link_settings.dart';
import 'package:scream_link/theme/screenlink_theme.dart';

void main() {
  test('Quality, audio and reconnect settings persist', () async {
    SharedPreferences.setMockInitialValues({});
    final original = LinkSettings()
      ..quality = '1080p'
      ..fps = 60
      ..internalAudio = false
      ..microphone = true
      ..reconnect = false;
    await original.save();
    final restored = LinkSettings();
    await restored.load();
    expect(restored.quality, '1080p');
    expect(restored.fps, 60);
    expect(restored.internalAudio, false);
    expect(restored.microphone, true);
    expect(restored.reconnect, false);
  });
  testWidgets(
    'Pairing rejects an invalid PIN and passes the official AppCast selection',
    (tester) async {
      int starts = 0;
      bool? selectedMode;
      String? code;
      await tester.pumpWidget(
        MaterialApp(
          theme: screenLinkTheme(),
          home: ConnectionPage(
            device: const LinkDevice(
              name: 'Test TV',
              host: '192.168.1.2',
              port: 8765,
            ),
            settings: LinkSettings(),
            appCast: true,
            onStart: (pin, mode) async {
              starts++;
              code = pin;
              selectedMode = mode;
            },
          ),
        ),
      );
      await tester.scrollUntilVisible(
        find.text('Iniciar transmisión'),
        250,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('Iniciar transmisión'));
      await tester.pumpAndSettle();
      expect(starts, 0);
      expect(
        find.text('Escribe los seis dígitos mostrados en la TV'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField), '123456');
      await tester.scrollUntilVisible(
        find.text('Iniciar transmisión'),
        250,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('Iniciar transmisión'));
      await tester.pumpAndSettle();
      expect(starts, 1);
      expect(code, '123456');
      expect(selectedMode, true);
    },
  );
}

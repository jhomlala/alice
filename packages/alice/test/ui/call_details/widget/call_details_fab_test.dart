import 'package:alice/alice.dart';
import 'package:alice/src/ui/call_details/widget/call_details_fab.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../utils/test_helper.dart';

const _expectedCurl =
    'curl -X POST -H "Content-Type: application/json" '
    "--data \$'{\"name\":\"alice\"}' 'https://api.example.com/users'";

AliceHttpCall _createCall() => AliceHttpCall(1)
  ..loading = false
  ..method = 'POST'
  ..server = 'api.example.com'
  ..endpoint = '/users'
  ..secure = true
  ..request = (AliceHttpRequest()
    ..headers = {'Content-Type': 'application/json'}
    ..body = '{"name":"alice"}');

Future<void> _pumpFab(
  WidgetTester tester, {
  bool showShareButton = true,
}) async {
  final core = AliceCore(
    configuration: AliceConfiguration(showShareButton: showShareButton),
  );
  await tester.pumpWidget(
    TestHelper.wrapWithMaterialApp(
      CallDetailsFab(call: _createCall(), core: core),
    ),
  );
}

Future<void> _expandMenu(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.menu));
  await tester.pumpAndSettle();
}

/// Records clipboard writes made through the platform channel.
List<String?> _mockClipboard(WidgetTester tester) {
  final copiedTexts = <String?>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (MethodCall methodCall) async {
      if (methodCall.method == 'Clipboard.setData') {
        final arguments = methodCall.arguments as Map<Object?, Object?>;
        copiedTexts.add(arguments['text'] as String?);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return copiedTexts;
}

void main() {
  group('CallDetailsFab copy cURL', () {
    testWidgets('shows copy cURL action when the menu is expanded', (
      tester,
    ) async {
      await _pumpFab(tester);

      expect(find.byIcon(Icons.copy), findsNothing);

      await _expandMenu(tester);

      expect(find.byIcon(Icons.copy), findsOneWidget);
      expect(find.byIcon(Icons.terminal), findsOneWidget);
      expect(find.byIcon(Icons.share), findsOneWidget);
    });

    testWidgets('copies the cURL command and shows a confirmation', (
      tester,
    ) async {
      final copiedTexts = _mockClipboard(tester);
      await _pumpFab(tester);
      await _expandMenu(tester);

      await tester.tap(find.byIcon(Icons.copy));
      await tester.pumpAndSettle();

      expect(copiedTexts, [_expectedCurl]);
      expect(find.text('cURL command copied to clipboard.'), findsOneWidget);
      expect(find.byIcon(Icons.copy), findsNothing);
    });

    testWidgets('is available when showShareButton is false', (tester) async {
      final copiedTexts = _mockClipboard(tester);
      await _pumpFab(tester, showShareButton: false);
      await _expandMenu(tester);

      expect(find.byIcon(Icons.share), findsNothing);
      expect(find.byIcon(Icons.terminal), findsNothing);
      expect(find.byIcon(Icons.copy), findsOneWidget);

      await tester.tap(find.byIcon(Icons.copy));
      await tester.pumpAndSettle();

      expect(copiedTexts, [_expectedCurl]);
      expect(find.text('cURL command copied to clipboard.'), findsOneWidget);
    });
  });
}

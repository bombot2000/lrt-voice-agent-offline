import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cargo_voice_agent_offline/tariff_utils.dart' show formatTypedReply;
import 'package:flutter_test/flutter_test.dart';
import 'package:cargo_voice_agent_offline/chat_bubble.dart';
import 'package:cargo_voice_agent_offline/chat_message.dart';

void main() {
  test('highlights fixed motor fare without changing answer text', () {
    const answer = 'Motor 125cc\nTarif: Rp 402.500 per unit';
    final span = formatCargoMessage(answer, isUser: false);
    expect(span.toPlainText(), answer);
    final amount = span.children!.whereType<TextSpan>().firstWhere(
      (child) => child.text == 'Rp 402.500',
    );
    expect(amount.style?.fontWeight, FontWeight.w800);
  });

  testWidgets('copy action preserves formatted motor tariff text', (tester) async {
    const answer = 'INFORMASI TARIF NEXT CARGO\n'
        'Tujuan: Bangah, Gedangan, Sidoarjo, Jawa Timur\n'
        'Jenis kendaraan: Motor 125cc\n'
        'Tarif: Rp 402.500 per unit\n'
        'Tarif tetap per unit, tidak dihitung berdasarkan berat barang.';
    String? copied;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: ChatBubble(
          message: ChatMessage.agent(answer, showActions: true),
        ),
      ),
    ));
    await tester.tap(find.text('Salin'));
    await tester.pump();
    expect(copied, formatTypedReply(answer));
    expect(copied, contains('\nTujuan:'));
    expect(copied, contains('\nTarif: Rp 402.500 per unit\n'));
    expect(copied, contains('Tarif: Rp 402.500 per unit'));
    expect(copied, contains('tidak dihitung berdasarkan berat barang'));
  });

  testWidgets('copy and share buttons fit a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: ChatBubble(
              message: ChatMessage.agent(
                'Tarif: Rp 402.500 per unit',
                showActions: true,
              ),
            ),
          ),
        ),
      ),
    ));

    expect(tester.takeException(), isNull);
    expect(find.text('Salin'), findsOneWidget);
    expect(find.text('Bagikan'), findsOneWidget);
    expect(find.byType(Wrap), findsWidgets);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tounsibot/widgets/dashboard_widgets.dart';

Widget _wrap(Widget child) =>
    MaterialApp(home: Scaffold(body: Center(child: SizedBox(width: 220, child: child))));

void main() {
  testWidgets('StatCard affiche une valeur réelle', (tester) async {
    await tester.pumpWidget(_wrap(const StatCard(
      label: 'Conversations',
      caption: 'Nombre total de conversations',
      icon: Icons.forum_outlined,
      color: Colors.blue,
      value: 1234,
    )));
    expect(find.text(formatInt(1234)), findsOneWidget);
    expect(find.text('Données réelles'), findsOneWidget);
  });

  testWidgets('StatCard sans donnée affiche « — » et « À connecter »', (tester) async {
    await tester.pumpWidget(_wrap(const StatCard(
      label: 'Messages',
      caption: 'Nombre total de messages',
      icon: Icons.chat_outlined,
      color: Colors.green,
      value: null,
    )));
    expect(find.text('—'), findsOneWidget);
    expect(find.text('À connecter'), findsOneWidget);
  });
}

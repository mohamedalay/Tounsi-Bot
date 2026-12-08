import 'package:flutter_test/flutter_test.dart';

import 'package:tounsibot/models/intention.dart';

void main() {
  test('Intention.fromJson lit la réponse du backend', () {
    final i = Intention.fromJson({
      'id': 3,
      'code': 'PRIX',
      'nom': 'Prix',
      'description': '  ',
      'active': true,
      'motsCles': ['9adech', 'soum'],
      'reponses': ['Qolli esm el produit'],
    });
    expect(i.id, 3);
    expect(i.description, isNull); // description vide => null
    expect(i.motsCles, ['9adech', 'soum']);
    expect(i.isFallback, isFalse);
  });

  test('Intention.fromJson tolère les champs absents', () {
    final i = Intention.fromJson({'id': 1, 'code': 'HORS_SUJET', 'nom': 'Hors sujet'});
    expect(i.active, isTrue);
    expect(i.motsCles, isEmpty);
    expect(i.isFallback, isTrue);
  });

  test('IntentionInput.toJson respecte le contrat du backend', () {
    const input = IntentionInput(
      nom: 'Prix',
      description: '',
      active: true,
      motsCles: ['9adech soumha'],
      reponses: ['Qolli esm el produit'],
    );
    expect(input.toJson().keys,
        containsAll(['nom', 'description', 'active', 'motsCles', 'reponses']));
  });
}

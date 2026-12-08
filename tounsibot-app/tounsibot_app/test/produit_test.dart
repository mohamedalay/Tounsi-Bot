import 'package:flutter_test/flutter_test.dart';

import 'package:tounsibot/models/produit.dart';

void main() {
  test('formatDt suit la même règle que le chatbot', () {
    expect(formatDt(35), '35 DT');
    expect(formatDt(12.5), '12,5 DT');
    expect(formatDt(9.99), '9,99 DT');
    expect(formatDt(1250.0), '1250 DT');
  });

  test('Produit.fromJson lit la réponse du backend', () {
    final p = Produit.fromJson({
      'id': 4,
      'nom': 'Casque Bluetooth',
      'description': ' ',
      'prix': 45.0,
      'stock': 3,
      'categorie': 'Audio',
      'imageUrl': null,
      'statutStock': 'STOCK_FAIBLE',
    });
    expect(p.description, isNull);
    expect(p.prix, 45.0);
    expect(p.statut, StockStatus.stockFaible);
    expect(p.imageUrl, isNull);
  });

  test('Statut inconnu => en stock, rupture reconnue', () {
    expect(StockStatus.parse(null), StockStatus.enStock);
    expect(StockStatus.parse('RUPTURE'), StockStatus.rupture);
  });

  test('ProduitInput.toJson respecte le contrat du backend', () {
    const i = ProduitInput(
        nom: 'T-shirt', description: '', prix: 35, stock: 12, categorie: 'Mode', imageUrl: '');
    expect(i.toJson().keys,
        containsAll(['nom', 'description', 'prix', 'stock', 'categorie', 'imageUrl']));
  });
}

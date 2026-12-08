/// Statut de stock calculé par le backend (source unique de vérité).
enum StockStatus {
  enStock,
  stockFaible,
  rupture;

  static StockStatus parse(String? s) => switch (s) {
        'RUPTURE' => StockStatus.rupture,
        'STOCK_FAIBLE' => StockStatus.stockFaible,
        _ => StockStatus.enStock,
      };
}

/// Produit tel que renvoyé par GET /admin/produits.
class Produit {
  /// Doit rester identique à Produit.SEUIL_STOCK_FAIBLE du backend (affiché dans l'aide du formulaire).
  static const seuilStockFaible = 5;

  final int id;
  final String nom;
  final String? description;
  final double prix; // en DT
  final int stock;
  final String? categorie;
  final String? imageUrl;
  final StockStatus statut;

  const Produit({
    required this.id,
    required this.nom,
    required this.description,
    required this.prix,
    required this.stock,
    required this.categorie,
    required this.imageUrl,
    required this.statut,
  });

  factory Produit.fromJson(Map<String, dynamic> j) => Produit(
        id: (j['id'] as num).toInt(),
        nom: (j['nom'] as String?) ?? '',
        description: _text(j['description']),
        prix: (j['prix'] as num?)?.toDouble() ?? 0,
        stock: (j['stock'] as num?)?.toInt() ?? 0,
        categorie: _text(j['categorie']),
        imageUrl: _text(j['imageUrl']),
        statut: StockStatus.parse(j['statutStock'] as String?),
      );

  static String? _text(dynamic v) {
    final s = (v as String?)?.trim();
    return (s == null || s.isEmpty) ? null : s;
  }
}

/// Corps envoyé à POST / PUT /admin/produits.
class ProduitInput {
  final String nom;
  final String description;
  final double prix;
  final int stock;
  final String categorie;
  final String imageUrl;

  const ProduitInput({
    required this.nom,
    required this.description,
    required this.prix,
    required this.stock,
    required this.categorie,
    required this.imageUrl,
  });

  Map<String, dynamic> toJson() => {
        'nom': nom,
        'description': description,
        'prix': prix,
        'stock': stock,
        'categorie': categorie,
        'imageUrl': imageUrl,
      };
}

/// 35 -> « 35 DT » ; 12.5 -> « 12,5 DT » ; 9.99 -> « 9,99 DT » (même règle que le chatbot).
String formatDt(num v) {
  var s = v.toStringAsFixed(3);
  s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  return '${s.replaceAll('.', ',')} DT';
}

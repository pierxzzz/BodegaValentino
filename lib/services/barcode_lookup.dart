import 'dart:convert';

import 'package:http/http.dart' as http;

class LookupResult {
  LookupResult({this.name, this.imageUrl});
  final String? name;
  final String? imageUrl;
}

/// Busca un codigo de barras en Open Food Facts (API publica y gratuita).
/// Devuelve nombre e imagen si el producto existe en su base de datos.
Future<LookupResult?> lookupBarcode(String code) async {
  try {
    final uri = Uri.https('world.openfoodfacts.org', '/api/v2/product/${code.trim()}.json', {
      'fields': 'product_name,brands,image_front_small_url',
    });
    final res = await http.get(uri, headers: {'User-Agent': 'ValentinoApp/2.0'}).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) return null;
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (data['status'] != 1) return null;
    final p = data['product'] as Map<String, dynamic>;
    final name = (p['product_name'] as String?)?.trim() ?? '';
    final brand = (p['brands'] as String?)?.split(',').first.trim() ?? '';
    final full = [name, if (brand.isNotEmpty && !name.toLowerCase().contains(brand.toLowerCase())) brand].join(' · ');
    return LookupResult(
      name: full.isEmpty ? null : full,
      imageUrl: p['image_front_small_url'] as String?,
    );
  } catch (_) {
    return null;
  }
}

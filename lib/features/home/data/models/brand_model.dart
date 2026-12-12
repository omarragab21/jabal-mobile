import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/media_url.dart';
import '../../domain/entities/brand.dart';

/// [Brand] parsed from `/v1/mobile/brands`. Tolerant of the name coming as
/// `translations`, `name_ar` / `name_en` or a plain `name`.
class BrandModel extends Brand {
  const BrandModel({
    required super.id,
    required super.name,
    super.logoUrl,
    super.isFeatured,
    super.sortOrder,
  });

  factory BrandModel.fromJson(Map<String, dynamic> json, String languageCode) {
    var name = JsonReader.translated(json, 'name', languageCode);
    if (name.isEmpty) {
      name =
          JsonReader.stringOrNull(json['name_$languageCode']) ??
          JsonReader.stringOrNull(json['name_ar']) ??
          JsonReader.stringOrNull(json['name_en']) ??
          '';
    }
    return BrandModel(
      id: JsonReader.integer(json['id']),
      name: name,
      logoUrl: mediaUrl(
        JsonReader.stringOrNull(
          json['logo_url'] ?? json['logo'] ?? json['image_url'],
        ),
      ),
      isFeatured: JsonReader.boolean(json['is_featured']),
      sortOrder: JsonReader.integer(json['sort_order']),
    );
  }

  /// The visible brands of an API list: active, with an id and a name, in
  /// display order.
  static List<BrandModel> visibleList(Object? raw, String languageCode) {
    final brands = [
      for (final item in JsonReader.mapList(raw))
        if (JsonReader.boolean(item['is_active'], true))
          BrandModel.fromJson(item, languageCode),
    ].where((b) => b.id > 0 && b.name.isNotEmpty).toList();
    // stable: equal orders keep the API's order
    return [
      for (final entry
          in (brands.asMap().entries.toList()..sort((a, b) {
            final byOrder = a.value.sortOrder.compareTo(b.value.sortOrder);
            return byOrder != 0 ? byOrder : a.key.compareTo(b.key);
          })))
        entry.value,
    ];
  }
}

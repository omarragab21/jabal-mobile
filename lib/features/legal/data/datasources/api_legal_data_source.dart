import 'dart:convert';

import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/json_reader.dart';
import '../../domain/entities/legal_document.dart';
import 'legal_data_source.dart';

/// The texts the store writes in its settings:
/// `legal_pages.{terms|privacy|returns|faq}.{banner, sections[{title_ar, text_ar, ...}]}`.
class ApiLegalDataSource implements LegalDataSource {
  const ApiLegalDataSource(this._client);

  final ApiClient _client;

  @override
  Future<LegalDocument> fetch(
    LegalDocumentType type,
    String languageCode,
  ) async {
    final json = JsonReader.map(
      await _client.get(
        '/v1/mobile/settings',
        headers: {'Accept-Language': languageCode},
      ),
    );
    return parse(
      JsonReader.map(json['data'])['legal_pages'],
      type,
      languageCode,
    );
  }

  /// Throws `NotFoundException` when the store has not written the page.
  static LegalDocument parse(
    Object? setting,
    LegalDocumentType type,
    String languageCode,
  ) {
    Object? pages = setting;
    if (pages is String) {
      try {
        pages = jsonDecode(pages);
      } on FormatException {
        throw const NotFoundException();
      }
    }
    final page = JsonReader.map(JsonReader.map(pages)[type.name]);
    final other = languageCode == 'ar' ? 'en' : 'ar';
    String text(Map<String, dynamic> from, String field) =>
        JsonReader.stringOrNull(from['${field}_$languageCode']) ??
        JsonReader.string(from['${field}_$other']);

    final raw = JsonReader.mapList(page['sections']);
    final order = [for (var i = 0; i < raw.length; i++) (raw[i], i)]
      ..sort((a, b) {
        final byPosition = JsonReader.integer(
          a.$1['position'],
          a.$2,
        ).compareTo(JsonReader.integer(b.$1['position'], b.$2));
        return byPosition != 0 ? byPosition : a.$2.compareTo(b.$2);
      });
    final sections = [
      for (final (section, _) in order)
        if (text(section, 'text').isNotEmpty)
          LegalSection(
            heading: text(section, 'title'),
            body: text(section, 'text'),
          ),
    ];
    if (sections.isEmpty) throw const NotFoundException();
    return LegalDocument(
      type: type,
      // The page names itself.
      title: '',
      intro: text(JsonReader.map(page['banner']), 'text'),
      sections: sections,
    );
  }
}

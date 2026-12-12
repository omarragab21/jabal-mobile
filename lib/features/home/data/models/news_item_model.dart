import '../../../../core/utils/json_reader.dart';
import '../../domain/entities/news_item.dart';

/// [NewsItem] parsed from `GET /v1/mobile/blog-posts`. The server answers in
/// the language of the `Accept-Language` header, so a post carries one
/// `title` / `excerpt` / `formatted_body` and the app files it under that
/// language. The older website shape (`title_ar` / `title_en`, ...) still
/// parses.
class NewsItemModel extends NewsItem {
  const NewsItemModel({
    required super.id,
    super.slug,
    super.published,
    super.publishedAt,
    super.coverImage,
    super.titleAr,
    super.titleEn,
    super.excerptAr,
    super.excerptEn,
    super.contentAr,
    super.contentEn,
  });

  factory NewsItemModel.fromJson(
    Map<String, dynamic> json, [
    String languageCode = 'ar',
  ]) {
    String text(String key) => JsonReader.string(json[key]);
    final en = languageCode == 'en';
    // One-language fields of the live API, filed under the asked language.
    final title = text('title');
    final excerpt = text('excerpt');
    final body = json['formatted_body'] is String
        ? json['formatted_body'] as String
        : '';
    final day = text('published_at');
    return NewsItemModel(
      id: text('id'),
      slug: text('slug'),
      published: json['status'] != 'draft',
      publishedAt: RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(day)
          ? day.substring(0, 10)
          : '',
      coverImage: NewsItem.safeImageUrl(
        JsonReader.string(
          json['cover_image'],
          text('cover_image_url').isNotEmpty
              ? text('cover_image_url')
              : text('featured_image_url'),
        ),
      ),
      titleAr: en
          ? text('title_ar')
          : text('title_ar').isEmpty
          ? title
          : text('title_ar'),
      titleEn: en && text('title_en').isEmpty ? title : text('title_en'),
      excerptAr: en
          ? text('excerpt_ar')
          : text('excerpt_ar').isEmpty
          ? excerpt
          : text('excerpt_ar'),
      excerptEn: en && text('excerpt_en').isEmpty
          ? excerpt
          : text('excerpt_en'),
      // The body keeps its whitespace; only its presence matters here.
      contentAr: json['content_ar'] is String
          ? json['content_ar'] as String
          : en
          ? ''
          : body,
      contentEn: json['content_en'] is String
          ? json['content_en'] as String
          : en
          ? body
          : '',
    );
  }

  /// A post's content blocks, in their order, as simple HTML (headings,
  /// paragraphs and list items) the article page can show.
  static String blocksHtml(Object? raw) {
    final blocks = JsonReader.mapList(raw)
      ..sort(
        (a, b) => JsonReader.integer(
          a['sort_order'],
        ).compareTo(JsonReader.integer(b['sort_order'])),
      );
    final html = StringBuffer();
    for (final block in blocks) {
      final title = JsonReader.string(block['title']);
      final content = JsonReader.string(block['content']);
      final items = block['list_items'];
      if (title.isNotEmpty) html.write('<h3>${_escape(title)}</h3>');
      if (content.isNotEmpty) {
        html.write(
          RegExp(r'<(p|li|h[1-6]|blockquote)\b').hasMatch(content)
              ? content
              : '<p>${_escape(content)}</p>',
        );
      }
      if (items is List) {
        for (final item in items.whereType<String>()) {
          html.write('<li>${_escape(item)}</li>');
        }
      }
    }
    return html.toString();
  }

  static String _escape(String text) =>
      text.replaceAll('<', '‹').replaceAll('>', '›');

  /// `publishedPosts`: the published posts of [posts] that have an id and a
  /// slug and are not dated after [today] (`YYYY-MM-DD`), newest first.
  /// Drafts and posts dated in the future are left out.
  static List<NewsItemModel> publishedList(
    Object? posts, {
    String? today,
    String languageCode = 'ar',
  }) {
    final limit = today ?? _today();
    final list =
        [
              for (final json in JsonReader.mapList(posts))
                NewsItemModel.fromJson(json, languageCode),
            ]
            .where(
              (post) =>
                  post.id.isNotEmpty &&
                  post.slug.isNotEmpty &&
                  post.published &&
                  (post.publishedAt.isEmpty ||
                      post.publishedAt.compareTo(limit) <= 0),
            )
            .toList();
    // Stable, newest first (undated posts last).
    final indexed = list.asMap().entries.toList()
      ..sort((a, b) {
        final byDate = b.value.publishedAt.compareTo(a.value.publishedAt);
        return byDate != 0 ? byDate : a.key.compareTo(b.key);
      });
    return [for (final entry in indexed) entry.value];
  }

  static String _today() =>
      DateTime.now().toUtc().toIso8601String().substring(0, 10);
}

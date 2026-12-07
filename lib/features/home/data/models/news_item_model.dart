import '../../../../core/utils/json_reader.dart';
import '../../domain/entities/news_item.dart';

/// [NewsItem] parsed like the website's `normalizePost`
/// (`GET /v1/mobile/blogs`, docs/blog-api.md).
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

  factory NewsItemModel.fromJson(Map<String, dynamic> json) {
    String text(String key) => JsonReader.string(json[key]);
    final day = text('published_at');
    return NewsItemModel(
      id: text('id'),
      slug: text('slug'),
      published: json['status'] != 'draft',
      publishedAt: RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(day)
          ? day.substring(0, 10)
          : '',
      coverImage: NewsItem.safeImageUrl(
        JsonReader.string(json['cover_image'], text('cover_image_url')),
      ),
      titleAr: text('title_ar'),
      titleEn: text('title_en'),
      excerptAr: text('excerpt_ar'),
      excerptEn: text('excerpt_en'),
      // The body keeps its whitespace; only its presence matters here.
      contentAr: json['content_ar'] is String
          ? json['content_ar'] as String
          : '',
      contentEn: json['content_en'] is String
          ? json['content_en'] as String
          : '',
    );
  }

  /// `publishedPosts`: the published posts of [posts] that have an id and a
  /// slug and are not dated after [today] (`YYYY-MM-DD`), newest first.
  /// Drafts and posts dated in the future are left out.
  static List<NewsItemModel> publishedList(Object? posts, {String? today}) {
    final limit = today ?? _today();
    final list =
        [
              for (final json in JsonReader.mapList(posts))
                NewsItemModel.fromJson(json),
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

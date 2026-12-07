import 'package:equatable/equatable.dart';

/// One blog post (the news), as the website's `blogPost.js` models it: an
/// Arabic and an English title/excerpt/HTML body, a `YYYY-MM-DD` date and a
/// cover picture. Read it in the reader's language with [localize].
class NewsItem extends Equatable {
  const NewsItem({
    required this.id,
    this.slug = '',
    this.published = true,
    this.publishedAt = '',
    this.coverImage = '',
    this.titleAr = '',
    this.titleEn = '',
    this.excerptAr = '',
    this.excerptEn = '',
    this.contentAr = '',
    this.contentEn = '',
  });

  final String id;
  final String slug;

  /// `false` for a draft.
  final bool published;

  /// `YYYY-MM-DD`, or '' when the post has no valid date.
  final String publishedAt;

  /// An http(s) address or a site path; '' when there is no safe picture.
  final String coverImage;
  final String titleAr;
  final String titleEn;
  final String excerptAr;
  final String excerptEn;
  final String contentAr;
  final String contentEn;

  /// The post in [languageCode] ('en', anything else is Arabic). A missing
  /// language falls back to the other one; an English reader of a post with no
  /// English body gets the Arabic body, marked [LocalizedNewsItem.fallback].
  LocalizedNewsItem localize(String languageCode) {
    final en = languageCode == 'en';
    final content = en
        ? (contentEn.isNotEmpty ? contentEn : contentAr)
        : (contentAr.isNotEmpty ? contentAr : contentEn);
    final contentLang = en && contentEn.isNotEmpty
        ? 'en'
        : (!en && contentAr.isEmpty && contentEn.isNotEmpty ? 'en' : 'ar');
    String pick(String ar, String en0) => (en ? en0 : ar).isNotEmpty
        ? (en ? en0 : ar)
        : (ar.isNotEmpty ? ar : en0);
    return LocalizedNewsItem(
      post: this,
      title: pick(titleAr, titleEn),
      excerpt: pick(excerptAr, excerptEn),
      content: content,
      contentLang: contentLang,
      fallback: contentLang != (en ? 'en' : 'ar'),
      minutes: readingMinutes(content),
    );
  }

  /// The visible text of an HTML string.
  static String htmlText(String html) => html
      .replaceAll(
        RegExp(
          r'<br\s*/?>|</(p|h[1-6]|li|blockquote|figcaption|div)>',
          caseSensitive: false,
        ),
        ' ',
      )
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// Minutes to read [html] at 200 words a minute, at least 1.
  static int readingMinutes(String html) {
    final words = htmlText(html).split(' ').where((w) => w.isNotEmpty).length;
    final minutes = (words / 200).round();
    return minutes < 1 ? 1 : minutes;
  }

  /// A picture address the app may load: http(s) or a site path; else ''.
  static String safeImageUrl(String value) {
    final url = value.trim();
    return RegExp(
          r'^(https?://|/(?![/\\]))',
          caseSensitive: false,
        ).hasMatch(url)
        ? url
        : '';
  }

  /// "2026-12-02" -> "2 ديسمبر 2026" / "2 December 2026"; '' for a bad day.
  static String formatDate(String day, String languageCode) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(day);
    if (match == null) return '';
    final month = int.parse(match[2]!);
    if (month < 1 || month > 12) return '';
    final names = languageCode == 'en' ? _monthsEn : _monthsAr;
    return '${int.parse(match[3]!)} ${names[month - 1]} ${match[1]}';
  }

  static const _monthsEn = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const _monthsAr = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  @override
  List<Object?> get props => [
    id, slug, published, publishedAt, coverImage, titleAr, titleEn,
    excerptAr, excerptEn, contentAr, contentEn, //
  ];
}

/// A [NewsItem] read in one language (`localizePost` on the website).
class LocalizedNewsItem extends Equatable {
  const LocalizedNewsItem({
    required this.post,
    required this.title,
    required this.excerpt,
    required this.content,
    required this.contentLang,
    required this.fallback,
    required this.minutes,
  });

  final NewsItem post;
  final String title;
  final String excerpt;

  /// The HTML body.
  final String content;

  /// The language the body is really in: 'ar' or 'en'.
  final String contentLang;

  /// The body is not in the reader's language.
  final bool fallback;
  final int minutes;

  @override
  List<Object?> get props => [
    post, title, excerpt, content, contentLang, fallback, minutes, //
  ];
}

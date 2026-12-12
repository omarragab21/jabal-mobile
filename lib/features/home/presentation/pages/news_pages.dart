import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/app_sub_page.dart';
import '../../domain/entities/news_item.dart';

/// "الأخبار والفعاليات": the blog posts, newest first. The server already
/// answered in the app's language.
class NewsListPage extends StatelessWidget {
  const NewsListPage({super.key, required this.items, this.loadBlocks});

  final List<NewsItem> items;

  /// Reads a post's content blocks as HTML.
  final Future<String> Function(String id)? loadBlocks;

  @override
  Widget build(BuildContext context) {
    final code = context.locale.languageCode;
    return AppSubPage(
      title: 'home.news_title'.tr(context: context),
      body: ListView.separated(
        padding: EdgeInsets.all(16.r),
        itemCount: items.length,
        separatorBuilder: (_, _) => SizedBox(height: 16.h),
        itemBuilder: (context, index) {
          final post = items[index];
          final shown = post.localize(code);
          return InkWell(
            key: ValueKey('news-${post.id}'),
            borderRadius: BorderRadius.circular(16.r),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    NewsArticlePage(post: post, loadBlocks: loadBlocks),
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: AppColors.neutral200),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (post.coverImage.isNotEmpty)
                    AspectRatio(
                      aspectRatio: 16 / 9,
                      child: AppNetworkImage(url: post.coverImage),
                    ),
                  Padding(
                    padding: EdgeInsets.all(12.r),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          NewsItem.formatDate(post.publishedAt, code),
                          style: AppTextStyles.textSmRegular.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(shown.title, style: AppTextStyles.textMdBold),
                        if (shown.excerpt.isNotEmpty) ...[
                          SizedBox(height: 4.h),
                          Text(
                            shown.excerpt,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.textSmRegular.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// One post: cover, date, title and the body (headings, paragraphs, lists).
class NewsArticlePage extends StatefulWidget {
  const NewsArticlePage({super.key, required this.post, this.loadBlocks});

  final NewsItem post;
  final Future<String> Function(String id)? loadBlocks;

  /// The visible blocks of an HTML [html] body: `(isHeading, text)`.
  static List<(bool, String)> blocks(String html) => [
    for (final match in RegExp(
      r'<(h[1-6]|p|li|blockquote)\b[^>]*>(.*?)</\1>',
      caseSensitive: false,
      dotAll: true,
    ).allMatches(html))
      if (NewsItem.htmlText(match[2]!).isNotEmpty)
        (
          match[1]!.toLowerCase().startsWith('h'),
          (match[1]!.toLowerCase() == 'li' ? '• ' : '') +
              NewsItem.htmlText(match[2]!),
        ),
  ];

  @override
  State<NewsArticlePage> createState() => _NewsArticlePageState();
}

class _NewsArticlePageState extends State<NewsArticlePage> {
  /// The blocks follow the body once they arrive.
  late final Future<String>? _extra = widget.loadBlocks?.call(widget.post.id);

  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
    future: _extra,
    builder: (context, snapshot) => _article(context, snapshot.data ?? ''),
  );

  Widget _article(BuildContext context, String extra) {
    final post = widget.post;
    final code = context.locale.languageCode;
    final shown = post.localize(code);
    final parts = NewsArticlePage.blocks(shown.content + extra);
    return AppSubPage(
      title: 'home.news_title'.tr(context: context),
      body: ListView(
        padding: EdgeInsets.all(16.r),
        children: [
          if (post.coverImage.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(16.r),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: AppNetworkImage(url: post.coverImage),
              ),
            ),
          SizedBox(height: 16.h),
          Text(shown.title, style: AppTextStyles.textLgBold),
          SizedBox(height: 4.h),
          Text(
            [
              NewsItem.formatDate(post.publishedAt, code),
              'home.news_minutes'.tr(
                context: context,
                args: ['${shown.minutes}'],
              ),
            ].where((part) => part.isNotEmpty).join(' · '),
            style: AppTextStyles.textSmRegular.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          SizedBox(height: 16.h),
          for (final (heading, text) in parts) ...[
            Text(
              text,
              style: heading
                  ? AppTextStyles.textMdBold
                  : AppTextStyles.textMdRegular,
            ),
            SizedBox(height: 12.h),
          ],
        ],
      ),
    );
  }
}

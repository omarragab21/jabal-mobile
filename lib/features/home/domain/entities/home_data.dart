import 'package:equatable/equatable.dart';

import '../../../../core/appearance/store_content.dart';
import 'brand.dart';
import 'home_banner.dart';
import 'home_section.dart';
import 'news_item.dart';
import 'offer.dart';
import 'product.dart';
import 'product_category.dart';

/// Everything the home page shows, in one immutable snapshot.
class HomeData extends Equatable {
  const HomeData({
    this.news = const [],
    this.newsLines = const [],
    this.offers = const [],
    this.banners = const [],
    this.categories = const [],
    this.sections = const [],
    this.brands = const [],
    this.products = const [],
  });

  final List<NewsItem> news;

  /// The news bar module's lines; empty means the bar shows the blog posts.
  final List<String> newsLines;
  final List<Offer> offers;
  final List<HomeBanner> banners;
  final List<ProductCategory> categories;
  final List<HomeSection> sections;
  final List<Brand> brands;

  /// Every active product, in the order of the catalogue.
  final List<Product> products;

  /// Groups [products] under their category (a product of a sub-category
  /// belongs to its parent too), keeping the order of [categories] and
  /// dropping categories without products.
  static List<HomeSection> sectionsOf(
    List<ProductCategory> categories,
    List<Product> products,
  ) => [
    for (final category in categories)
      if (products.any((p) => category.allIds.contains(p.categoryId)))
        HomeSection(
          category: category,
          products: [
            for (final p in products)
              if (category.allIds.contains(p.categoryId)) p,
          ],
        ),
  ];

  /// The rows the dashboard set (Mobile settings > Homepage), each under its
  /// own title; a list without products is left out. New arrivals are the
  /// products added last (the highest ids).
  List<HomeSection> listsOf(
    List<HomeList> lists, {
    required String languageCode,
    required String Function(String source) defaultTitle,
  }) {
    final rows = <HomeSection>[];
    for (final list in lists) {
      ProductCategory? category;
      final Iterable<Product> items;
      switch (list.source) {
        case 'featured':
          items = products.where((p) => p.isFeatured);
        case 'new_arrivals':
          items = [...products]..sort((a, b) => b.id.compareTo(a.id));
        default:
          final id = list.categoryId!;
          category = categories
              .where((c) => c.id == id || c.allIds.contains(id))
              .firstOrNull;
          final ids = category != null && category.id == id
              ? category.allIds
              : [id];
          items = products.where((p) => ids.contains(p.categoryId));
      }
      final shown = items.take(list.limit).toList();
      if (shown.isEmpty) continue;
      final title = list.title.of(languageCode);
      rows.add(
        HomeSection(
          category: category,
          products: shown,
          title: title.isNotEmpty
              ? title
              : category?.name ?? defaultTitle(list.source),
        ),
      );
    }
    return rows;
  }

  @override
  List<Object?> get props => [
    news,
    newsLines,
    offers,
    banners,
    categories,
    sections,
    brands,
    products,
  ];
}

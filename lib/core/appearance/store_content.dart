import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/painting.dart';

import '../utils/json_reader.dart';

/// Texts by language code; [of] falls back to the other language.
class Bilingual extends Equatable {
  const Bilingual([this.ar = '', this.en = '']);

  final String ar;
  final String en;

  factory Bilingual.read(Map<String, dynamic> json, String key) => Bilingual(
    JsonReader.string(json['${key}_ar']),
    JsonReader.string(json['${key}_en']),
  );

  bool get isEmpty => ar.isEmpty && en.isEmpty;

  String of(String languageCode) {
    final own = languageCode == 'ar' ? ar : en;
    return own.isNotEmpty ? own : (languageCode == 'ar' ? en : ar);
  }

  @override
  List<Object?> get props => [ar, en];
}

/// One product list of the home screen.
class HomeList extends Equatable {
  const HomeList({
    required this.source,
    required this.title,
    this.categoryId,
    this.limit = 4,
  });

  /// `featured`, `new_arrivals` or `category`.
  final String source;
  final Bilingual title;
  final int? categoryId;
  final int limit;

  @override
  List<Object?> get props => [source, title, categoryId, limit];
}

/// The product data a tab of the product screen shows.
enum ProductTabSource { overview, features, specs, installation, shipping }

class ProductTab extends Equatable {
  const ProductTab(this.source, [this.title = const Bilingual()]);

  final ProductTabSource source;

  /// Empty: the app's own name for the tab.
  final Bilingual title;

  @override
  List<Object?> get props => [source, title];
}

class AboutSection extends Equatable {
  const AboutSection({required this.title, required this.body, this.imageUrl});

  final Bilingual title;
  final Bilingual body;
  final String? imageUrl;

  @override
  List<Object?> get props => [title, body, imageUrl];
}

/// The store's content the dashboard controls beside the splash and loaders:
/// the app's name and logo, its colour, the home lists, the product screen's
/// tabs and the About screen.
class StoreContent extends Equatable {
  const StoreContent({
    this.appName = const Bilingual(),
    this.appDescription = const Bilingual(),
    this.primaryColor,
    this.logoUrl,
    this.homeLists = const [],
    this.categoriesTitle = const Bilingual(),
    this.offersTitle = const Bilingual(),
    this.productTabs = defaultTabs,
    this.aboutHeroUrl,
    this.aboutSections = const [],
    this.address = const Bilingual(),
    this.workingHours = const Bilingual(),
    this.fridayHours = const Bilingual(),
  });

  static const List<ProductTab> defaultTabs = [
    ProductTab(ProductTabSource.overview),
    ProductTab(ProductTabSource.features),
    ProductTab(ProductTabSource.specs),
    ProductTab(ProductTabSource.installation),
    ProductTab(ProductTabSource.shipping),
  ];

  /// The settings keys read here (after the app's own values were laid over
  /// the website's).
  static const List<String> keys = [
    'site_name_ar',
    'site_name_en',
    'site_description_ar',
    'site_description_en',
    'primary_color',
    'logo',
    'mobile_home_product_sections',
    'mobile_home_section_category_title_ar',
    'mobile_home_section_category_title_en',
    'home_section_offers_title_ar',
    'home_section_offers_title_en',
    'product_tabs',
    'about_hero_image',
    'about_title_ar',
    'about_title_en',
    'about_content_ar',
    'about_content_en',
    'about_image_1',
    'about_section_2_title_ar',
    'about_section_2_title_en',
    'about_section_2_content_ar',
    'about_section_2_content_en',
    'about_image_2',
    'about_section_3_title_ar',
    'about_section_3_title_en',
    'about_section_3_content_ar',
    'about_section_3_content_en',
    'about_image_3',
    'address_ar',
    'address_en',
    'working_hours_ar',
    'working_hours_en',
    'friday_hours_ar',
    'friday_hours_en',
  ];

  final Bilingual appName;
  final Bilingual appDescription;
  final Color? primaryColor;
  final String? logoUrl;

  /// Empty: the app's own lists, one per category.
  final List<HomeList> homeLists;
  final Bilingual categoriesTitle;
  final Bilingual offersTitle;

  final List<ProductTab> productTabs;
  final String? aboutHeroUrl;
  final List<AboutSection> aboutSections;
  final Bilingual address;
  final Bilingual workingHours;
  final Bilingual fridayHours;

  factory StoreContent.fromSettings(
    Map<String, dynamic> json, {
    Color? Function(Object?)? parseColor,
  }) {
    final tabs = _tabs(json['product_tabs']);
    return StoreContent(
      appName: Bilingual.read(json, 'site_name'),
      appDescription: Bilingual.read(json, 'site_description'),
      primaryColor: parseColor?.call(json['primary_color']),
      logoUrl: _web(json['logo']),
      homeLists: _homeLists(json['mobile_home_product_sections']),
      categoriesTitle: Bilingual.read(
        json,
        'mobile_home_section_category_title',
      ),
      offersTitle: Bilingual.read(json, 'home_section_offers_title'),
      productTabs: tabs ?? defaultTabs,
      aboutHeroUrl: _web(json['about_hero_image']),
      aboutSections: [
        for (final (title, content, image) in const [
          ('about_title', 'about_content', 'about_image_1'),
          ('about_section_2_title', 'about_section_2_content', 'about_image_2'),
          ('about_section_3_title', 'about_section_3_content', 'about_image_3'),
        ])
          if ((Bilingual.read(json, title), Bilingual.read(json, content))
              case (final heading, final body)
              when !heading.isEmpty || !body.isEmpty)
            AboutSection(
              title: heading,
              body: body,
              imageUrl: _web(json[image]),
            ),
      ],
      address: Bilingual.read(json, 'address'),
      workingHours: Bilingual.read(json, 'working_hours'),
      fridayHours: Bilingual.read(json, 'friday_hours'),
    );
  }

  /// A JSON list, whether the server sends it decoded or as text.
  static List<Map<String, dynamic>> _list(Object? value) {
    if (value is String) {
      try {
        return JsonReader.mapList(jsonDecode(value));
      } on FormatException {
        return const [];
      }
    }
    return JsonReader.mapList(value);
  }

  static bool _isOn(Map<String, dynamic> item) =>
      JsonReader.boolean(item['is_active'], true);

  static List<HomeList> _homeLists(Object? value) => [
    for (final item in _list(value))
      if (_isOn(item))
        if (JsonReader.string(item['source']) case final source
            when source == 'featured' ||
                source == 'new_arrivals' ||
                (source == 'category' &&
                    JsonReader.integer(item['category_id']) > 0))
          HomeList(
            source: source,
            title: Bilingual.read(item, 'title'),
            categoryId: source == 'category'
                ? JsonReader.integer(item['category_id'])
                : null,
            limit: JsonReader.integer(item['limit'], 4).clamp(1, 24),
          ),
  ];

  /// The saved tabs in order; null when none were ever saved. An unknown or
  /// repeated source is dropped.
  static List<ProductTab>? _tabs(Object? value) {
    final items = _list(value);
    if (items.isEmpty) return null;
    final seen = <ProductTabSource>{};
    final tabs = <ProductTab>[];
    for (final item in items) {
      final name = JsonReader.string(item['source']);
      for (final source in ProductTabSource.values) {
        if (source.name == name && seen.add(source)) {
          tabs.add(ProductTab(source, Bilingual.read(item, 'title')));
        }
      }
    }
    return tabs.isEmpty ? null : tabs;
  }

  static String? _web(Object? value) {
    final text = JsonReader.string(value);
    final uri = Uri.tryParse(text);
    if (uri == null || !uri.hasAuthority) return null;
    return uri.isScheme('https') || uri.isScheme('http') ? text : null;
  }

  @override
  List<Object?> get props => [
    appName,
    appDescription,
    primaryColor,
    logoUrl,
    homeLists,
    categoriesTitle,
    offersTitle,
    productTabs,
    aboutHeroUrl,
    aboutSections,
    address,
    workingHours,
    fridayHours,
  ];
}

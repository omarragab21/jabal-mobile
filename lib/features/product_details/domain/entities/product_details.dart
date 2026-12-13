import 'package:equatable/equatable.dart';

import '../../../home/domain/entities/product.dart';
import 'product_variant.dart';
import 'variant_picker.dart';

/// One picture of the product's gallery and the version it belongs to.
class GalleryImage extends Equatable {
  const GalleryImage({required this.url, required this.variantId});

  final String url;
  final int variantId;

  @override
  List<Object?> get props => [url, variantId];
}

/// A product as its own page shows it: every picture, the description and how
/// many people are looking at it. Texts are already in the language the data
/// was requested in.
class ProductDetails extends Equatable {
  const ProductDetails({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.categoryName,
    required this.price,
    required this.finalPrice,
    required this.description,
    this.images = const [],
    this.viewersNow = 0,
    this.stock = 0,
    this.isActive = true,
    this.variants = const [],
    this.brandName,
    this.brandLogoUrl,
    this.rating = 0,
    this.reviewsCount = 0,
    this.offerName,
    this.features = const [],
    this.usage = const [],
    this.shippingNotes = const [],
    this.attributes = const [],
  }) : assert(price >= 0 && finalPrice >= 0);

  final int id;
  final String name;
  final int categoryId;
  final String categoryName;

  /// List price before any discount.
  final double price;

  /// What the customer pays for one.
  final double finalPrice;
  final String description;

  /// Picture addresses, the main one first.
  final List<String> images;

  /// People looking at this product right now.
  final int viewersNow;
  final int stock;
  final bool isActive;

  /// Every version of this product, this one included. Empty or one entry when
  /// there is nothing to choose.
  final List<ProductVariant> variants;

  /// Null when the product has no brand.
  final String? brandName;
  final String? brandLogoUrl;

  /// The average of [reviewsCount] reviews, 0..5.
  final double rating;
  final int reviewsCount;

  /// The offer the product is part of, if any.
  final String? offerName;

  /// The store's notes, one line each: the main points, how to use it, and
  /// delivery and returns.
  final List<String> features;
  final List<String> usage;
  final List<String> shippingNotes;

  /// The options of the product shown (flavour, size, ...).
  final List<ProductAttribute> attributes;

  /// Every picture of every version, one after the other (a picture shared by
  /// several versions appears once, under the first). Without versions'
  /// pictures it is just [images].
  List<GalleryImage> get gallery {
    final seen = <String>{};
    final all = <GalleryImage>[];
    for (final v in variants) {
      for (final url in v.images) {
        if (seen.add(url)) all.add(GalleryImage(url: url, variantId: v.id));
      }
    }
    if (all.isEmpty) {
      return [for (final url in images) GalleryImage(url: url, variantId: id)];
    }
    // The shown pictures that no version lists still belong to this one.
    for (final url in images) {
      if (seen.add(url)) all.add(GalleryImage(url: url, variantId: id));
    }
    return all;
  }

  /// Where the first picture of version [variantId] sits in [gallery]; 0 when
  /// it has none.
  int galleryIndexOf(int variantId) {
    final i = gallery.indexWhere((g) => g.variantId == variantId);
    return i < 0 ? 0 : i;
  }

  ProductVariant? get selectedVariant {
    for (final v in variants) {
      if (v.id == id) return v;
    }
    return null;
  }

  /// The option groups to show; empty when there is nothing to choose.
  List<VariantGroup> get variantChoices {
    final current = selectedVariant;
    return current == null ? const [] : variantGroups(variants, current);
  }

  /// The same product as its version [v]: id, price, stock and pictures are
  /// the version's. A version without pictures keeps the ones shown.
  ProductDetails withVariant(ProductVariant v) => ProductDetails(
    id: v.id,
    name: name,
    categoryId: categoryId,
    categoryName: categoryName,
    price: v.price,
    finalPrice: v.finalPrice,
    description: description,
    images: v.images.isEmpty ? images : v.images,
    viewersNow: viewersNow,
    stock: v.stock,
    isActive: v.isActive,
    variants: variants,
    brandName: brandName,
    brandLogoUrl: brandLogoUrl,
    rating: rating,
    reviewsCount: reviewsCount,
    offerName: offerName,
    features: features,
    usage: usage,
    shippingNotes: shippingNotes,
    attributes: v.options.isEmpty ? attributes : v.options,
  );

  bool get hasDiscount => finalPrice < price;

  /// The crossed-out price; null when there is no discount.
  double? get oldPrice => hasDiscount ? price : null;

  /// Whole percent saved (15 for 15%), 0 without a discount.
  int get discountPercent =>
      hasDiscount ? ((price - finalPrice) / price * 100).round() : 0;

  bool get inStock => isActive && stock > 0;

  /// The most that can be ordered at once.
  int get maxQuantity => inStock ? stock : 0;

  @override
  List<Object?> get props => [
    id,
    name,
    categoryId,
    categoryName,
    price,
    finalPrice,
    description,
    images,
    viewersNow,
    stock,
    isActive,
    variants,
    brandName,
    brandLogoUrl,
    rating,
    reviewsCount,
    offerName,
    features,
    usage,
    shippingNotes,
    attributes,
  ];
}

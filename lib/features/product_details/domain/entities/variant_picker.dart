import 'package:equatable/equatable.dart';

import '../../../home/domain/entities/product.dart';
import 'product_variant.dart';

/// One choice inside a group. [value] is null for "the version without this
/// option" (some versions have a colour, the basic one does not).
class VariantChoice extends Equatable {
  const VariantChoice({
    required this.value,
    required this.target,
    required this.selected,
  });

  final ProductAttributeValue? value;

  /// The version the customer gets by tapping this choice.
  final ProductVariant target;
  final bool selected;

  @override
  List<Object?> get props => [value, target, selected];
}

class VariantGroup extends Equatable {
  const VariantGroup({required this.name, required this.choices});

  final String name;
  final List<VariantChoice> choices;

  bool get isColor => choices.any((c) => c.value?.isColor ?? false);

  VariantChoice get selected => choices.firstWhere((c) => c.selected);

  @override
  List<Object?> get props => [name, choices];
}

/// Turns the flat list of versions into the option groups the page shows, with
/// [current] selected.
List<VariantGroup> variantGroups(
  List<ProductVariant> variants,
  ProductVariant current,
) {
  final onSale = [
    for (final v in variants)
      if (v.isActive || v.id == current.id) v,
  ];
  if (onSale.length < 2) return const [];

  // The group most versions have comes first (size before an extra colour);
  // ties keep the server's order.
  final count = <String, int>{};
  for (final v in onSale) {
    for (final option in v.options) {
      if (option.values.isNotEmpty) {
        count[option.name] = (count[option.name] ?? 0) + 1;
      }
    }
  }
  final seen = count.keys.toList();
  final names = [...seen]
    ..sort((a, b) {
      final byCount = count[b]!.compareTo(count[a]!);
      return byCount != 0 ? byCount : seen.indexOf(a) - seen.indexOf(b);
    });

  int idOf(ProductVariant v, String group) => v.valueOf(group)?.id ?? 0;

  /// The best version holding [valueId]: closest to the current choice, then
  /// one that can be bought, then the main one, then the cheapest.
  ProductVariant best(List<ProductVariant> candidates, String group) {
    int shared(ProductVariant v) =>
        names.where((n) => n != group && idOf(v, n) == idOf(current, n)).length;
    int flag(bool value) => value ? 0 : 1;
    return ([...candidates]..sort((a, b) {
          for (final difference in [
            shared(b) - shared(a),
            flag(a.inStock) - flag(b.inStock),
            flag(a.isMain) - flag(b.isMain),
            a.finalPrice.compareTo(b.finalPrice),
            a.id - b.id,
          ]) {
            if (difference != 0) return difference;
          }
          return 0;
        }))
        .first;
  }

  final groups = <VariantGroup>[];
  for (final name in names) {
    final byValue = <int, List<ProductVariant>>{};
    for (final v in onSale) {
      (byValue[idOf(v, name)] ??= []).add(v);
    }
    if (byValue.length < 2) continue;
    double cheapest(int id) =>
        byValue[id]!.map((v) => v.finalPrice).reduce((a, b) => a < b ? a : b);
    // "Without" first, then from the cheapest up (30 ml before 500 ml).
    final ids = byValue.keys.toList()
      ..sort((a, b) {
        if (a == 0 || b == 0) return a == 0 ? -1 : 1;
        final byPrice = cheapest(a).compareTo(cheapest(b));
        return byPrice != 0 ? byPrice : a - b;
      });
    groups.add(
      VariantGroup(
        name: name,
        choices: [
          for (final id in ids)
            () {
              final selected = idOf(current, name) == id;
              final target = selected ? current : best(byValue[id]!, name);
              return VariantChoice(
                value: target.valueOf(name),
                target: target,
                selected: selected,
              );
            }(),
        ],
      ),
    );
  }
  return groups;
}

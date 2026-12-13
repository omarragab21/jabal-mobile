import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../domain/entities/jordan_places.dart';
import '../cubit/delivery_location_cubit.dart';
import '../cubit/delivery_location_state.dart';
import 'delivery_address_bar.dart';
import 'hint_tooltip.dart';

/// Top of the home page: the delivery address line, with [below] (the
/// search field) under it. While no place is chosen, or the chosen one is
/// not saved, a hint bubble hangs from the address line, between it and
/// [below]: it pushes the search field down instead of covering it.
class DeliveryHeader extends StatelessWidget {
  const DeliveryHeader({super.key, required this.below, required this.onTap});

  final Widget below;

  /// The address line was tapped: open the delivery sheet.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    String t(String key) => 'address.$key'.tr(context: context);
    return BlocBuilder<DeliveryLocationCubit, DeliveryLocationState>(
      builder: (context, state) {
        final selection = state.selection;
        final hint = state.hint;
        final place = selection == null
            ? null
            : selection.isSaved
            // A saved address's city, in the app's language.
            ? JordanPlaces.label(selection.label, context.locale.languageCode)
            : t('unsaved_location');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DeliveryAddressBar(
              prefix: t('deliver_to'),
              question: t('where_to_deliver'),
              place: place,
              onTap: onTap,
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              alignment: AlignmentDirectional.topStart,
              child: hint == null
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: EdgeInsets.only(top: 2.h),
                      child: HintTooltip(
                        key: ValueKey(hint),
                        arrowInset: 12,
                        text: t(
                          hint == DeliveryHint.chooseAddress
                              ? 'hint_choose_address'
                              : 'hint_unsaved_location',
                        ),
                        onTap: context
                            .read<DeliveryLocationCubit>()
                            .dismissHint,
                      ),
                    ),
            ),
            SizedBox(height: 8.h),
            below,
          ],
        );
      },
    );
  }
}

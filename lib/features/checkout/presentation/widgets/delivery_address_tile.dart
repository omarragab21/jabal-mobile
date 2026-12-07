import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../address/domain/entities/address.dart';
import '../../../address/domain/entities/delivery_location.dart';
import '../../../address/presentation/widgets/address_icon.dart';

/// Where the order goes: the recipient, the address and the phone, as the
/// website's address card shows them; the whole row opens the address
/// chooser. With no address chosen it asks for one.
class DeliveryAddressTile extends StatelessWidget {
  const DeliveryAddressTile({
    super.key,
    required this.location,
    this.address,
    required this.onTap,
  });

  final DeliveryLocation? location;

  /// The saved address [location] is, when it is one.
  final Address? address;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final place = location;
    final saved = address;
    // The phone is isolated left-to-right so "+962..." keeps its plus sign
    // in front inside Arabic text.
    final phone = saved == null || saved.phone.isEmpty
        ? null
        : '\u2066${saved.phone}\u2069';
    final title = saved != null && saved.name.isNotEmpty
        ? saved.name
        : place?.label;
    final details = place == null
        ? null
        : [place.details, ?phone].where((p) => p.isNotEmpty).join(' - ');
    return InkWell(
      key: const ValueKey('checkout-address'),
      onTap: onTap,
      child: Row(
        children: [
          const AddressIcon(),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title ?? 'checkout.choose_address'.tr(context: context),
                  style: AppTextStyles.textMdRegular.copyWith(
                    color: AppColors.textDefault,
                  ),
                ),
                if (details != null)
                  Text(
                    details,
                    style: AppTextStyles.textSmRegular.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          // Points to the end edge: left in Arabic (Material mirrors it).
          Icon(Icons.chevron_right, size: 24.r, color: AppColors.textDefault),
        ],
      ),
    );
  }
}

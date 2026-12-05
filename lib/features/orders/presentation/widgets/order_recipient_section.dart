import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'order_info_rows.dart';

/// Where the order goes, with the customer's notes.
class OrderRecipientContent extends StatelessWidget {
  const OrderRecipientContent({super.key, required this.address, this.notes});

  final String address;
  final String? notes;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LabeledValue(
          label: 'orders.recipient.address'.tr(context: context),
          value: address,
        ),
        if (notes != null) ...[
          const InfoDivider(),
          LabeledValue(
            label: 'orders.recipient.notes'.tr(context: context),
            value: notes!,
          ),
        ],
      ],
    );
  }
}

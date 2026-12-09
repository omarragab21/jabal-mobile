import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_sub_page.dart';
import '../../domain/entities/order.dart';
import '../cubit/order_details_cubit.dart';
import '../widgets/order_payment_section.dart';
import '../widgets/order_products_section.dart';
import '../widgets/order_recipient_section.dart';
import '../widgets/order_status_banner.dart';
import '../widgets/order_timeline_section.dart';
import '../widgets/section_card.dart';
import '../../../../core/widgets/shimmer.dart';

/// One order: its status, products, address, payment and journey.
class OrderDetailsPage extends StatelessWidget {
  const OrderDetailsPage({super.key, required this.onHelp});

  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OrderDetailsCubit>();
    return BlocBuilder<OrderDetailsCubit, OrderDetailsState>(
      builder: (context, state) {
        final order = state.order;
        return AppSubPage(
          title: 'orders.details_title'.tr(context: context),
          backgroundColor: AppColors.backgroundBody,
          trailing: _HelpButton(onTap: onHelp),
          body: switch (state.status) {
            OrderDetailsStatus.loading => const SkeletonList(
              rows: 4,
              thumbnail: 0,
              lines: 4,
              card: true,
            ),
            OrderDetailsStatus.failed => Center(
              child: TextButton(
                onPressed: cubit.load,
                child: Text('home.retry'.tr(context: context)),
              ),
            ),
            OrderDetailsStatus.ready => RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () => cubit.load(silent: true),
              child: _Content(
                order: order!,
                state: state,
                onToggle: cubit.toggle,
              ),
            ),
          },
        );
      },
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.order,
    required this.state,
    required this.onToggle,
  });

  final Order order;
  final OrderDetailsState state;
  final void Function(OrderSection section) onToggle;

  @override
  Widget build(BuildContext context) {
    String t(String key) => 'orders.$key'.tr(context: context);
    Widget section(OrderSection s, String title, Widget child) => SectionCard(
      title: title,
      open: state.isOpen(s),
      onToggle: () => onToggle(s),
      child: child,
    );
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.all(16.r),
      children: [
        OrderStatusBanner(order: order),
        SizedBox(height: 16.h),
        section(
          OrderSection.timeline,
          t('timeline.title'),
          OrderTimelineContent(steps: order.timeline),
        ),
        if (order.status.isCancelled) ...[
          SizedBox(height: 16.h),
          _CancelReasonCard(reason: order.cancelReason),
        ],
        SizedBox(height: 16.h),
        section(
          OrderSection.products,
          t('products'),
          OrderProductsList(items: order.items),
        ),
        SizedBox(height: 16.h),
        section(
          OrderSection.summary,
          t('summary.title'),
          OrderSummaryContent(order: order),
        ),
        SizedBox(height: 16.h),
        section(
          OrderSection.recipient,
          t('recipient.title'),
          OrderRecipientContent(address: order.address, notes: order.notes),
        ),
        SizedBox(height: 16.h),
        section(
          OrderSection.payment,
          t('payment.title'),
          OrderPaymentContent(order: order),
        ),
        SizedBox(height: 16.h),
      ],
    );
  }
}

/// Why a cancelled order was cancelled, on the website's red card.
class _CancelReasonCard extends StatelessWidget {
  const _CancelReasonCard({required this.reason});

  final String? reason;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        border: Border.all(color: const Color(0xFFFECACA)),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'orders.cancellation_reason'.tr(context: context),
            style: AppTextStyles.textMdBold.copyWith(
              color: const Color(0xFFB91C1C),
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            reason ?? 'orders.cancellation_reason_empty'.tr(context: context),
            style: AppTextStyles.textSmRegular.copyWith(
              color: reason == null
                  ? const Color(0xFF9CA3AF)
                  : const Color(0xFF7F1D1D),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Help" outlined button with a headset, at the end of the header.
class _HelpButton extends StatelessWidget {
  const _HelpButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textDefault,
        side: const BorderSide(color: AppColors.border),
        padding: EdgeInsets.symmetric(horizontal: 10.w),
        minimumSize: Size(0, 32.h),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4.r)),
        textStyle: AppTextStyles.textSmRegular,
      ),
      icon: SvgPicture.asset(
        'assets/icons/account/support.svg',
        width: 18.w,
        height: 18.w,
        colorFilter: const ColorFilter.mode(
          AppColors.textDefault,
          BlendMode.srcIn,
        ),
      ),
      label: Text('orders.help'.tr(context: context)),
    );
  }
}

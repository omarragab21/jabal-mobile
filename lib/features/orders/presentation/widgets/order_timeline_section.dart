import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/order.dart';
import '../formatters/orders_formatters.dart';

const _done = Color(0xFF10B981);
const _active = Color(0xFFF59E1F);
const _pendingBorder = Color(0xFFE2E8F0);
const _pendingIcon = Color(0xFFCBD5E1);
const _muted = Color(0xFF64748B);

/// The order's six-step journey, as on the website: a circle per step, joined
/// by a solid line once passed and a dashed one while still ahead.
class OrderTimelineContent extends StatelessWidget {
  const OrderTimelineContent({super.key, required this.steps});

  final List<OrderTimelineStep> steps;

  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          _StepRow(
            step: steps[i],
            nextPending:
                i + 1 < steps.length &&
                steps[i + 1].state == TimelineStepState.pending,
            last: i == steps.length - 1,
            label: 'orders.timeline.${_key(steps[i].kind)}'.tr(
              context: context,
            ),
            time: switch ((steps[i].state, steps[i].time)) {
              (TimelineStepState.pending, _) ||
              (_, null) => 'orders.timeline.not_started'.tr(context: context),
              (_, final time?) => OrdersFormatters.longDate(time, lang),
            },
            note:
                steps[i].kind == TimelineStepKind.inTransit &&
                    steps[i].state == TimelineStepState.active
                ? 'orders.timeline.transit_note'.tr(context: context)
                : null,
          ),
      ],
    );
  }

  static String _key(TimelineStepKind kind) => switch (kind) {
    TimelineStepKind.received => 'received',
    TimelineStepKind.confirmed => 'confirmed',
    TimelineStepKind.processing => 'processing',
    TimelineStepKind.shipped => 'shipped',
    TimelineStepKind.inTransit => 'in_transit',
    TimelineStepKind.delivered => 'delivered',
  };
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.step,
    required this.nextPending,
    required this.last,
    required this.label,
    required this.time,
    required this.note,
  });

  final OrderTimelineStep step;
  final bool nextPending;
  final bool last;
  final String label;
  final String time;
  final String? note;

  static IconData _icon(TimelineStepKind kind) => switch (kind) {
    TimelineStepKind.received => Icons.inbox_outlined,
    TimelineStepKind.confirmed => Icons.assignment_turned_in_outlined,
    TimelineStepKind.processing => Icons.unarchive_outlined,
    TimelineStepKind.shipped => Icons.inventory_2_outlined,
    TimelineStepKind.inTransit => Icons.local_shipping_outlined,
    TimelineStepKind.delivered => Icons.home_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final pending = step.state == TimelineStepState.pending;
    final active = step.state == TimelineStepState.active;
    final size = (active ? 40 : 32).r;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 40.r,
            child: Column(
              children: [
                Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: pending
                        ? Colors.transparent
                        : active
                        ? _active
                        : _done,
                    border: pending
                        ? Border.all(color: _pendingBorder, width: 2)
                        : null,
                    boxShadow: active
                        ? [
                            BoxShadow(
                              color: const Color(0x40FF964F),
                              blurRadius: 8.r,
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    pending ? _icon(step.kind) : Icons.check,
                    size: (active ? 18 : 16).r,
                    color: pending ? _pendingIcon : AppColors.white,
                  ),
                ),
                if (!last)
                  Expanded(
                    child: CustomPaint(
                      size: Size(2.w, double.infinity),
                      painter: _ConnectorPainter(dashed: nextPending),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                top: active ? 6.h : 2.h,
                bottom: last ? 0 : 16.h,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTextStyles.textMdRegular.copyWith(
                      color: pending ? _muted : AppColors.textDefault,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    time,
                    style: AppTextStyles.textSmRegular.copyWith(color: _muted),
                  ),
                  if (note != null)
                    Text(
                      note!,
                      style: AppTextStyles.textSmRegular.copyWith(
                        color: _muted,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConnectorPainter extends CustomPainter {
  const _ConnectorPainter({required this.dashed});

  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = dashed ? _pendingIcon : Colors.black
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final x = size.width / 2;
    if (!dashed) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      return;
    }
    for (var y = 0.0; y < size.height; y += 8) {
      canvas.drawLine(
        Offset(x, y),
        Offset(x, (y + 4).clamp(0, size.height)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ConnectorPainter old) => old.dashed != dashed;
}

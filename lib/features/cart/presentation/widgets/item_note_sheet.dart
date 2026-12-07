import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/entities/cart_line.dart';

/// A bottom sheet to write one product's note. Returns the saved text (empty
/// removes the note), or null when the sheet is dismissed.
Future<String?> showItemNoteSheet(
  BuildContext context, {
  required String productName,
  required String note,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  backgroundColor: Colors.transparent,
  barrierColor: AppColors.overlay.withValues(alpha: 0.35),
  builder: (_) => _ItemNoteSheet(productName: productName, note: note),
);

class _ItemNoteSheet extends StatefulWidget {
  const _ItemNoteSheet({required this.productName, required this.note});

  final String productName;
  final String note;

  @override
  State<_ItemNoteSheet> createState() => _ItemNoteSheetState();
}

class _ItemNoteSheetState extends State<_ItemNoteSheet> {
  late final TextEditingController _text = TextEditingController(
    text: widget.note,
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(4.r),
    borderSide: BorderSide(color: color),
  );

  @override
  Widget build(BuildContext context) {
    String t(String key) => 'cart.$key'.tr(context: context);
    return Padding(
      // Stays above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(12.r)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2.r),
                    ),
                  ),
                ),
                SizedBox(height: 16.h),
                Text(
                  t('note_title'),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.textLgBold.copyWith(
                    color: AppColors.textDisplay,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  widget.productName,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.textSmRegular.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                SizedBox(height: 16.h),
                TextField(
                  key: const ValueKey('item-note-field'),
                  controller: _text,
                  autofocus: true,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: CartLine.maxNoteLength,
                  textCapitalization: TextCapitalization.sentences,
                  cursorColor: AppColors.primary,
                  style: AppTextStyles.textMdRegular.copyWith(
                    color: AppColors.textDefault,
                  ),
                  decoration: InputDecoration(
                    hintText: t('note_hint'),
                    hintStyle: AppTextStyles.textMdRegular.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    contentPadding: EdgeInsets.all(12.r),
                    enabledBorder: _border(AppColors.border),
                    focusedBorder: _border(AppColors.primary),
                  ),
                ),
                SizedBox(height: 8.h),
                AppButton(
                  label: t('save_note'),
                  onPressed: () => Navigator.of(context).pop(_text.text),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

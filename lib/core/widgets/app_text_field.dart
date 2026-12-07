import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Label + bordered 44pt input (design "Input field"). Border turns green on
/// focus and red when [errorText] is set. [leading] is placed at the start
/// edge inside the border (e.g. the dial-code block), [trailing] at the end.
/// [minLines] above one makes it a text area that grows up to [maxLines].
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    required this.hint,
    this.controller,
    this.errorText,
    this.leading,
    this.trailing,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.textDirection,
    this.textAlign,
    this.minLines = 1,
    this.maxLines = 1,
  }) : assert(minLines <= maxLines);

  final String label;
  final String hint;
  final TextEditingController? controller;
  final String? errorText;
  final Widget? leading;
  final Widget? trailing;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;

  /// Force a direction for the typed text (e.g. LTR digits for phones).
  final TextDirection? textDirection;
  final TextAlign? textAlign;

  /// Lines the box shows when empty; above one it is a text area.
  final int minLines;
  final int maxLines;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  FocusNode? _ownFocus;
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  void _onFocus() => setState(() {});

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    _ownFocus?.dispose();
    super.dispose();
  }

  /// Values that must stay exactly as typed. iOS autocorrect would otherwise
  /// rewrite parts of an e-mail address or a name behind the customer's back.
  bool get _verbatim =>
      widget.obscureText ||
      widget.keyboardType == TextInputType.emailAddress ||
      widget.keyboardType == TextInputType.visiblePassword ||
      widget.keyboardType == TextInputType.name ||
      widget.keyboardType == TextInputType.phone;

  bool get _multiline => widget.maxLines > 1;

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null;
    final borderColor = hasError
        ? AppColors.error
        : _focus.hasFocus
        ? AppColors.primary
        : AppColors.border;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: AppTextStyles.textMdRegular.copyWith(
            color: AppColors.textDefault,
          ),
        ),
        SizedBox(height: 6.h),
        Container(
          height: _multiline ? null : 44.h,
          constraints: _multiline ? BoxConstraints(minHeight: 44.h) : null,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(4.r),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              ?widget.leading,
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  obscureText: widget.obscureText,
                  autocorrect: !_verbatim,
                  enableSuggestions: !_verbatim,
                  keyboardType:
                      widget.keyboardType ??
                      (_multiline ? TextInputType.multiline : null),
                  minLines: widget.minLines,
                  maxLines: widget.maxLines,
                  textInputAction: widget.textInputAction,
                  inputFormatters: widget.inputFormatters,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  textDirection: widget.textDirection,
                  textAlign: widget.textAlign ?? TextAlign.start,
                  cursorColor: AppColors.primary,
                  style: AppTextStyles.textMdRegular.copyWith(
                    color: AppColors.textDefault,
                  ),
                  decoration: InputDecoration(
                    hintText: widget.hint,
                    hintStyle: AppTextStyles.textMdRegular.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    border: InputBorder.none,
                    isCollapsed: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: _multiline ? 12.h : 0,
                    ),
                  ),
                ),
              ),
              ?widget.trailing,
            ],
          ),
        ),
        if (hasError) ...[
          SizedBox(height: 4.h),
          Text(
            widget.errorText!,
            style: AppTextStyles.textXsRegular.copyWith(color: AppColors.error),
          ),
        ],
      ],
    );
  }
}

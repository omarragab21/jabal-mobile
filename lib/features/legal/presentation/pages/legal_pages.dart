import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/appearance/app_appearance.dart';
import '../../../../core/appearance/appearance_scope.dart';
import '../../../../core/images/app_image_cache.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_menu_row.dart';
import '../../../../core/widgets/app_sub_page.dart';
import '../../domain/entities/legal_document.dart';
import '../../domain/usecases/get_legal_document.dart';
import '../../../../core/widgets/shimmer.dart';

/// "السياسات": the terms, privacy and returns policies and the FAQ.
class PoliciesPage extends StatelessWidget {
  const PoliciesPage({
    super.key,
    required this.onOpenTerms,
    required this.onOpenPrivacy,
    required this.onOpenReturns,
    required this.onOpenFaq,
  });

  final VoidCallback onOpenTerms;
  final VoidCallback onOpenPrivacy;
  final VoidCallback onOpenReturns;
  final VoidCallback onOpenFaq;

  @override
  Widget build(BuildContext context) {
    String t(String key) => 'legal.$key'.tr(context: context);
    return AppSubPage(
      title: t('policies'),
      body: ListView(
        children: [
          AppMenuRow(
            key: const ValueKey('policy-terms'),
            iconAsset: 'assets/icons/account/policy.svg',
            label: t('terms'),
            onTap: onOpenTerms,
          ),
          AppMenuRow(
            key: const ValueKey('policy-privacy'),
            iconAsset: 'assets/icons/account/policy.svg',
            label: t('privacy'),
            onTap: onOpenPrivacy,
          ),
          AppMenuRow(
            key: const ValueKey('policy-returns'),
            iconAsset: 'assets/icons/account/policy.svg',
            label: t('returns'),
            onTap: onOpenReturns,
          ),
          AppMenuRow(
            key: const ValueKey('policy-faq'),
            iconAsset: 'assets/icons/account/policy.svg',
            label: t('faq'),
            onTap: onOpenFaq,
            showDivider: false,
          ),
        ],
      ),
    );
  }
}

/// One legal text: title, intro and numbered sections.
class LegalDocumentPage extends StatefulWidget {
  const LegalDocumentPage({
    super.key,
    required this.type,
    required this.getDocument,
  });

  final LegalDocumentType type;
  final GetLegalDocument getDocument;

  @override
  State<LegalDocumentPage> createState() => _LegalDocumentPageState();
}

class _LegalDocumentPageState extends State<LegalDocumentPage> {
  Future<LegalDocument?>? _future;
  String? _language;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final code = context.locale.languageCode;
    if (code != _language) {
      _language = code;
      _future = widget
          .getDocument(widget.type, code)
          .then((r) => r.when(success: (d) => d, failure: (_) => null));
    }
  }

  @override
  Widget build(BuildContext context) {
    final fallbackTitle = 'legal.${widget.type.name}'.tr(context: context);
    return FutureBuilder<LegalDocument?>(
      future: _future,
      builder: (context, snapshot) {
        final document = snapshot.data;
        return AppSubPage(
          title: document == null || document.title.isEmpty
              ? fallbackTitle
              : document.title,
          body: switch (snapshot.connectionState) {
            ConnectionState.done when document == null => Center(
              child: Text(
                'legal.error'.tr(context: context),
                style: AppTextStyles.textMdRegular.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            ConnectionState.done => ListView(
              padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 32.h),
              children: [
                if (document!.intro.isNotEmpty)
                  Text(
                    document.intro,
                    style: AppTextStyles.textMdRegular.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                for (var i = 0; i < document.sections.length; i++) ...[
                  SizedBox(height: 20.h),
                  Text(
                    '${i + 1}. ${document.sections[i].heading}',
                    style: AppTextStyles.textMdBold.copyWith(
                      color: AppColors.textDisplay,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    document.sections[i].body,
                    style: AppTextStyles.textSmRegular.copyWith(
                      color: AppColors.textLabel,
                      height: 1.6,
                    ),
                  ),
                ],
              ],
            ),
            _ => const Padding(
              padding: EdgeInsets.all(16),
              child: Shimmer(child: ShimmerLines(lines: 12)),
            ),
          },
        );
      },
    );
  }
}

/// "عن التطبيق": the logo, the name, the version and a short description.
class AboutPage extends StatelessWidget {
  const AboutPage({super.key, required this.version});

  /// `1.0.0 (1)`
  final String version;

  @override
  Widget build(BuildContext context) {
    String t(String key) => 'legal.$key'.tr(context: context);
    // Name, logo, texts and hours come from the dashboard when written there.
    final store = AppearanceScope.of(context).store;
    final lang = context.locale.languageCode;
    String own(Bilingual text, String fallback) =>
        text.isEmpty ? fallback : text.of(lang);
    final bundledLogo = SvgPicture.asset(
      'assets/icons/splash_logo.svg',
      height: 96.h,
    );
    final heading = AppTextStyles.textMdBold.copyWith(
      color: AppColors.textDisplay,
    );
    final body = AppTextStyles.textSmRegular.copyWith(
      color: AppColors.textLabel,
      height: 1.7,
    );
    Widget picture(String url) => ClipRRect(
      borderRadius: BorderRadius.circular(8.r),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: CachedNetworkImage(
          imageUrl: url,
          cacheManager: AppImageCacheManager.instance,
          fit: BoxFit.cover,
          placeholder: (_, _) => const ColoredBox(color: AppColors.neutral200),
          errorWidget: (_, _, _) =>
              const ColoredBox(color: AppColors.backgroundBody),
        ),
      ),
    );
    Widget detail(String label, IconData icon, List<String> lines) => Padding(
      padding: EdgeInsets.only(top: 16.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20.r, color: AppColors.primary),
          SizedBox(width: 8.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: heading),
                for (final line in lines) Text(line, style: body),
              ],
            ),
          ),
        ],
      ),
    );
    final hours = [
      if (!store.workingHours.isEmpty) store.workingHours.of(lang),
      // The dashboard's text often names the day itself.
      if (!store.fridayHours.isEmpty)
        if (store.fridayHours.of(lang) case final friday)
          friday.contains(t('friday')) ? friday : '${t('friday')}: $friday',
    ];
    return AppSubPage(
      title: t('about'),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16.w, 32.h, 16.w, 32.h),
        child: Column(
          children: [
            if (store.aboutHeroUrl case final url?) ...[
              picture(url),
              SizedBox(height: 24.h),
            ],
            if (store.logoUrl case final url?)
              CachedNetworkImage(
                key: const ValueKey('about-logo'),
                imageUrl: url,
                cacheManager: AppImageCacheManager.instance,
                height: 96.h,
                fit: BoxFit.contain,
                placeholder: (_, _) => SizedBox(height: 96.h),
                errorWidget: (_, _, _) => bundledLogo,
              )
            else
              bundledLogo,
            SizedBox(height: 16.h),
            Text(
              own(store.appName, t('app_name')),
              textAlign: TextAlign.center,
              style: AppTextStyles.textLgBold.copyWith(
                color: AppColors.textDisplay,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              '${t('version')} $version',
              textDirection: TextDirection.ltr,
              style: AppTextStyles.textSmRegular.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            SizedBox(height: 24.h),
            Text(
              own(store.appDescription, t('about_text')),
              textAlign: TextAlign.center,
              style: AppTextStyles.textMdRegular.copyWith(
                color: AppColors.textLabel,
                height: 1.6,
              ),
            ),
            for (final (index, section) in store.aboutSections.indexed)
              Padding(
                key: ValueKey('about-section-$index'),
                padding: EdgeInsets.only(top: 24.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (section.imageUrl case final url?) ...[
                      picture(url),
                      SizedBox(height: 12.h),
                    ],
                    if (!section.title.isEmpty)
                      Text(section.title.of(lang), style: heading),
                    if (!section.body.isEmpty) ...[
                      SizedBox(height: 6.h),
                      Text(section.body.of(lang), style: body),
                    ],
                  ],
                ),
              ),
            if (!store.address.isEmpty)
              detail(t('address'), Icons.location_on_outlined, [
                store.address.of(lang),
              ]),
            if (hours.isNotEmpty)
              detail(t('working_hours'), Icons.schedule, hours),
          ],
        ),
      ),
    );
  }
}

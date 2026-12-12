import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/formatters/input_formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/social_provider.dart';
import '../auth_messages.dart';
import '../widgets/account_blocked_dialog.dart';
import '../widgets/auth_footer_link.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/form_gap.dart';
import '../widgets/password_field.dart';
import '../widgets/social_login_buttons.dart';
import 'login_cubit.dart';
import 'login_state.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.onContactSupport});

  /// Opens the support page, for a blocked account.
  final Future<void> Function(BuildContext context)? onContactSupport;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit(BuildContext context) {
    FocusScope.of(context).unfocus();
    context.read<LoginCubit>().submit();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LoginCubit>();

    return BlocConsumer<LoginCubit, LoginState>(
      listenWhen: (p, c) => p.status != c.status,
      listener: (context, state) {
        if (state.status == LoginStatus.success) {
          Navigator.of(
            context,
          ).pushNamedAndRemoveUntil(AppRoutes.main, (_) => false);
        } else if (state.status == LoginStatus.failure &&
            state.failure != null) {
          final failure = state.failure!;
          if (failure is AccountBlockedFailure) {
            AccountBlockedDialog.show(
              context,
              title: 'auth.blocked.title'.tr(context: context),
              message: 'auth.blocked.message'.tr(context: context),
              contactLabel: 'auth.blocked.contact_support'.tr(context: context),
              onContactSupport: () => widget.onContactSupport?.call(context),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(AuthMessages.failureText(context, failure)),
              ),
            );
          }
        }
      },
      builder: (context, state) => AuthScaffold(
        title: 'auth.login.title'.tr(context: context),
        showBack: false,
        loading: state.isLoading,
        body: Column(
          children: [
            AppTextField(
              key: const ValueKey('login-email'),
              label: 'auth.register.email'.tr(context: context),
              hint: 'auth.fields.type_here'.tr(context: context),
              controller: _email,
              errorText: AuthMessages.validation(
                context,
                'email',
                state.emailError,
              ),
              textInputAction: TextInputAction.next,
              keyboardType: TextInputType.emailAddress,
              inputFormatters: noSpaceFormatters(max: 254),
              onChanged: cubit.emailChanged,
            ),
            const FormGap(),
            PasswordField(
              label: 'auth.fields.password'.tr(context: context),
              hint: 'auth.fields.password_hint'.tr(context: context),
              controller: _password,
              errorText: AuthMessages.validation(
                context,
                'password',
                state.passwordError,
              ),
              textInputAction: TextInputAction.done,
              onChanged: cubit.passwordChanged,
              onSubmitted: (_) => _submit(context),
            ),
            SocialLoginButtons(
              onSelected: state.isLoading
                  ? null
                  : (SocialProvider provider) {
                      FocusScope.of(context).unfocus();
                      cubit.socialSubmit(provider);
                    },
            ),
          ],
        ),
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppButton(
              label: 'auth.login.button'.tr(context: context),
              onPressed: state.isLoading ? null : () => _submit(context),
            ),
            SizedBox(height: 16.h),
            AuthFooterLink(
              question: 'auth.login.no_account'.tr(context: context),
              action: 'auth.login.create_account'.tr(context: context),
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.register),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/shimmer.dart';
import 'auth_gate_cubit.dart';

/// Invisible hop between onboarding/splash and the app: routes to home when a
/// session exists, otherwise to login.
class AuthGatePage extends StatelessWidget {
  const AuthGatePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthGateCubit, AuthGateDestination>(
      listener: (context, destination) {
        final route = switch (destination) {
          AuthGateDestination.home => AppRoutes.main,
          AuthGateDestination.login ||
          AuthGateDestination.sessionExpired => AppRoutes.login,
          AuthGateDestination.checking => null,
        };
        if (destination == AuthGateDestination.sessionExpired) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('auth.errors.session_expired'.tr())),
          );
        }
        if (route != null) {
          Navigator.of(context).pushReplacementNamed(route);
        }
      },
      // Signed-in people (almost everyone) land on Home next.
      child: const Scaffold(
        backgroundColor: AppColors.backgroundBody,
        body: SafeArea(child: SkeletonHome()),
      ),
    );
  }
}

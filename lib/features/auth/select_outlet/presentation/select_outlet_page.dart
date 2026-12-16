import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:loader_overlay/loader_overlay.dart';
import 'package:pos/core/di/injection_container.dart';
import 'package:pos/core/navigation/app_route_paths.dart';
import 'package:pos/core/theme/app_text_styles.dart';
import 'package:pos/features/auth/select_outlet/presentation/bloc/auth_outlet_bloc.dart';
import 'package:pos/features/auth/select_outlet/presentation/bloc/auth_outlet_event.dart';
import 'package:pos/features/auth/select_outlet/presentation/bloc/auth_outlet_state.dart';
import 'package:pos/features/auth/select_outlet/presentation/widgets/outlet_card.dart';
import 'package:pos/generated/assets.gen.dart';
import 'package:pos/generated/colors.gen.dart';
import 'package:pos/l10n/app_localizations.dart';
import 'package:pos/shared/services/popup_service.dart';
import 'package:pos/shared/widgets/dialog/confirmation_dialog.dart';
import 'package:pos/shared/widgets/widgets/text_field/search_input_widget.dart';

class SelectOutletPage extends StatelessWidget {
  const SelectOutletPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => locator<AuthOutletBloc>(),
      child: const _SelectOutletView(),
    );
  }
}

class _SelectOutletView extends StatelessWidget {
  const _SelectOutletView();

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthOutletBloc, AuthOutletState>(
      listener: (context, state) {
        if (state is AuthOutletTokenFetching) {
          context.loaderOverlay.show();
        } else if (context.loaderOverlay.visible) {
          context.loaderOverlay.hide();
        }

        if (state is AuthOutletTokenSuccess) {
          context.go(AppRoutePaths.loginPos.path);
        } else if (state is AuthOutletLoggedOut) {
          context.go(AppRoutePaths.login.path);
        } else if (state is AuthOutletTokenFailure) {
          locator<PopupService>().show(
            context,
            message: state.error.errorMessage,
            type: PopupType.error,
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.primary,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(context),
              _buildSearchBar(context),
              Expanded(child: _buildOutletGrid(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
      child: Row(
        children: [
          Assets.icons.icLunaposLogo.svg(height: 40),
          Expanded(
            child: Center(
              child: Text(
                l10n.title_chooseOutlet,
                style: AppTextStyles.titleLarge.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textWhite,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: () async {
              final confirm = await showConfirmationDialog(
                context: context,
                message: l10n.txt_logoutConfirmation,
              );
              if (confirm != true || !context.mounted) return;

              context.read<AuthOutletBloc>().add(
                const AuthOutletLogoutRequested(),
              );
            },
            icon: const Icon(Icons.logout_rounded, color: AppColors.textWhite),
            tooltip: l10n.txt_logout,
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: SearchInputWidget(
        hintText: l10n.hint_findOutlet,
        backgroundColor: Colors.white,
        borderRadius: BorderRadius.circular(12),
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: AppColors.charcoal500,
        ),
        debounceDuration: const Duration(milliseconds: 500),
        onSearch: (v) =>
            context.read<AuthOutletBloc>().add(AuthOutletSearchChanged(v)),
      ),
    );
  }

  Widget _buildOutletGrid(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BlocBuilder<AuthOutletBloc, AuthOutletState>(
      buildWhen: (_, current) =>
          current is AuthOutletInitial ||
          current is AuthOutletFetching ||
          current is AuthOutletDataState ||
          current is AuthOutletFailure,
      builder: (context, state) {
        if (state is AuthOutletInitial || state is AuthOutletFetching) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.white),
          );
        }
        if (state is AuthOutletDataState) {
          if (state.outlets.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.store_mall_directory_outlined,
                    color: Colors.white.withAlpha(153),
                    size: 64,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.err_outletNotFound,
                    style: AppTextStyles.titleMedium.copyWith(
                      color: Colors.white.withAlpha(179),
                    ),
                  ),
                ],
              ),
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 300,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent: 176,
            ),
            itemCount: state.outlets.length,
            itemBuilder: (ctx, i) {
              final outlet = state.outlets[i];
              return OutletCard(
                outlet: outlet,
                onTap: () => context.read<AuthOutletBloc>().add(
                  AuthOutletSelected(outlet),
                ),
              );
            },
          );
        }
        if (state is AuthOutletFailure) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                state.error.errorMessage,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textWhite,
                ),
              ),
            ),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}

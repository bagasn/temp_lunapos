import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:loader_overlay/loader_overlay.dart';
import 'package:pos/core/di/injection_container.dart';
import 'package:pos/core/navigation/app_route_paths.dart';
import 'package:pos/core/theme/app_text_styles.dart';
import 'package:pos/features/auth/login_pos/data/datasources/login_pos_local_datasource.dart';
import 'package:pos/features/auth/login_pos/presentation/select_user/bloc/select_pos_user_bloc.dart';
import 'package:pos/features/auth/login_pos/presentation/widgets/pos_user_card.dart';
import 'package:pos/generated/colors.gen.dart';
import 'package:pos/l10n/app_localizations.dart';
import 'package:pos/shared/domain/entities/failure.dart';
import 'package:pos/shared/services/popup_service.dart';
import 'package:pos/shared/widgets/dialog/confirmation_dialog.dart';
import 'package:pos/shared/widgets/widgets/text_field/search_input_widget.dart';

class LoginPosUserPage extends StatelessWidget {
  const LoginPosUserPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => locator<SelectPosUserBloc>()..add(const FetchPosUsers()),
      child: const _LoginPosUserView(),
    );
  }
}

class _LoginPosUserView extends StatelessWidget {
  const _LoginPosUserView();

  String _resolveErrorMessage(Failure failure, AppLocalizations l10n) {
    if (failure.message == LoginPosErrorCode.databaseUnavailable) {
      return l10n.err_databaseUnavailable;
    }
    return failure.errorMessage;
  }

  Future<void> _onChangeOutletPressed(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirm = await showConfirmationDialog(
      context: context,
      message: l10n.msg_confirmChangeOutlet,
    );
    if (confirm != true || !context.mounted) return;

    context.read<SelectPosUserBloc>().add(const ChangeOutletRequested());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BlocListener<SelectPosUserBloc, SelectPosUserState>(
      listener: (context, state) {
        if (state is SelectPosUserChangingOutlet) {
          context.loaderOverlay.show();
        } else if (context.loaderOverlay.visible) {
          context.loaderOverlay.hide();
        }

        if (state is SelectPosUserChangeOutletSuccess) {
          context.go(AppRoutePaths.selectOutlet.path);
        } else if (state is SelectPosUserActionFailure) {
          locator<PopupService>().show(
            context,
            message: _resolveErrorMessage(state.error, l10n),
            type: PopupType.error,
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.primary,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(context),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: SearchInputWidget(
                      hintText: l10n.hint_findUser,
                      backgroundColor: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.charcoal500,
                      ),
                      onSearch: (keyword) {
                        context.read<SelectPosUserBloc>().add(
                          SearchPosUsers(keyword),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: _UserGrid(
                      resolveErrorMessage: (failure) =>
                          _resolveErrorMessage(failure, l10n),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: BlocBuilder<SelectPosUserBloc, SelectPosUserState>(
                  buildWhen: (_, current) => current is SelectPosUserLoaded,
                  builder: (context, state) {
                    final outletName = state is SelectPosUserLoaded
                        ? state.outletInfo.outletName
                        : '';
                    final companyName = state is SelectPosUserLoaded
                        ? state.outletInfo.companyName
                        : '';

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (outletName.isNotEmpty)
                          Text(
                            outletName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.titleLarge.copyWith(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textWhite,
                            ),
                          ),
                        if (companyName.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            companyName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: Colors.white.withValues(alpha: 0.78),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: () => _onChangeOutletPressed(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textWhite,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.65)),
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                ),
                icon: const Icon(Icons.store_outlined, size: 18),
                label: Text(l10n.btn_changeOutlet),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            l10n.title_selectPosUser,
            textAlign: TextAlign.center,
            style: AppTextStyles.titleLarge.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.textWhite,
            ),
          ),
        ],
      ),
    );
  }
}

class _UserGrid extends StatelessWidget {
  final String Function(Failure failure) resolveErrorMessage;

  const _UserGrid({required this.resolveErrorMessage});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BlocBuilder<SelectPosUserBloc, SelectPosUserState>(
      buildWhen: (_, current) =>
          current is SelectPosUserInitial ||
          current is SelectPosUserLoading ||
          current is SelectPosUserLoaded ||
          current is SelectPosUserError,
      builder: (context, state) {
        if (state is SelectPosUserLoading || state is SelectPosUserInitial) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.white),
          );
        }

        if (state is SelectPosUserError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                resolveErrorMessage(state.error),
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyLarge.copyWith(
                  color: Colors.white.withValues(alpha: 0.75),
                ),
              ),
            ),
          );
        }

        if (state is SelectPosUserLoaded) {
          final users = state.filteredUsers;

          if (users.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.person_off_outlined,
                    color: Colors.white.withValues(alpha: 0.6),
                    size: 56,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.err_userNotFound,
                    style: AppTextStyles.titleMedium.copyWith(
                      color: Colors.white.withValues(alpha: 0.75),
                    ),
                  ),
                ],
              ),
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 200,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              mainAxisExtent: 158,
            ),
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              final displayName = user.displayName.isNotEmpty
                  ? user.displayName
                  : l10n.lbl_posUser;

              return PosUserCard(
                user: user,
                onTap: () {
                  context.go(
                    AppRoutePaths.loginPosInputPin.path,
                    extra: <String, String>{
                      'userId': user.id,
                      'fullName': displayName,
                    },
                  );
                },
              );
            },
          );
        }

        return const SizedBox.shrink();
      },
    );
  }
}

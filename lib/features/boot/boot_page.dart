import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/core/di/injection_container.dart';
import 'package:pos/core/local_storage/session_manager.dart';
import 'package:pos/core/navigation/app_route_paths.dart';
import 'package:pos/core/sync/domain/entities/sync_status.dart';
import 'package:pos/core/sync/services/auto_sync_service.dart';
import 'package:pos/core/sync/services/sync_service.dart';
import 'package:pos/generated/assets.gen.dart';
import 'package:pos/generated/colors.gen.dart';

class BootPage extends StatelessWidget {
  const BootPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _BootContent();
  }
}

class _BootContent extends StatefulWidget {
  const _BootContent();

  @override
  State<_BootContent> createState() => __BootContentState();
}

class __BootContentState extends State<_BootContent> {
  @override
  void initState() {
    super.initState();
    _checkUserAuth();
  }

  @override
  Widget build(BuildContext mContext) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Stack(
        children: [
          Positioned.fill(
            child: Assets.images.bgDoodleFullscreen.image(fit: BoxFit.cover),
          ),

          Positioned.fill(
            child: Container(
              padding: EdgeInsets.all(24),
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Assets.images.imgLunaposBrandWhite.svg(width: 300),
                  SizedBox(height: 24),
                  Text(
                    'Satu Aplikasi kasir untuk Semua Jenis Usaha',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 22),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _checkUserAuth() async {
    final session = locator<SessionManager>();
    final isLoggedIn = await session.isLoggedIn;
    final hasActiveOutlet = await session.hasActiveOutlet;

    String redirectPath;
    if (isLoggedIn && hasActiveOutlet) {
      locator<AutoSyncService>().start();
      unawaited(
        locator<SyncService>().executePull(
          force: false,
          source: SyncTriggerSource.boot,
        ),
      );
      redirectPath = AppRoutePaths.home.path;
    } else {
      redirectPath = AppRoutePaths.login.path;
    }

    await Future.delayed(Duration(milliseconds: 1500));

    final currentContext = context;
    if (currentContext.mounted) {
      currentContext.go(redirectPath);
    }
  }
}

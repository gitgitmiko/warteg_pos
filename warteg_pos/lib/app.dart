import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/responsive.dart';
import 'core/widgets/exit_confirm_scope.dart';

class WartegPosApp extends ConsumerWidget {
  const WartegPosApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return ResponsiveText(
      child: MaterialApp.router(
        title: 'Warteg POS',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.system,
        routerConfig: router,
        builder: (context, child) => ExitConfirmScope(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}

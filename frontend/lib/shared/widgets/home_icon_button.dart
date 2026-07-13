import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zimstay_finder/core/config/app_router.dart';
import 'package:zimstay_finder/features/profile/presentation/shell_tab_provider.dart';

/// Home action that returns to the main home page from any screen.
class HomeIconButton extends ConsumerWidget {
  const HomeIconButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      icon: const Icon(Icons.home),
      tooltip: 'Home',
      onPressed: () {
        ref.read(shellTabIndexProvider.notifier).state = 0;
        context.go(AppRouter.home);
      },
    );
  }
}

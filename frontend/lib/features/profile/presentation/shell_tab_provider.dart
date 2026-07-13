import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bottom-nav tab index for MainShell (0 = home dashboard).
final shellTabIndexProvider = StateProvider<int>((ref) => 0);

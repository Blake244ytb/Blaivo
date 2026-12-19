import 'package:flutter/material.dart';

/// Ouvre une page instantanément, sans zoom ni glissade
/// (comme les onglets du bas).
Route<T> blaivoRoute<T>({required WidgetBuilder builder}) {
  return PageRouteBuilder<T>(
    pageBuilder: (context, animation, secondaryAnimation) => builder(context),
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
    transitionsBuilder: (context, animation, secondaryAnimation, child) => child,
  );
}

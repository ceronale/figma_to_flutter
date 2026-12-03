import 'package:flutter/material.dart';

/// Traps keyboard focus inside an overlay (modal / drawer / panel).
class AppOverlayFocus extends StatelessWidget {
  const AppOverlayFocus({
    super.key,
    required this.child,
    this.autofocus = true,
  });

  final Widget child;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return FocusScope(
      autofocus: autofocus,
      child: FocusTraversalGroup(
        policy: OrderedTraversalPolicy(),
        child: Focus(
          autofocus: autofocus,
          child: child,
        ),
      ),
    );
  }
}

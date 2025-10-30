import 'package:flutter/material.dart';

/// A safe way to call setState after async functions.
/// Prevents crashes when a widget is disposed before the async call finishes.
mixin SafeState<T extends StatefulWidget> on State<T> {
  void safeSet(VoidCallback fn) {
    if (mounted) setState(fn);
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';

/// Apple Pencil gestures that don't touch the screen.
enum PencilGesture {
  /// Double-tap on Apple Pencil (2nd generation) or Apple Pencil Pro.
  doubleTap,

  /// Squeeze on Apple Pencil Pro.
  squeeze,
}

/// The action the user chose for a [PencilGesture]
/// in the system settings (Settings > Apple Pencil).
///
/// Mirrors `UIPencilPreferredAction`.
enum PencilPreferredAction {
  ignore,
  switchEraser,
  switchPrevious,
  showColorPalette,
  showInkAttributes,
  showContextualPalette,
  runSystemShortcut;

  static PencilPreferredAction parse(Object? name) =>
      values.asNameMap()[name] ?? ignore;
}

typedef PencilGestureListener = void Function(
  PencilGesture gesture,
  PencilPreferredAction action,
);

/// Receives Apple Pencil double-tap and squeeze gestures from the
/// `UIPencilInteraction` set up in `ios/Runner/AppDelegate.swift`.
abstract class PencilInteraction {
  static final log = Logger('PencilInteraction');

  @visibleForTesting
  static const channel = MethodChannel('saber/pencil_interaction');

  static final _listeners = <PencilGestureListener>[];
  static var _started = false;

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static void addListener(PencilGestureListener listener) {
    _listeners.add(listener);
    _start();
  }

  static void removeListener(PencilGestureListener listener) {
    _listeners.remove(listener);
  }

  static Future<void> _start() async {
    if (_started || !isSupported) return;
    _started = true;

    channel.setMethodCallHandler(handleMethodCall);
    try {
      await channel.invokeMethod<bool>('start');
    } on MissingPluginException {
      log.warning('Pencil interaction is not available');
    }
  }

  @visibleForTesting
  static Future<void> handleMethodCall(MethodCall call) async {
    if (call.method != 'onGesture') return;
    final args = call.arguments as Map<Object?, Object?>;
    final gesture = switch (args['gesture']) {
      'squeeze' => PencilGesture.squeeze,
      _ => PencilGesture.doubleTap,
    };
    final action = PencilPreferredAction.parse(args['action']);
    for (final listener in List.of(_listeners)) {
      listener(gesture, action);
    }
  }

  @visibleForTesting
  static void reset() {
    _listeners.clear();
    _started = false;
  }
}

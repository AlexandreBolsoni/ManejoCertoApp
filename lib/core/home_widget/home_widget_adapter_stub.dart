import 'dart:async';

import 'home_widget_bridge.dart';

/// No-op web/non-IO adapter so `home_widget` (which imports `dart:io`) is never
/// pulled into browser builds.
HomeWidgetPlatformAdapter createPlatformHomeWidgetAdapter() =>
    const StubHomeWidgetAdapter();

class StubHomeWidgetAdapter implements HomeWidgetPlatformAdapter {
  const StubHomeWidgetAdapter();

  @override
  Future<T?> getWidgetData<T>(String key) async => null;

  @override
  Future<Uri?> initiallyLaunchedFromHomeWidget() async => null;

  @override
  Future<bool?> registerInteractivityCallback(
    FutureOr<void> Function(Uri? uri) callback,
  ) async =>
      false;

  @override
  Future<bool?> saveWidgetData<T>(String key, T? value) async => false;

  @override
  Future<bool?> updateWidget({required String qualifiedAndroidName}) async =>
      false;

  @override
  Stream<Uri?> get widgetClicked => const Stream<Uri?>.empty();
}

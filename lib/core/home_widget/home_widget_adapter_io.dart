import 'dart:async';

import 'package:home_widget/home_widget.dart';

import 'home_widget_bridge.dart';

HomeWidgetPlatformAdapter createPlatformHomeWidgetAdapter() =>
    const MethodChannelHomeWidgetAdapter();

class MethodChannelHomeWidgetAdapter implements HomeWidgetPlatformAdapter {
  const MethodChannelHomeWidgetAdapter();

  @override
  Future<bool?> saveWidgetData<T>(String key, T? value) {
    return HomeWidget.saveWidgetData<T>(key, value);
  }

  @override
  Future<T?> getWidgetData<T>(String key) {
    return HomeWidget.getWidgetData<T>(key);
  }

  @override
  Future<bool?> updateWidget({required String qualifiedAndroidName}) {
    return HomeWidget.updateWidget(qualifiedAndroidName: qualifiedAndroidName);
  }

  @override
  Future<bool?> registerInteractivityCallback(
    FutureOr<void> Function(Uri? uri) callback,
  ) {
    return HomeWidget.registerInteractivityCallback(callback);
  }

  @override
  Future<Uri?> initiallyLaunchedFromHomeWidget() {
    return HomeWidget.initiallyLaunchedFromHomeWidget();
  }

  @override
  Stream<Uri?> get widgetClicked => HomeWidget.widgetClicked;
}

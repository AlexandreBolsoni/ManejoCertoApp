package br.app.manejocerto.manejo_certo

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var compassChannel: DeviceCompassChannel? = null
    private var tiltChannel: DeviceTiltChannel? = null
    private var appUpdateChannel: AppUpdateChannel? = null
    private var diagnosticsChannel: SystemDiagnosticsChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val compassHandler = DeviceCompassChannel(this)
        compassChannel = compassHandler
        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "br.app.manejocerto/compass",
        ).setStreamHandler(compassHandler)

        val tiltHandler = DeviceTiltChannel(this)
        tiltChannel = tiltHandler
        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "br.app.manejocerto/tilt",
        ).setStreamHandler(tiltHandler)

        val updateHandler = AppUpdateChannel(this)
        appUpdateChannel = updateHandler
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "br.app.manejocerto/app_update",
        ).setMethodCallHandler(updateHandler)

        val diagHandler = SystemDiagnosticsChannel(this)
        diagnosticsChannel = diagHandler
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "br.app.manejocerto/system_diagnostics",
        ).setMethodCallHandler(diagHandler)
    }

    override fun onDestroy() {
        compassChannel?.dispose()
        compassChannel = null
        tiltChannel?.dispose()
        tiltChannel = null
        appUpdateChannel?.dispose()
        appUpdateChannel = null
        diagnosticsChannel = null
        super.onDestroy()
    }
}

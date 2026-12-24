package br.app.manejocerto.manejo_certo

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel

class MainActivity : FlutterActivity() {
    private var compassChannel: DeviceCompassChannel? = null
    private var tiltChannel: DeviceTiltChannel? = null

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
    }

    override fun onDestroy() {
        compassChannel?.dispose()
        compassChannel = null
        tiltChannel?.dispose()
        tiltChannel = null
        super.onDestroy()
    }
}

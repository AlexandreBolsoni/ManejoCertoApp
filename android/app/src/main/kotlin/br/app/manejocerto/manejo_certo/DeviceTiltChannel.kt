package br.app.manejocerto.manejo_certo

import android.app.Activity
import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.view.Surface
import io.flutter.plugin.common.EventChannel
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.sqrt

/**
 * StreamHandler nativo e desacoplado para parallax atmosferico suave (OS-2.7).
 *
 * - Independente do `DeviceCompassChannel.kt` (nao interfere na bussola).
 * - Usa `TYPE_GAME_ROTATION_VECTOR` (sem drift magnetico), com fallback para
 *   `TYPE_ROTATION_VECTOR` e `TYPE_ACCELEROMETER` (dispositivos modestos).
 * - Emite `dx` e `dy` normalizados em `-1.0..1.0` (saturados em +/-28 graus),
 *   com filtro passa-baixa e zona morta anti-tremor.
 * - Zero permissoes extras; desregistra imediatamente em `onCancel()`/`dispose()`.
 */
class DeviceTiltChannel(private val activity: Activity) :
    EventChannel.StreamHandler, SensorEventListener {

    private val sensorManager =
        activity.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private val gameRotationSensor: Sensor? =
        sensorManager.getDefaultSensor(Sensor.TYPE_GAME_ROTATION_VECTOR)
    private val rotationSensor: Sensor? =
        sensorManager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
    private val accelerometerSensor: Sensor? =
        sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)

    private var eventSink: EventChannel.EventSink? = null
    private var mode = 0 // 1 = rotation vector, 2 = accelerometer

    private val rotationMatrix = FloatArray(9)
    private val remappedMatrix = FloatArray(9)
    private val orientation = FloatArray(3)

    private var smoothX = 0.0
    private var smoothY = 0.0
    private var lastEmittedX = -99.0
    private var lastEmittedY = -99.0
    private var hasReferencePitch = false
    private var referencePitchRad = 0.0

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        smoothX = 0.0
        smoothY = 0.0
        lastEmittedX = -99.0
        lastEmittedY = -99.0
        hasReferencePitch = false

        val rotSensor = gameRotationSensor ?: rotationSensor
        if (rotSensor != null) {
            mode = 1
            sensorManager.registerListener(
                this,
                rotSensor,
                SensorManager.SENSOR_DELAY_UI,
            )
            return
        }

        if (accelerometerSensor != null) {
            mode = 2
            sensorManager.registerListener(
                this,
                accelerometerSensor,
                SensorManager.SENSOR_DELAY_UI,
            )
            return
        }

        mode = 0
        events?.success(mapOf("available" to false, "dx" to 0.0, "dy" to 0.0))
    }

    override fun onCancel(arguments: Any?) {
        stopListening()
        eventSink = null
    }

    fun dispose() {
        stopListening()
        eventSink = null
    }

    private fun stopListening() {
        sensorManager.unregisterListener(this)
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {
        // Sem acao necessaria para inclinacao suave de parallax.
    }

    override fun onSensorChanged(event: SensorEvent?) {
        val sink = eventSink ?: return
        if (event == null) return

        val pitchRad: Double
        val rollRad: Double

        if (mode == 1 && (event.sensor.type == Sensor.TYPE_GAME_ROTATION_VECTOR ||
                event.sensor.type == Sensor.TYPE_ROTATION_VECTOR)
        ) {
            SensorManager.getRotationMatrixFromVector(rotationMatrix, event.values)
            val (axisX, axisY) = displayAxes()
            SensorManager.remapCoordinateSystem(rotationMatrix, axisX, axisY, remappedMatrix)
            SensorManager.getOrientation(remappedMatrix, orientation)
            pitchRad = orientation[1].toDouble()
            rollRad = orientation[2].toDouble()
        } else if (mode == 2 && event.sensor.type == Sensor.TYPE_ACCELEROMETER) {
            val ax = event.values[0].toDouble()
            val ay = event.values[1].toDouble()
            val az = event.values[2].toDouble()
            val norm = sqrt(ax * ax + ay * ay + az * az).coerceAtLeast(0.001)
            val gx = ax / norm
            val gy = ay / norm
            val gz = az / norm
            rollRad = atan2(-gx, sqrt(gy * gy + gz * gz))
            pitchRad = atan2(-gy, sqrt(gx * gx + gz * gz))
        } else {
            return
        }

        // Calibra pitch de repouso natural da mao para que segurar o celular inclinado
        // comece centralizado em dy = 0 sem "puxar" a cena.
        if (!hasReferencePitch) {
            referencePitchRad = pitchRad
            hasReferencePitch = true
        } else {
            // Re-centralizacao muito lenta acompanha mudanca de postura do usuario.
            referencePitchRad += (pitchRad - referencePitchRad) * 0.004
        }

        val maxAngleRad = Math.toRadians(28.0)
        val targetX = (rollRad / maxAngleRad).coerceIn(-1.0, 1.0)
        val targetY = ((pitchRad - referencePitchRad) / maxAngleRad).coerceIn(-1.0, 1.0)

        // Filtro passa-baixa anti-tremor
        val alpha = 0.14
        smoothX += (targetX - smoothX) * alpha
        smoothY += (targetY - smoothY) * alpha

        // Zona morta evita emissao redundante em repouso
        if (abs(smoothX - lastEmittedX) >= 0.015 || abs(smoothY - lastEmittedY) >= 0.015) {
            lastEmittedX = smoothX
            lastEmittedY = smoothY
            sink.success(
                mapOf(
                    "available" to true,
                    "dx" to smoothX,
                    "dy" to smoothY,
                ),
            )
        }
    }

    private fun displayAxes(): Pair<Int, Int> {
        return when (currentDisplayRotation()) {
            Surface.ROTATION_90 -> Pair(SensorManager.AXIS_Y, SensorManager.AXIS_MINUS_X)
            Surface.ROTATION_180 -> Pair(SensorManager.AXIS_MINUS_X, SensorManager.AXIS_MINUS_Y)
            Surface.ROTATION_270 -> Pair(SensorManager.AXIS_MINUS_Y, SensorManager.AXIS_X)
            else -> Pair(SensorManager.AXIS_X, SensorManager.AXIS_Y)
        }
    }

    @Suppress("DEPRECATION")
    private fun currentDisplayRotation(): Int {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            activity.display?.rotation ?: Surface.ROTATION_0
        } else {
            activity.windowManager.defaultDisplay.rotation
        }
    }
}

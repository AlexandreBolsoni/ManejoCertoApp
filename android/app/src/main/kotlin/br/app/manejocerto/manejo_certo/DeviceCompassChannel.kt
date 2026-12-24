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

/**
 * StreamHandler nativo de bussola usando `TYPE_ROTATION_VECTOR` (fusao
 * acelerometro + magnetometro + giroscopio compensada por inclinacao) com
 * fallback automatico para `TYPE_ACCELEROMETER` + `TYPE_MAGNETIC_FIELD`.
 *
 * - Zero permissoes extras no `AndroidManifest.xml`.
 * - Desregistra o listener imediatamente em `onCancel()` (bateria zero em idle).
 */
class DeviceCompassChannel(private val activity: Activity) :
    EventChannel.StreamHandler, SensorEventListener {

    private val sensorManager =
        activity.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private val rotationVectorSensor: Sensor? =
        sensorManager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
    private val accelerometerSensor: Sensor? =
        sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
    private val magnetometerSensor: Sensor? =
        sensorManager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)

    private var eventSink: EventChannel.EventSink? = null
    private var usingRotationVector = false
    private var hasGravity = false
    private var hasMagnetic = false
    private var lastAccuracy = SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM
    private var lastEmittedHeading = -999.0
    private var lastEmittedAccuracy = -999

    private val gravity = FloatArray(3)
    private val geomagnetic = FloatArray(3)
    private val rotationMatrix = FloatArray(9)
    private val remappedMatrix = FloatArray(9)
    private val orientation = FloatArray(3)

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        lastEmittedHeading = -999.0
        lastEmittedAccuracy = -999
        hasGravity = false
        hasMagnetic = false

        if (rotationVectorSensor != null) {
            usingRotationVector = true
            sensorManager.registerListener(
                this,
                rotationVectorSensor,
                SensorManager.SENSOR_DELAY_UI,
            )
            return
        }

        if (accelerometerSensor != null && magnetometerSensor != null) {
            usingRotationVector = false
            sensorManager.registerListener(
                this,
                accelerometerSensor,
                SensorManager.SENSOR_DELAY_UI,
            )
            sensorManager.registerListener(
                this,
                magnetometerSensor,
                SensorManager.SENSOR_DELAY_UI,
            )
            return
        }

        events?.success(
            mapOf(
                "available" to false,
                "headingDeg" to 0.0,
                "accuracy" to 0,
            ),
        )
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
        if (sensor == null) return
        if (usingRotationVector && sensor.type == Sensor.TYPE_ROTATION_VECTOR) {
            lastAccuracy = accuracy
        } else if (!usingRotationVector && sensor.type == Sensor.TYPE_MAGNETIC_FIELD) {
            lastAccuracy = accuracy
        }
    }

    override fun onSensorChanged(event: SensorEvent?) {
        val sink = eventSink ?: return
        if (event == null) return

        val ready: Boolean = if (usingRotationVector &&
            event.sensor.type == Sensor.TYPE_ROTATION_VECTOR
        ) {
            SensorManager.getRotationMatrixFromVector(rotationMatrix, event.values)
            true
        } else {
            when (event.sensor.type) {
                Sensor.TYPE_ACCELEROMETER -> {
                    System.arraycopy(event.values, 0, gravity, 0, 3)
                    hasGravity = true
                }
                Sensor.TYPE_MAGNETIC_FIELD -> {
                    System.arraycopy(event.values, 0, geomagnetic, 0, 3)
                    hasMagnetic = true
                }
            }
            if (hasGravity && hasMagnetic) {
                SensorManager.getRotationMatrix(
                    rotationMatrix,
                    null,
                    gravity,
                    geomagnetic,
                )
            } else {
                false
            }
        }

        if (!ready) return

        val screenRotation = currentDisplayRotation()
        val (axisX, axisY) = when (screenRotation) {
            Surface.ROTATION_90 -> Pair(SensorManager.AXIS_Y, SensorManager.AXIS_MINUS_X)
            Surface.ROTATION_180 -> Pair(SensorManager.AXIS_MINUS_X, SensorManager.AXIS_MINUS_Y)
            Surface.ROTATION_270 -> Pair(SensorManager.AXIS_MINUS_Y, SensorManager.AXIS_X)
            else -> Pair(SensorManager.AXIS_X, SensorManager.AXIS_Y)
        }

        SensorManager.remapCoordinateSystem(rotationMatrix, axisX, axisY, remappedMatrix)
        SensorManager.getOrientation(remappedMatrix, orientation)

        val rawDeg = Math.toDegrees(orientation[0].toDouble())
        val normalizedDeg = ((rawDeg % 360.0) + 360.0) % 360.0

        val delta = circularDeltaDeg(lastEmittedHeading, normalizedDeg)
        if (lastEmittedHeading < 0 ||
            delta >= 0.6 ||
            lastAccuracy != lastEmittedAccuracy
        ) {
            lastEmittedHeading = normalizedDeg
            lastEmittedAccuracy = lastAccuracy
            sink.success(
                mapOf(
                    "available" to true,
                    "headingDeg" to normalizedDeg,
                    "accuracy" to lastAccuracy,
                ),
            )
        }
    }

    private fun circularDeltaDeg(a: Double, b: Double): Double {
        if (a < 0) return 360.0
        val diff = abs(((b - a + 540.0) % 360.0) - 180.0)
        return diff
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

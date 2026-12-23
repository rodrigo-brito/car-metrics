package br.com.brito.painel_obd2

import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel

/**
 * Dono do motor Flutter, dividido entre a tela do celular e a do Android Auto. O motor nasce
 * com o primeiro que precisar e morre com o último, o que também solta o adaptador Bluetooth.
 * O outro lado do canal é `lib/car/car_bridge.dart`. Tudo na thread principal.
 */
object CarLink {
    private const val CHANNEL = "painel_obd2/car"

    /** Se o Dart não confirmar que desconectou, o motor é encerrado mesmo assim. */
    private const val RELEASE_TIMEOUT_MS = 3000L

    private val main = Handler(Looper.getMainLooper())
    private val owners = mutableSetOf<Any>()
    private var engine: FlutterEngine? = null
    private var channel: MethodChannel? = null
    private var car: CarListener? = null

    /** Último estado recebido do Dart, para a tela do carro já nascer preenchida. */
    var state: Map<*, *>? = null
        private set

    /** O motor está vivo: há uma tela aberta, no celular ou no carro. */
    val running get() = engine != null

    fun interface CarListener {
        fun onState(state: Map<*, *>)
    }

    fun acquire(context: Context, owner: Any): FlutterEngine {
        owners += owner
        engine?.let { return it }
        val app = context.applicationContext
        val loader = FlutterInjector.instance().flutterLoader()
        loader.startInitialization(app)
        loader.ensureInitializationComplete(app, null)
        val e = FlutterEngine(app) // já registra os plugins
        val ch = MethodChannel(e.dartExecutor.binaryMessenger, CHANNEL)
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "ready" -> result.success(car != null)
                "state" -> {
                    (call.arguments as? Map<*, *>)?.let {
                        state = it
                        car?.onState(it)
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        engine = e
        channel = ch
        e.dartExecutor.executeDartEntrypoint(DartExecutor.DartEntrypoint.createDefault())
        return e
    }

    fun release(owner: Any) {
        if (!owners.remove(owner) || owners.isNotEmpty()) return
        channel?.setMethodCallHandler(null)
        channel = null
        engine?.destroy()
        engine = null
        state = null
    }

    fun carConnected(context: Context, listener: CarListener) {
        car = listener
        acquire(context, listener)
        channel?.invokeMethod("carOn", null)
    }

    fun carDisconnected(listener: CarListener) {
        if (car !== listener) {
            release(listener)
            return
        }
        car = null
        // espera o Dart desconectar do adaptador antes de derrubar o motor
        val done = Runnable { release(listener) }
        val phoneOpen = owners.any { it !== listener }
        channel?.invokeMethod("carOff", phoneOpen, object : MethodChannel.Result {
            override fun success(result: Any?) = done.run()
            override fun error(code: String, message: String?, details: Any?) = done.run()
            override fun notImplemented() = done.run()
        })
        main.postDelayed(done, RELEASE_TIMEOUT_MS)
    }

    fun reconnect() {
        channel?.invokeMethod("reconnect", null)
    }

    /** Procura adaptadores (alguns segundos). [done] recebe `devices` e `empty`, ou `error`. */
    fun scan(done: (Map<*, *>) -> Unit) {
        val ch = channel ?: return done(emptyMap<String, Any>())
        ch.invokeMethod("scan", null, object : MethodChannel.Result {
            override fun success(result: Any?) = done(result as? Map<*, *> ?: emptyMap<String, Any>())
            override fun error(code: String, message: String?, details: Any?) = done(mapOf("error" to (message ?: code)))
            override fun notImplemented() = done(emptyMap<String, Any>())
        })
    }

    /** Conecta no escolhido, que vira o padrão se funcionar. */
    fun choose(id: String, name: String) {
        channel?.invokeMethod("choose", mapOf("id" to id, "name" to name))
    }
}

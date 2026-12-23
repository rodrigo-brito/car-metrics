package br.com.brito.painel_obd2

import android.content.Context
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Usa o mesmo motor Flutter da tela do carro, para haver uma só conexão com o adaptador. */
class MainActivity : FlutterActivity() {
    private companion object {
        const val SCREEN_CHANNEL = "painel_obd2/screen"

        /** O motor sobrevive à tela (Android Auto): ao recriá-la, o pedido continua valendo. */
        var keepOn = false
    }

    override fun provideFlutterEngine(context: Context): FlutterEngine = CarLink.acquire(context, this)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SCREEN_CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "keepOn") {
                keepOn = call.arguments == true
                applyKeepOn()
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
        applyKeepOn()
    }

    private fun applyKeepOn() {
        val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        if (keepOn) window.addFlags(flag) else window.clearFlags(flag)
    }

    override fun onDestroy() {
        super.onDestroy()
        CarLink.release(this)
        // o motor morreu sem o Dart avisar que fechou o painel
        if (!CarLink.running) keepOn = false
    }
}

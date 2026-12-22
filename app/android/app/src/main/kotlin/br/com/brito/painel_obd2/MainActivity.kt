package br.com.brito.painel_obd2

import android.content.Context
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/** Usa o mesmo motor Flutter da tela do carro, para haver uma só conexão com o adaptador. */
class MainActivity : FlutterActivity() {
    override fun provideFlutterEngine(context: Context): FlutterEngine = CarLink.acquire(context, this)

    override fun onDestroy() {
        super.onDestroy()
        CarLink.release(this)
    }
}

package br.com.brito.painel_obd2

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Typeface
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

/**
 * Desenhos do painel para o Android Auto, que só aceita imagens prontas dentro dos modelos dele.
 * As cores vêm do tema escolhido no celular ([Look]); os velocímetros
 * esportivos ficam em [SportDials]. Cada desenho tem fundo
 * escuro próprio: o Android Auto pode informar tema claro e ainda assim mostrar a tela escura.
 */
object PainelArt {
    // arco aberto embaixo, como no celular: 0° fica às 3 horas
    private const val START = 120f
    private const val SPAN = 300f

    // o Android Auto reduz a imagem ao lado das linhas para uns 300 px
    private const val GAUGE_PX = 400
    private const val DIAL_PX = 192
    private const val BIG_PX = 320

    private val ok = Color.rgb(0, 255, 66)
    private val warn = Color.rgb(255, 165, 0)
    private val bad = Color.rgb(255, 48, 48)

    private val upright = Typeface.create("sans-serif-condensed", Typeface.BOLD)
    private val slanted = Typeface.create("sans-serif-condensed", Typeface.BOLD_ITALIC)
    private val Look.bold get() = if (italic) slanted else upright

    private fun Look.level(name: String): Int = when (name) {
        "accent" -> accent
        "ok" -> ok
        "warn" -> warn
        "bad" -> bad
        else -> muted
    }

    /** Velocímetro com conta-giros, no desenho do tema. */
    fun gauge(g: Gauge, look: Look = Look()): Bitmap = bitmap(GAUGE_PX, GAUGE_PX) { c ->
        c.save()
        c.translate(GAUGE_PX / 2f, GAUGE_PX / 2f)
        c.scale(GAUGE_PX / 200f, GAUGE_PX / 200f)
        val done = SportDials(c, look, g).draw()
        c.restore()
        if (!done) classicGauge(c, g, look)
    }

    /** Arco de rpm em gradiente, marcas a cada 1000 rpm e a velocidade no centro. */
    private fun classicGauge(c: Canvas, g: Gauge, look: Look) = with(look) {
        val size = GAUGE_PX.toFloat()
        c.drawCircle(size / 2, size / 2, size / 2, fill(bg))
        val mid = size / 2
        val thick = mid * 12 / 77
        val box = RectF(thick / 2, thick / 2, size - thick / 2, size - thick / 2)
        val arc = stroke(track, thick)
        c.drawArc(box, START, SPAN, false, arc)
        val end = g.rpmPart * SPAN
        var a = 0f
        while (a < end) {
            arc.color = look.rpmColor(a / SPAN)
            c.drawArc(box, START + a, min(10f, end - a) + 0.6f, false, arc)
            a += 10f
        }
        val inner = mid - thick
        for (k in 0..7) {
            val ang = Math.toRadians((START + k * SPAN / 7).toDouble())
            val x = cos(ang).toFloat()
            val y = sin(ang).toFloat()
            c.drawLine(
                mid + x * (inner - 5), mid + y * (inner - 5), mid + x * (inner - 17), mid + y * (inner - 17),
                stroke(if (k >= 6) bad else muted, 4f),
            )
        }
        text(c, g.speed, mid, size * 0.42f, size * 0.36f, size * 0.60f, txt, bold)
        text(c, "km/h", mid, size * 0.62f, size * 0.09f, size * 0.5f, muted)
        text(c, "${g.rpm} rpm", mid, size * 0.75f, size * 0.105f, size * 0.5f, if (g.rpmHigh) bad else txt, bold)
    }

    /** Cartão das linhas ao lado do velocímetro: faixa colorida e o número, o maior que couber. */
    fun card(value: String, level: String, look: Look = Look()): Bitmap = bitmap(DIAL_PX, DIAL_PX) { c ->
        val size = DIAL_PX.toFloat()
        c.clipPath(Path().apply { addRoundRect(RectF(0f, 0f, size, size), 28f, 28f, Path.Direction.CW) })
        c.drawColor(look.bg)
        c.drawRect(0f, 0f, 16f, size, fill(look.level(level)))
        text(c, value, size / 2 + 8, size / 2, size * 0.66f, size * 0.86f, look.txt, look.bold)
    }

    /**
     * Mostrador grande, com rótulo e unidade dentro: faz par com o velocímetro.
     * [part] vai de 0 a 1, ou de -1 a 1 a partir do topo se [centered]; null = arco vazio.
     */
    fun bigDial(
        label: String, value: String, unit: String, level: String, part: Float?, centered: Boolean, look: Look = Look(),
    ): Bitmap =
        bitmap(BIG_PX, BIG_PX) { c ->
            val size = BIG_PX.toFloat()
            look.ring(c, size, size * 0.07f, level, part, centered)
            text(c, label, size / 2, size * 0.26f, size * 0.105f, size * 0.60f, look.muted)
            text(c, value, size / 2, size * 0.51f, size * 0.36f, size * 0.74f, look.txt, look.bold)
            text(c, unit, size / 2, size * 0.76f, size * 0.105f, size * 0.45f, look.muted)
        }

    /** Mostrador só com o número, para carros sem o formato em blocos. [part] como em [bigDial]. */
    fun dial(
        value: String, level: String, part: Float?, centered: Boolean, look: Look = Look(),
    ): Bitmap = bitmap(DIAL_PX, DIAL_PX) { c ->
        val size = DIAL_PX.toFloat()
        look.ring(c, size, size * 0.09f, level, part, centered)
        text(c, value, size / 2, size / 2, size * 0.46f, size * 0.70f, look.txt, look.bold)
    }

    private fun Look.ring(c: Canvas, size: Float, thick: Float, level: String, part: Float?, centered: Boolean) {
        c.drawCircle(size / 2, size / 2, size / 2, fill(bg))
        val box = RectF(thick / 2, thick / 2, size - thick / 2, size - thick / 2)
        c.drawArc(box, START, SPAN, false, stroke(track, thick))
        val arc = stroke(level(level), thick)
        when {
            part == null -> {}
            centered -> {
                c.drawArc(box, 270f, part * SPAN / 2, false, arc)
                c.drawLine(size / 2, 0f, size / 2, thick * 1.4f, stroke(txt, 4f))
            }
            else -> c.drawArc(box, START, part * SPAN, false, arc)
        }
    }

    private fun Look.rpmColor(t: Float): Int = when {
        t < 0.55f -> mix(accent, ok, t / 0.55f)
        t < 0.8f -> mix(ok, warn, (t - 0.55f) / 0.25f)
        else -> mix(warn, bad, (t - 0.8f) / 0.2f)
    }

    /** Texto centrado em ([x], [y]); encolhe se passar de [room]. */
    private fun text(
        c: Canvas, s: String, x: Float, y: Float, px: Float, room: Float, ink: Int, face: Typeface? = null,
    ) {
        val p = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = ink
            typeface = face
            textAlign = Paint.Align.CENTER
            textSize = px
        }
        val w = p.measureText(s)
        if (w > room) p.textSize *= room / w
        c.drawText(s, x, y - (p.ascent() + p.descent()) / 2, p)
    }

    private inline fun bitmap(w: Int, h: Int, draw: (Canvas) -> Unit): Bitmap =
        Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888).also { draw(Canvas(it)) }
}

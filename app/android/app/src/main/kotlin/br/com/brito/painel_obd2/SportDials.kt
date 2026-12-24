package br.com.brito.painel_obd2

import android.graphics.BlurMaskFilter
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Typeface
import kotlin.math.cos
import kotlin.math.pow
import kotlin.math.sin

/**
 * Os mostradores esportivos, num quadro de -100 a 100 nos dois eixos (quem chama posiciona e
 * amplia o Canvas). Mesmas medidas e cores de `sport_dials.dart`: mudou lá, mude aqui.
 */
class SportDials(private val c: Canvas, private val look: Look, private val g: Gauge) {
    private val bold: Typeface =
        Typeface.create("sans-serif-condensed", if (look.italic) Typeface.BOLD_ITALIC else Typeface.BOLD)
    private val plain: Typeface = Typeface.create("sans-serif-condensed", Typeface.NORMAL)

    /** false = tema sem desenho próprio (o clássico, ou um id desconhecido). */
    fun draw(): Boolean {
        when (look.id) {
            "track" -> track()
            "formula" -> formula()
            "neon" -> neon()
            "retro" -> retro()
            "clubsport" -> clubsport()
            else -> return false
        }
        return true
    }

    private fun track() {
        val red = ink(0xFF2A2A)
        val ink = ink(0xF4F4F6)
        fun at(rpm: Float) = 135 + 270 * rpm / 7000
        c.drawCircle(0f, 0f, 98f, fill(ink(0x141418)))
        c.drawCircle(0f, 0f, 97f, stroke(ink(0x3A3A42), 2f))
        arc(90f, at(6000f), at(7000f), red, 8f)
        for (v in 0..7000 step 250) {
            val major = v % 1000 == 0
            val color = if (v < 6000) ink else if (major) Color.WHITE else red
            tick(at(v.toFloat()), if (major) 78f else 86f, 94f, color, if (major) 3f else 1.2f)
        }
        for (k in 0..7) {
            val a = at(k * 1000f)
            text("$k", px(66f, a), py(66f, a), 17f, if (k >= 6) ink(0xFF4A4A) else ink)
        }
        needle(135 + 270 * g.rpmPart, 40f, 90f, 3.6f, red)
        c.drawCircle(0f, 0f, 46f, fill(ink(0x0A0A0C)))
        c.drawCircle(0f, 0f, 46f, stroke(red, 2.5f))
        text(g.speed, 0f, -5f, 50f, Color.WHITE, room = 80f)
        text("km/h", 0f, 25f, 11f, look.muted, plain)
        text("${g.rpm} rpm", 0f, 80f, 13f, ink)
    }

    private fun formula() {
        val face = ink(0x0C1424)
        val red = ink(0xFF3030)
        val box = RectF(-98f, -82f, 98f, 82f)
        c.drawRoundRect(box, 14f, 14f, fill(face))
        c.drawRoundRect(box, 14f, 14f, stroke(ink(0x24385E), 2f))
        for (k in 0 until 15) {
            val color = if (k < 7) ink(0x19E068) else if (k < 12) red else ink(0x3D8BFF)
            val on = g.rpmPart * 7000 >= 2000 + 335 * k
            c.drawCircle(-84 + 12f * k, -64f, 4.8f, fill(if (on) color else mix(color, face, 0.8f)))
        }
        text(g.speed, 0f, -5f, 92f, Color.WHITE, room = 170f)
        text("km/h", 0f, 41f, 13f, look.muted, plain)
        c.drawRoundRect(RectF(-88f, 54f, 88f, 73f), 3f, 3f, fill(ink(0x182640)))
        c.drawRoundRect(RectF(-88f, 54f, -88 + 176 * g.rpmPart, 73f), 3f, 3f, fill(ink(0x2A6FDB)))
        c.drawRect(-88 + 176 * 6 / 7f, 75f, 88f, 77.5f, fill(red))
        text("RPM", -81f, 63.5f, 11f, Color.WHITE, align = Paint.Align.LEFT)
        text(g.rpm, 81f, 63.5f, 14f, Color.WHITE, align = Paint.Align.RIGHT)
    }

    private fun neon() {
        c.drawCircle(0f, 0f, 98f, fill(ink(0x0E0620)))
        val n = 60
        for (k in 0 until n) {
            val t = (k + 0.5f) / n
            val a = 120 + 300 * t
            val redline = t >= 6 / 7f
            if (t > g.rpmPart) {
                tick(a, 78f, 95f, if (redline) ink(0x55152F) else ink(0x2C1B4E), 4.4f)
                continue
            }
            val color = if (redline) ink(0xFF3355) else mix(ink(0x22E6FF), ink(0xFF4FD8), t * 7 / 6)
            val glow = stroke(color, 7f).apply {
                alpha = 128
                maskFilter = BlurMaskFilter(8f, BlurMaskFilter.Blur.NORMAL)
            }
            c.drawLine(px(78f, a), py(78f, a), px(95f, a), py(95f, a), glow)
            tick(a, 78f, 95f, color, 4.4f)
        }
        arc(71f, 120f, 420f, ink(0x7A4DFF), 1.4f)
        text(g.speed, 0f, -10f, 64f, Color.WHITE, room = 125f)
        text("km/h", 0f, 28f, 13f, look.muted, plain)
        text("${g.rpm} rpm", 0f, 50f, 15f, ink(0xFF8BE6))
    }

    private fun retro() {
        val face = ink(0x06100E)
        val box = RectF(-98f, -90f, 98f, 90f)
        c.drawRoundRect(box, 8f, 8f, fill(face))
        c.drawRoundRect(box, 8f, 8f, stroke(look.track, 2f))
        val n = 28
        for (k in 0 until n) {
            val t = (k + 1f) / n
            val h = 12 + 54 * t.pow(0.6f)
            val color = if (k < 22) look.accent else if (k < 24) ink(0xFFB020) else ink(0xFF4030)
            val x = -89 + k * 6.4f
            c.drawRect(x, -14 - h, x + 4.8f, -14f, fill(if (t <= g.rpmPart) color else mix(color, face, 0.84f)))
        }
        for (k in 0..7) text("$k", -86 + k * 24.6f, -6f, 9f, if (k >= 6) ink(0xFF6A5C) else look.muted)
        g.speed.padStart(3).take(3).forEachIndexed { i, digit -> sevenSegments(digit, -72 + i * 42f, 6f) }
        text("km/h", 72f, 58f, 14f, look.muted, plain)
        text("${g.rpm} rpm", 0f, 79f, 12f, look.accent)
    }

    private fun sevenSegments(digit: Char, x0: Float, y0: Float) {
        val w = 34f
        val h = 62f
        val t = 7f
        val flat = mapOf('a' to 0f, 'g' to h / 2 - t / 2, 'd' to h - t)
        val upright = mapOf('f' to (0f to 0f), 'b' to (w - t to 0f), 'e' to (0f to h / 2), 'c' to (w - t to h / 2))
        val lit = SEGMENTS[digit] ?: ""
        fun shape(name: Char, vararg p: Float) {
            val path = Path()
            for (i in p.indices step 2) {
                val y = y0 + p[i + 1]
                val x = x0 + p[i] - (y - 37) * 0.1f // levemente inclinado
                if (i == 0) path.moveTo(x, y) else path.lineTo(x, y)
            }
            path.close()
            c.drawPath(path, fill(if (name in lit) look.accent else ink(0x0D231F)))
        }
        fun segment(name: Char) {
            flat[name]?.let { y ->
                shape(
                    name, t * 0.6f, y + t / 2, t, y, w - t, y, w - t * 0.6f, y + t / 2, w - t, y + t, t, y + t,
                )
            }
            upright[name]?.let { (x, y) ->
                shape(
                    name, x + t / 2, y + t * 0.6f, x + t, y + t, x + t, y + h / 2 - t / 2,
                    x + t / 2, y + h / 2 - t * 0.1f, x, y + h / 2 - t / 2, x, y + t,
                )
            }
        }
        // apagados primeiro, para os acesos ficarem por cima
        "abcdefg".filter { it !in lit }.forEach(::segment)
        lit.forEach(::segment)
    }

    private fun clubsport() {
        val ink = ink(0x17181B)
        fun at(speed: Int) = 135 + 270 * speed / 240f
        c.drawCircle(0f, 0f, 98f, fill(ink(0xF3F1EC)))
        c.drawCircle(0f, 0f, 96.5f, stroke(ink(0xB9B7B2), 3f))
        for (v in 0..240 step 10) {
            val major = v % 20 == 0
            tick(at(v), if (major) 80f else 86f, 92f, ink, if (major) 3f else 1.4f)
            if (major) text("$v", px(67f, at(v)), py(67f, at(v)), 13f, ink)
        }
        needle(135 + 270 * g.speedPart, 44f, 88f, 3.4f, ink(0xE5380B))
        c.drawCircle(0f, 0f, 50f, fill(ink))
        arc(45f, 135f, 405f, ink(0x3A3C42), 6f)
        arc(45f, 135 + 270 * 6 / 7f, 405f, ink(0x7A1F14), 6f)
        arc(45f, 135f, 135 + 270 * g.rpmPart, ink(0xFF5A1F), 6f)
        text(g.speed, 0f, -4f, 42f, Color.WHITE, room = 74f)
        text("km/h", 0f, 22f, 10f, look.muted, plain)
        text("${g.rpm} rpm", 0f, 80f, 13f, ink)
    }

    private fun ink(rgb: Int) = rgb or (0xFF shl 24)
    private fun px(r: Float, deg: Float) = r * cos(Math.toRadians(deg.toDouble())).toFloat()
    private fun py(r: Float, deg: Float) = r * sin(Math.toRadians(deg.toDouble())).toFloat()

    private fun tick(deg: Float, from: Float, to: Float, color: Int, width: Float) =
        c.drawLine(px(from, deg), py(from, deg), px(to, deg), py(to, deg), stroke(color, width))

    private fun arc(r: Float, from: Float, to: Float, color: Int, width: Float) =
        c.drawArc(RectF(-r, -r, r, r), from, to - from, false, stroke(color, width))

    private fun needle(deg: Float, from: Float, to: Float, halfWidth: Float, color: Int) {
        c.save()
        c.rotate(deg)
        val path = Path().apply {
            moveTo(from, -halfWidth)
            lineTo(to, -0.8f)
            lineTo(to, 0.8f)
            lineTo(from, halfWidth)
            close()
        }
        c.drawPath(path, fill(color))
        c.restore()
    }

    /** Texto com o meio dos números em [y]; encolhe se passar de [room]. */
    private fun text(
        s: String, x: Float, y: Float, size: Float, color: Int, face: Typeface = bold,
        room: Float = Float.MAX_VALUE, align: Paint.Align = Paint.Align.CENTER,
    ) {
        val p = fill(color).apply {
            typeface = face
            textAlign = align
            textSize = size
            isSubpixelText = true
        }
        val w = p.measureText(s)
        if (w > room) p.textSize = size * room / w
        c.drawText(s, x, y + p.textSize * 0.355f, p)
    }

    private companion object {
        val SEGMENTS = mapOf(
            '0' to "abcdef", '1' to "bc", '2' to "abged", '3' to "abgcd", '4' to "fgbc",
            '5' to "afgcd", '6' to "afgedc", '7' to "abc", '8' to "abcdefg", '9' to "abcdfg", '-' to "g",
        )
    }
}

/** Leitura do velocímetro: textos prontos e as frações (0 a 1) de rpm até 7000 e velocidade até 240. */
data class Gauge(
    val speed: String, val rpm: String, val rpmPart: Float, val speedPart: Float = 0f, val rpmHigh: Boolean = false,
)

/** Cores do tema escolhido no celular. O padrão é o clássico, um pouco mais claro que no celular. */
data class Look(
    val id: String = "classic",
    val bg: Int = Color.BLACK,
    val track: Int = Color.rgb(52, 56, 58),
    val txt: Int = Color.rgb(247, 243, 247),
    val muted: Int = Color.rgb(170, 168, 170),
    val accent: Int = Color.rgb(0, 255, 255),
    val italic: Boolean = false,
) {
    companion object {
        /** Do mapa `theme` de `car_snapshot.dart`. */
        fun of(m: Map<*, *>?): Look {
            val id = m?.get("id") as? String ?: return Look()
            if (id == "classic") return Look()
            fun color(key: String) = (m[key] as Number).toInt()
            return Look(
                id, color("bg"), color("track"), color("txt"), color("muted"), color("accent"), m["italic"] == true,
            )
        }
    }
}

/** Mistura de [a] para [b]. */
internal fun mix(a: Int, b: Int, t: Float): Int {
    fun ch(x: Int, y: Int) = (x + (y - x) * t).toInt()
    return Color.rgb(
        ch(Color.red(a), Color.red(b)), ch(Color.green(a), Color.green(b)), ch(Color.blue(a), Color.blue(b)),
    )
}

internal fun fill(ink: Int) = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = ink }

internal fun stroke(ink: Int, width: Float) = fill(ink).apply {
    style = Paint.Style.STROKE
    strokeWidth = width
}

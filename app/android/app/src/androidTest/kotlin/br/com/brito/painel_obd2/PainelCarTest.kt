package br.com.brito.painel_obd2

import android.content.Intent
import android.content.res.Configuration
import androidx.car.app.HandshakeInfo
import androidx.car.app.model.GridSection
import androidx.car.app.model.ListTemplate
import androidx.car.app.model.PaneTemplate
import androidx.car.app.model.SectionedItemTemplate
import androidx.car.app.model.TabTemplate
import androidx.car.app.testing.SessionController
import androidx.car.app.testing.TestCarContext
import androidx.lifecycle.Lifecycle
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith

/** Sessão do Android Auto com o motor Flutter de verdade e nenhuma tela aberta no celular. */
@RunWith(AndroidJUnit4::class)
class PainelCarTest {
    private val inst = InstrumentationRegistry.getInstrumentation()

    private fun waitFor(what: String, cond: () -> Boolean) {
        val end = System.currentTimeMillis() + 10_000 // o Google exige conteúdo em até 10 s
        while (System.currentTimeMillis() < end) {
            var ok = false
            inst.runOnMainSync { ok = cond() }
            if (ok) return
            Thread.sleep(100)
        }
        throw AssertionError("tempo esgotado: $what")
    }

    @Test
    fun sessaoSemTelaRecebeDadosDoDartELiberaOMotor() {
        lateinit var session: SessionController
        lateinit var ctx: TestCarContext
        inst.runOnMainSync {
            assertNull(CarLink.state)
            ctx = TestCarContext.createCarContext(inst.targetContext)
            ctx.updateHandshakeInfo(HandshakeInfo("host.de.teste", 8))
            session = SessionController(PainelSession(), ctx, Intent())
            session.moveToState(Lifecycle.State.RESUMED)
        }
        waitFor("estado vindo do Dart") { CarLink.state != null }
        inst.runOnMainSync {
            val screen = ctx.getCarService(androidx.car.app.ScreenManager::class.java).top as PainelScreen
            val t = screen.onGetTemplate() as TabTemplate
            assertEquals(3, t.tabs.size)
            assertNotNull(t.tabContents)
            // toda aba precisa passar na validação da biblioteca
            for (id in listOf("drive", "engine", "status")) {
                t.tabCallbackDelegate.sendTabSelected(id, object : androidx.car.app.OnDoneCallback {})
            }
        }
        inst.waitForIdleSync()
        inst.runOnMainSync { session.moveToState(Lifecycle.State.DESTROYED) }
        waitFor("motor liberado ao sair do carro") { CarLink.state == null }
    }

    private fun item(t: String, v: String, pct: Double?) =
        mapOf("title" to t, "value" to v, "unit" to "u", "level" to "ok", "pct" to pct, "centered" to false)

    private val sample = mapOf(
        "needsSetup" to false,
        "gauge" to mapOf("speed" to "88", "rpm" to "2500", "rpmPart" to 0.36, "speedPart" to 0.37, "rpmHigh" to false),
        "drive" to List(7) { item("d$it", "14.1", null) },
        "engine" to List(6) { item("e$it", "+2.5", if (it == 0) null else 0.4) },
        "engineExtra" to List(2) { item("x$it", "92", 0.5) },
        "status" to List(4) { mapOf("title" to "s$it", "text" to "x") },
    )

    /** Tela num carro com a versão [api] e a área útil dada, em dp. */
    private fun screen(api: Int, w: Int, h: Int): PainelScreen {
        val config = Configuration(inst.targetContext.resources.configuration).apply {
            screenWidthDp = w
            screenHeightDp = h
        }
        val ctx = TestCarContext.createCarContext(inst.targetContext.createConfigurationContext(config))
        ctx.updateHandshakeInfo(HandshakeInfo("host.de.teste", api))
        return PainelScreen(ctx).apply { onState(sample) }
    }

    private fun PainelScreen.tabs() = onGetTemplate() as TabTemplate
    private fun PainelScreen.content() = tabs().tabContents.template
    private fun PainelScreen.blocks() =
        ((content() as SectionedItemTemplate).sections.single() as GridSection).itemsDelegate.size

    @Test
    fun quantidadeDeMostradoresPreencheATela() = inst.runOnMainSync {
        assertEquals(6, screen(8, 770, 700).blocks()) // 1280x720
        assertEquals(8, screen(8, 1192, 1056).blocks()) // 1920x1080
        assertEquals(4, screen(8, 800, 400).blocks()) // 800x480
        assertEquals(3, screen(8, 770, 480).blocks()) // tela larga dividida
        // carro antigo: velocímetro e no máximo quatro linhas
        val pane = (screen(6, 800, 400).content() as PaneTemplate).pane
        assertNotNull(pane.image)
        assertEquals(4, pane.rows.size)
    }

    /** Com menos lugar, saem as últimas: as primeiras são as que a pessoa pôs no alto do painel. */
    @Test
    fun telaBaixaUsaAsMetricasNaOrdemEscolhida() = inst.runOnMainSync {
        fun texts(w: Int, h: Int) =
            ((screen(8, w, h).content() as SectionedItemTemplate).sections.single() as GridSection)
                .let { s -> gridTitles(s) }
        assertEquals(listOf("d4", "d1", "d6", "s1"), texts(800, 400))
        assertEquals(listOf("d3", "d1", "d4"), texts(770, 480))
    }

    private fun gridTitles(section: GridSection): List<String> {
        val out = mutableListOf<String>()
        section.itemsDelegate.requestItemRange(0, section.itemsDelegate.size - 1, object : androidx.car.app.OnDoneCallback {
            override fun onSuccess(response: androidx.car.app.serialization.Bundleable?) {
                @Suppress("UNCHECKED_CAST")
                out += (response!!.get() as List<androidx.car.app.model.GridItem>).map { it.title.toString() }
            }
        })
        return out
    }

    @Test
    fun seletorDeAdaptadorPassaNaValidacao() = inst.runOnMainSync {
        val status = screen(8, 770, 700).apply {
            tabs().tabCallbackDelegate.sendTabSelected("status", object : androidx.car.app.OnDoneCallback {})
        }
        assertEquals(3, status.tabs().tabs.size)
        // sem motor Flutter a busca termina na hora, vazia
        val ctx = TestCarContext.createCarContext(inst.targetContext)
        val list = AdapterScreen(ctx).onGetTemplate() as ListTemplate
        assertEquals(0, list.singleList!!.items.size)
    }

    @Test
    fun voltaDaOrientacaoParaOVelocimetro() = inst.runOnMainSync {
        val screen = screen(8, 770, 700)
        screen.onState(sample + ("needsSetup" to true))
        assertEquals("status", screen.tabs().activeTabContentId)
        screen.onState(sample)
        assertEquals("drive", screen.tabs().activeTabContentId)
    }

    /** Desenha os casos extremos: sem leitura, número comprido, arco cheio e trim fora da faixa. */
    @Test
    fun desenhosAceitamCasosExtremos() {
        assertNotNull(PainelArt.gauge(Gauge("--", "--", 0f)))
        assertNotNull(PainelArt.gauge(Gauge("188", "7000", 1f, 0.78f, true)))
        assertNotNull(PainelArt.card("--", "muted"))
        assertNotNull(PainelArt.card("14.1", "ok"))
        assertNotNull(PainelArt.bigDial("Média", "--", "km/l", "muted", null, false))
        assertNotNull(PainelArt.bigDial("Trim longo", "-25.0", "%", "bad", -1f, true))
        assertNotNull(PainelArt.dial("--", "muted", null, false))
        assertNotNull(PainelArt.dial("-25.0", "bad", -1f, true))
    }

    /** Salva cada velocímetro em files/temas do app, para comparar com o celular. */
    @Test
    fun cadaTemaTemOProprioVelocimetro() {
        val dir = java.io.File(inst.targetContext.filesDir, "temas").apply { mkdirs() }
        val seen = mutableSetOf<Int>()
        for (id in listOf("classic", "track", "formula", "neon", "retro", "clubsport")) {
            val look = Look(id, italic = id == "track" || id == "formula")
            for (g in listOf(Gauge("--", "--", 0f), Gauge("188", "7000", 1f, 0.78f, true), Gauge("87", "4200", 0.6f, 0.36f))) {
                val art = PainelArt.gauge(g, look)
                java.io.File(dir, "$id-${g.speed}.png").outputStream()
                    .use { art.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, it) }
                if (g.speed == "87") {
                    val pixels = IntArray(art.width * art.height)
                    art.getPixels(pixels, 0, art.width, 0, 0, art.width, art.height)
                    seen += pixels.contentHashCode()
                }
            }
        }
        assertEquals(6, seen.size)
    }
}

package br.com.brito.painel_obd2

import android.graphics.Bitmap
import android.util.LruCache
import androidx.annotation.DrawableRes
import androidx.car.app.CarContext
import androidx.car.app.CarToast
import androidx.car.app.Screen
import androidx.car.app.model.Action
import androidx.car.app.model.CarIcon
import androidx.car.app.model.GridItem
import androidx.car.app.model.GridSection
import androidx.car.app.model.GridTemplate
import androidx.car.app.model.ItemList
import androidx.car.app.model.Pane
import androidx.car.app.model.PaneTemplate
import androidx.car.app.model.ParkedOnlyOnClickListener
import androidx.car.app.model.Row
import androidx.car.app.model.SectionedItemTemplate
import androidx.car.app.model.Tab
import androidx.car.app.model.TabContents
import androidx.car.app.model.TabTemplate
import androidx.car.app.model.Template
import androidx.car.app.versioning.CarAppApiLevels
import androidx.core.graphics.drawable.IconCompat
import androidx.lifecycle.Lifecycle

/**
 * Tela única do Android Auto, com três abas. O texto vem pronto de `car_snapshot.dart`, que
 * mantém títulos e quantidades fixos: só assim atualizar os valores não gasta a cota de telas.
 */
class PainelScreen(carContext: CarContext) : Screen(carContext) {
    private companion object {
        const val DRIVE = "drive"
        const val ENGINE = "engine"
        const val STATUS = "status"
    }

    private var state: Map<*, *>? = CarLink.state
    private var tab = DRIVE
    private var setupShown = false
    private var setupTab = false
    private var lastAlert: String? = null
    private val icons = LruCache<String, CarIcon>(32)

    fun onState(s: Map<*, *>) {
        val changed = s != state
        state = s
        // falta configurar no celular: mostra a orientação, uma vez só
        if (s["needsSetup"] == true && !setupShown) {
            setupShown = true
            setupTab = true
            tab = STATUS
        } else if (s["needsSetup"] == false && setupTab) {
            // resolvido: volta para o painel, se a pessoa não escolheu outra aba
            setupTab = false
            tab = DRIVE
        }
        if (!lifecycle.currentState.isAtLeast(Lifecycle.State.STARTED)) return
        val alert = s["alert"] as? String
        if (alert != null && alert != lastAlert) {
            CarToast.makeText(carContext, alert, CarToast.LENGTH_LONG).show()
        }
        lastAlert = alert
        if (changed) invalidate()
    }

    override fun onGetTemplate(): Template {
        val s = state
            ?: return TabTemplate.Builder(tabCallback).setLoading(true).build()
        return TabTemplate.Builder(tabCallback)
            .setHeaderAction(Action.APP_ICON)
            .addTab(tab(DRIVE, carContext.getString(R.string.car_drive), R.drawable.ic_car_drive))
            .addTab(tab(ENGINE, carContext.getString(R.string.car_engine), R.drawable.ic_car_engine))
            .addTab(tab(STATUS, carContext.getString(R.string.car_status), R.drawable.ic_car_status))
            .setActiveTabContentId(tab)
            .setTabContents(TabContents.Builder(content(s)).build())
            .build()
    }

    private fun content(s: Map<*, *>): Template = when (tab) {
        STATUS -> statusPane(s)
        ENGINE -> if (hasBlocks) engineBlocks(s) else engineGrid(s)
        else -> if (hasBlocks) driveBlocks(s) else drivePane(s)
    }

    /** O formato em blocos grandes só existe em carros com Android Auto mais novo. */
    private val hasBlocks get() = carContext.carAppApiLevel >= CarAppApiLevels.LEVEL_8

    private val tabCallback = object : TabTemplate.TabCallback {
        override fun onTabSelected(tabContentId: String) {
            tab = tabContentId
            setupTab = false
            invalidate()
        }
    }

    private fun tab(id: String, title: String, @DrawableRes icon: Int): Tab =
        Tab.Builder()
            .setContentId(id)
            .setTitle(title)
            .setIcon(CarIcon.Builder(IconCompat.createWithResource(carContext, icon)).build())
            .build()

    /** Tela baixa (800×480): só cabe uma linha de blocos, com espaço para texto embaixo. */
    private val shortScreen get() = carContext.resources.configuration.screenHeightDp in 1 until 560

    /** Numa tela baixa, quantos blocos cabem na linha: 4 em 800 dp, 3 abaixo disso (tela dividida). */
    private val onlyThree get() = carContext.resources.configuration.screenWidthDp < 800

    /** Tela alta e larga (1080p): quatro por linha, então cabem oito mostradores. */
    private val fourPerRow get() = carContext.resources.configuration.screenWidthDp >= 1000

    /** Mostrador e, opcionalmente, um dado secundário escrito embaixo dele. */
    private class Block(val image: CarIcon, val title: String? = null, val text: String? = null)

    private fun driveBlocks(s: Map<*, *>): SectionedItemTemplate {
        val items = items(s, DRIVE)
        if (!shortScreen) {
            // com o velocímetro, duas linhas cheias
            val shown = items.take(if (fourPerRow) 7 else 5)
            return blocks(listOf(Block(gaugeIcon(s))) + shown.map { Block(bigDial(it)) })
        }
        // os nomes são da ordem: a pessoa escolhe as métricas no celular
        val (first, second, third, fourth, fifth) = items
        if (onlyThree) {
            return blocks(
                listOf(
                    withText(gaugeIcon(s), fourth),
                    withText(bigDial(first), second),
                    withText(bigDial(third), fifth),
                ),
            )
        }
        val mil = items(s, STATUS)[1]
        return blocks(
            listOf(
                withText(gaugeIcon(s), fifth),
                withText(bigDial(first), second),
                withText(bigDial(third), items[6]),
                Block(bigDial(fourth), mil["title"] as String, mil["text"] as String),
            ),
        )
    }

    private fun engineBlocks(s: Map<*, *>): SectionedItemTemplate {
        val items = items(s, ENGINE)
        if (!shortScreen) {
            // motor e bateria completam a segunda linha
            val extra = if (fourPerRow) items(s, "engineExtra") else emptyList()
            return blocks((items + extra).map { Block(bigDial(it)) })
        }
        val (load, throttle, intake, map) = items
        val main = listOf(withText(bigDial(load), map), withText(bigDial(throttle), intake))
        val (stft, ltft) = items.drop(4)
        return blocks(
            main + if (onlyThree) listOf(withText(bigDial(stft), ltft)) else listOf(Block(bigDial(stft)), Block(bigDial(ltft))),
        )
    }

    private fun withText(image: CarIcon, item: Map<*, *>) =
        Block(image, item["title"] as String, "${item["value"]} ${item["unit"]}")

    private fun blocks(list: List<Block>): SectionedItemTemplate {
        val section = GridSection.Builder().setItemSize(GridSection.ITEM_SIZE_EXTRA_LARGE)
        for (b in list) {
            val item = GridItem.Builder().setImage(b.image, GridItem.IMAGE_TYPE_LARGE)
            b.title?.let { item.setTitle(it) }
            b.text?.let { item.setText(it) }
            section.addItem(item.build())
        }
        return SectionedItemTemplate.Builder().addSection(section.build()).build()
    }

    private fun bigDial(item: Map<*, *>): CarIcon = icon("big/$item") { look ->
        bigDial(
            item["title"] as String, item["value"] as String, item["unit"] as String, item["level"] as String,
            (item["pct"] as Number?)?.toFloat(), item["centered"] == true, look,
        )
    }

    private fun gaugeIcon(s: Map<*, *>): CarIcon {
        val g = s["gauge"] as Map<*, *>
        return icon("gauge/$g") { look ->
            gauge(
                Gauge(
                    g["speed"] as String, g["rpm"] as String, (g["rpmPart"] as Number).toFloat(),
                    (g["speedPart"] as Number).toFloat(), g["rpmHigh"] == true,
                ),
                look,
            )
        }
    }

    /** Sem os blocos: velocímetro e, ao lado, um cartão por linha. */
    private fun drivePane(s: Map<*, *>): PaneTemplate {
        val pane = Pane.Builder().setImage(gaugeIcon(s))
        // este formato aceita no máximo quatro linhas
        for (item in items(s, DRIVE).take(4)) {
            val value = item["value"] as String
            val level = item["level"] as String
            pane.addRow(
                Row.Builder()
                    .setTitle(item["title"] as String)
                    .addText(item["unit"] as String)
                    .setImage(icon("card/$level/$value") { card(value, level, it) }, Row.IMAGE_TYPE_LARGE)
                    .build(),
            )
        }
        return PaneTemplate.Builder(pane.build()).build()
    }

    private fun engineGrid(s: Map<*, *>): GridTemplate {
        val list = ItemList.Builder()
        for (item in items(s, ENGINE)) {
            val value = item["value"] as String
            val level = item["level"] as String
            val part = (item["pct"] as Number?)?.toFloat()
            val centered = item["centered"] == true
            list.addItem(
                GridItem.Builder()
                    .setTitle(item["title"] as String)
                    .setText(item["unit"] as String)
                    .setImage(
                        icon("dial/$level/$value/$part/$centered") { dial(value, level, part, centered, it) },
                        GridItem.IMAGE_TYPE_LARGE,
                    )
                    .build(),
            )
        }
        return GridTemplate.Builder().setSingleList(list.build()).build()
    }

    private fun statusPane(s: Map<*, *>): PaneTemplate {
        val pane = Pane.Builder()
        for (item in items(s, STATUS)) {
            pane.addRow(Row.Builder().setTitle(item["title"] as String).addText(item["text"] as String).build())
        }
        pane.addAction(Action.Builder().setTitle(carContext.getString(R.string.car_reconnect))
            .setOnClickListener(CarLink::reconnect).build())
        pane.addAction(Action.Builder().setTitle(carContext.getString(R.string.car_adapter))
            .setOnClickListener(ParkedOnlyOnClickListener.create { screenManager.push(AdapterScreen(carContext)) })
            .build())
        return PaneTemplate.Builder(pane.build()).build()
    }

    private fun items(s: Map<*, *>, key: String): List<Map<*, *>> =
        (s[key] as List<*>).map { it as Map<*, *> }

    /** Tema escolhido no celular. */
    private val look get() = Look.of(state?.get("theme") as? Map<*, *>)

    /** Desenha só o que mudou; o resto sai do cache. */
    private fun icon(key: String, draw: PainelArt.(Look) -> Bitmap): CarIcon {
        val look = look
        val themed = "${look.id}/$key"
        return icons.get(themed) ?: CarIcon.Builder(IconCompat.createWithBitmap(PainelArt.draw(look))).build()
            .also { icons.put(themed, it) }
    }
}

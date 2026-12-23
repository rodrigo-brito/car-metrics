package br.com.brito.painel_obd2

import androidx.car.app.CarContext
import androidx.car.app.Screen
import androidx.car.app.constraints.ConstraintManager
import androidx.car.app.model.Action
import androidx.car.app.model.ItemList
import androidx.car.app.model.ListTemplate
import androidx.car.app.model.Row
import androidx.car.app.model.Template

/**
 * Seletor de adaptador, aberto pela aba Status só com o carro parado. Procura uma vez e mostra
 * a lista pronta: atualizá-la durante a busca gastaria a cota de telas do Android Auto. Para
 * procurar de novo, basta voltar e abrir outra vez.
 */
class AdapterScreen(carContext: CarContext) : Screen(carContext) {
    private var result: Map<*, *>? = null

    init {
        CarLink.scan {
            result = it
            invalidate()
        }
    }

    override fun onGetTemplate(): Template {
        val b = ListTemplate.Builder()
            .setTitle(carContext.getString(R.string.car_choose_adapter))
            .setHeaderAction(Action.BACK)
        val r = result ?: return b.setLoading(true).build()
        val limit = carContext.getCarService(ConstraintManager::class.java)
            .getContentLimit(ConstraintManager.CONTENT_LIMIT_TYPE_LIST)
        val list = ItemList.Builder()
        for (d in (r["devices"] as? List<*>).orEmpty().take(limit)) {
            d as Map<*, *>
            val id = d["id"] as String
            val name = d["name"] as String
            list.addItem(
                Row.Builder().setTitle(name).addText(d["detail"] as String)
                    .setOnClickListener {
                        CarLink.choose(id, name)
                        screenManager.pop() // o andamento aparece na aba Status
                    }
                    .build(),
            )
        }
        ((r["error"] ?: r["empty"]) as? String)?.let { list.setNoItemsMessage(it) }
        return b.setSingleList(list.build()).build()
    }
}

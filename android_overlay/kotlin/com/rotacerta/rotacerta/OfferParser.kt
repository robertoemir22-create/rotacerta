package com.rotacerta.rotacerta

import org.json.JSONObject

data class Parsed(
    val valor: Double,
    val km: Double,
    val min: Double,
    val nota: Double?,
    val destino: String
)

data class Result(
    val cor: String,
    val rKm: Double,
    val rHora: Double,
    val lucro: Double,
    val pct: Double
)

/**
 * Le os textos da tela de oferta (Uber, 99, inDrive) e extrai valor, km, minutos e nota.
 * Os apps mudam o layout de tempos em tempos; por isso o parser e tolerante e o app
 * guarda o ultimo texto lido para calibracao (Ajustes > Copiar texto da ultima tela).
 */
object OfferParser {
    private val price =
        Regex("""R\$\s*(\d{1,3}(?:\.\d{3})*,\d{2}|\d+,\d{2})""")
    private val pair = Regex(
        """(\d+)\s*(?:min|minutos?)\s*[\(\-–•·]?\s*(\d+(?:[.,]\d+)?)\s*km""",
        RegexOption.IGNORE_CASE
    )
    private val kmRx = Regex("""(\d+(?:[.,]\d+)?)\s*km""", RegexOption.IGNORE_CASE)
    private val minRx = Regex("""(\d+)\s*(?:min|minutos?)\b""", RegexOption.IGNORE_CASE)
    private val notaRx = Regex("""^[★⭐\s]*([45][.,]\d{1,2})[★⭐\s]*$""")
    private val acceptRx =
        Regex("""aceitar|selecionar|accept|confirmar corrida""", RegexOption.IGNORE_CASE)

    private fun br(s: String): Double =
        s.replace(".", "").replace(',', '.').toDoubleOrNull() ?: 0.0

    private fun dec(s: String): Double =
        s.replace(',', '.').toDoubleOrNull() ?: 0.0

    fun parse(texts: List<String>): Parsed? {
        val joined = texts.joinToString(" | ")
        if (!acceptRx.containsMatchIn(joined)) return null

        // valor: primeiro preco que nao seja bonus ("+ R$ 2,00")
        var valor = 0.0
        for (m in price.findAll(joined)) {
            val ini = m.range.first
            val antes = joined.substring(maxOf(0, ini - 3), ini)
            if (antes.contains('+')) continue
            valor = br(m.groupValues[1])
            if (valor > 0) break
        }
        if (valor <= 0) return null

        var km = 0.0
        var min = 0.0
        val pares = pair.findAll(joined).toList()
        if (pares.size >= 2) {
            // 1o par = ate o passageiro, 2o par = a viagem. O motorista roda os dois.
            km = dec(pares[0].groupValues[2]) + dec(pares[1].groupValues[2])
            min = pares[0].groupValues[1].toDouble() + pares[1].groupValues[1].toDouble()
        } else if (pares.size == 1) {
            km = dec(pares[0].groupValues[2])
            min = pares[0].groupValues[1].toDouble()
        } else {
            val kms = kmRx.findAll(joined).map { dec(it.groupValues[1]) }.toList()
            val mins = minRx.findAll(joined).map { it.groupValues[1].toDouble() }.toList()
            km = kms.take(2).sum()
            min = mins.take(2).sum()
        }
        if (km <= 0) return null

        var nota: Double? = null
        for (t in texts) {
            val m = notaRx.find(t.trim())
            if (m != null) {
                nota = m.groupValues[1].replace(',', '.').toDoubleOrNull()
                if (nota != null) break
            }
        }

        var destino = ""
        for (t in texts) {
            if (t.length >= 15 && t.contains(',') && !t.contains("R$") &&
                !kmRx.containsMatchIn(t) && !acceptRx.containsMatchIn(t)
            ) destino = t
        }
        return Parsed(valor, km, min, nota, destino)
    }

    fun avaliar(c: JSONObject, p: Parsed): Result {
        val rKm = if (p.km > 0) p.valor / p.km else 0.0
        val rHora = if (p.min > 0) p.valor / (p.min / 60.0) else 0.0
        val custoKm = c.optDouble("custoKm", 0.0)
        val lucro = p.valor - p.km * custoKm
        val pct = if (p.valor > 0) lucro / p.valor * 100 else 0.0

        var vermelho = false
        var verde = true
        var n = 0
        if (c.optBoolean("useKm", true)) {
            n++
            if (rKm < c.optDouble("minKm", 1.5)) vermelho = true
            if (rKm < c.optDouble("idealKm", 2.2)) verde = false
        }
        if (c.optBoolean("useHora", false)) {
            n++
            if (rHora < c.optDouble("minHora", 25.0)) vermelho = true
            if (rHora < c.optDouble("idealHora", 40.0)) verde = false
        }
        val nota = p.nota
        if (c.optBoolean("useNota", false) && nota != null) {
            n++
            if (nota < c.optDouble("minNota", 4.7)) {
                vermelho = true
                verde = false
            }
        }
        val cor = when {
            n == 0 -> "amarelo"
            vermelho -> "vermelho"
            verde -> "verde"
            else -> "amarelo"
        }
        return Result(cor, rKm, rHora, lucro, pct)
    }
}

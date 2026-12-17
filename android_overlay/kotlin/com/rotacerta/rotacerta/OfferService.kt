package com.rotacerta.rotacerta

import android.accessibilityservice.AccessibilityService
import android.content.ClipData
import android.content.ClipboardManager
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.media.AudioManager
import android.media.ToneGenerator
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import android.provider.MediaStore
import android.speech.tts.TextToSpeech
import android.view.Display
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.roundToInt

/**
 * Servico de acessibilidade: enxerga a tela da Uber/99/inDrive, calcula o semaforo
 * e desenha o cartao flutuante. Roda independente da tela do RotaCerta estar aberta.
 * A leitura acontece em uma thread propria para nunca travar a tela.
 */
class OfferService : AccessibilityService(), TextToSpeech.OnInitListener {

    companion object {
        @Volatile
        var instance: OfferService? = null

        @Volatile
        var lastText: String = ""

        val PACOTES = mapOf(
            "com.ubercab.driver" to "Uber",
            "com.app99.driver" to "99",
            "com.taxis99.driver" to "99",
            "sinet.startup.inDriver" to "inDrive"
        )
    }

    private lateinit var bgThread: HandlerThread
    private lateinit var bg: Handler
    private val main = Handler(Looper.getMainLooper())
    private var tts: TextToSpeech? = null
    private var ttsPronto = false
    private var tone: ToneGenerator? = null
    private var wm: WindowManager? = null
    private var card: View? = null
    private val sumir = Runnable { removerCartao() }

    @Volatile
    private var agendado = false
    private var ultimaAssinatura = ""
    private var ultimaHora = 0L

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
        bgThread = HandlerThread("rotacerta-leitor")
        bgThread.start()
        bg = Handler(bgThread.looper)
        wm = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        tts = TextToSpeech(this, this)
        try {
            tone = ToneGenerator(AudioManager.STREAM_NOTIFICATION, 90)
        } catch (e: Exception) {
            tone = null
        }
    }

    override fun onInit(status: Int) {
        if (status == TextToSpeech.SUCCESS) {
            val r = tts?.setLanguage(Locale("pt", "BR"))
            ttsPronto = r != TextToSpeech.LANG_MISSING_DATA && r != TextToSpeech.LANG_NOT_SUPPORTED
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        val pkg = event?.packageName?.toString() ?: return
        val nome = PACOTES[pkg] ?: return
        val cfg = Store.config(this)
        val ligado = when (nome) {
            "Uber" -> cfg.optBoolean("appUber", true)
            "99" -> cfg.optBoolean("app99", true)
            else -> cfg.optBoolean("appInDrive", false)
        }
        if (!ligado || agendado) return
        agendado = true
        bg.postDelayed({
            agendado = false
            try {
                varrer()
            } catch (e: Exception) {
                // nunca derrubar o servico por causa de uma tela estranha
            }
        }, 150)
    }

    override fun onInterrupt() {}

    // ------------------------------------------------------------------
    // Leitura (thread de fundo)
    // ------------------------------------------------------------------
    private fun varrer() {
        val raiz = rootInActiveWindow ?: return
        val pkg = raiz.packageName?.toString() ?: return
        val app = PACOTES[pkg] ?: return
        val textos = ArrayList<String>()
        coletar(raiz, textos, 0)
        if (textos.isEmpty()) return
        val junto = textos.joinToString(" | ")
        if (junto.contains("R$")) lastText = junto

        val p = OfferParser.parse(textos) ?: return
        val assinatura = "$app|${p.valor}|${p.km}|${p.min}"
        val agora = System.currentTimeMillis()
        if (assinatura == ultimaAssinatura && agora - ultimaHora < 30_000) return
        ultimaAssinatura = assinatura
        ultimaHora = agora

        val cfg = Store.config(this)
        val r = OfferParser.avaliar(cfg, p)

        val reg = JSONObject()
        reg.put("ts", agora)
        reg.put("app", app)
        reg.put("valor", p.valor)
        reg.put("km", p.km)
        reg.put("min", p.min)
        reg.put("rKm", r.rKm)
        reg.put("rHora", r.rHora)
        reg.put("lucro", r.lucro)
        reg.put("cor", r.cor)
        reg.put("destino", p.destino)
        Store.addOffer(this, reg)

        if (cfg.optBoolean("print", true) && Build.VERSION.SDK_INT >= 30) {
            main.post { tirarPrint(app, p.valor) }
        }
        main.postDelayed({ mostrar(app, p, r, cfg) }, 120)
    }

    @Suppress("DEPRECATION")
    private fun coletar(no: AccessibilityNodeInfo, out: MutableList<String>, nivel: Int) {
        if (nivel > 40 || out.size > 400) return
        val t = no.text?.toString()?.trim()
        if (!t.isNullOrEmpty()) out.add(t)
        val d = no.contentDescription?.toString()?.trim()
        if (!d.isNullOrEmpty() && d != t) out.add(d)
        for (i in 0 until no.childCount) {
            val f = no.getChild(i) ?: continue
            coletar(f, out, nivel + 1)
            if (Build.VERSION.SDK_INT < 33) f.recycle()
        }
    }

    // ------------------------------------------------------------------
    // Cartao flutuante (thread principal)
    // ------------------------------------------------------------------
    private fun dp(v: Int): Int = (v * resources.displayMetrics.density).roundToInt()

    private fun reais(v: Double): String {
        val neg = v < 0
        val cents = Math.abs((v * 100).roundToInt())
        val r = cents / 100
        val c = cents % 100
        val s = if (c == 0) "$r reais" else "$r reais e $c centavos"
        return if (neg) "menos $s" else s
    }

    private fun brl(v: Double) = "R$ " + String.format(Locale("pt", "BR"), "%.2f", v)

    private fun mostrar(app: String, p: Parsed, r: Result, cfg: JSONObject) {
        val gerenciador = wm ?: return
        removerCartao()

        val dalt = cfg.optBoolean("daltonico", false)
        val cor = when (r.cor) {
            "verde" -> if (dalt) 0xFF1E88E5.toInt() else 0xFF22C55E.toInt()
            "vermelho" -> if (dalt) 0xFFD81B60.toInt() else 0xFFEF4444.toInt()
            else -> 0xFFF5B301.toInt()
        }
        val escuro = cfg.optBoolean("dark", true)
        val fs = cfg.optDouble("fontSp", 16.0).toFloat()
        val alfa = (cfg.optDouble("opacity", 0.92) * 255).roundToInt().coerceIn(80, 255)
        val fundo = if (escuro) 0x161A20 else 0xFFFFFF
        val texto = if (escuro) 0xFFFFFFFF.toInt() else 0xFF111111.toInt()

        val raiz = LinearLayout(this)
        raiz.orientation = LinearLayout.VERTICAL
        raiz.setPadding(dp(14), dp(10), dp(14), dp(10))
        val bgd = GradientDrawable()
        bgd.cornerRadius = dp(18).toFloat()
        bgd.setColor((alfa shl 24) or fundo)
        bgd.setStroke(dp(4), cor)
        raiz.background = bgd

        fun linha(txt: String, tam: Float, c: Int, negrito: Boolean = false): TextView {
            val tv = TextView(this)
            tv.text = txt
            tv.textSize = tam
            tv.setTextColor(c)
            if (negrito) tv.setTypeface(null, Typeface.BOLD)
            return tv
        }

        raiz.addView(linha("R$ " + String.format(Locale("pt", "BR"), "%.2f", r.rKm) + " /km", fs * 1.7f, cor, true))
        raiz.addView(linha(brl(p.valor) + "  •  " + brl(r.rHora) + "/h", fs, texto, true))
        val extras = ArrayList<String>()
        if (cfg.optBoolean("showLucro", true)) {
            extras.add("Lucro " + brl(r.lucro) + " (" + r.pct.roundToInt() + "%)")
        }
        if (cfg.optBoolean("showNota", true) && p.nota != null) {
            extras.add("★ " + String.format(Locale("pt", "BR"), "%.2f", p.nota))
        }
        if (extras.isNotEmpty()) raiz.addView(linha(extras.joinToString("   "), fs, texto))
        raiz.addView(
            linha(
                app + "  •  " + String.format(Locale("pt", "BR"), "%.1f", p.km) + " km  •  " + p.min.roundToInt() + " min",
                fs * 0.8f, texto and 0xCCFFFFFF.toInt()
            )
        )

        val botoes = LinearLayout(this)
        botoes.orientation = LinearLayout.HORIZONTAL
        botoes.setPadding(0, dp(6), 0, 0)
        fun botao(rot: String, acao: () -> Unit) {
            val b = linha(rot, fs * 0.85f, texto, true)
            b.setPadding(dp(12), dp(6), dp(12), dp(6))
            val g = GradientDrawable()
            g.cornerRadius = dp(10).toFloat()
            g.setColor(if (escuro) 0x33FFFFFF else 0x22000000)
            b.background = g
            b.setOnClickListener { acao() }
            val lp = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
            lp.rightMargin = dp(8)
            botoes.addView(b, lp)
        }
        if (p.destino.isNotBlank()) botao("Mapa") { abrirMapa(p.destino) }
        val msgs = cfg.optJSONArray("mensagens")
        if (msgs != null && msgs.length() > 0) {
            botao("Msg") {
                val cm = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                cm.setPrimaryClip(ClipData.newPlainText("msg", msgs.optString(0)))
                Toast.makeText(this, "Mensagem copiada", Toast.LENGTH_SHORT).show()
            }
        }
        botao("Fechar") { removerCartao() }
        raiz.addView(botoes)

        val larg = resources.displayMetrics.widthPixels - dp(24)
        val lp = WindowManager.LayoutParams(
            larg,
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        )
        val embaixo = cfg.optString("pos", "top") == "bottom"
        lp.gravity = (if (embaixo) Gravity.BOTTOM else Gravity.TOP) or Gravity.CENTER_HORIZONTAL
        lp.y = if (embaixo) dp(230) else dp(40)
        try {
            gerenciador.addView(raiz, lp)
            card = raiz
        } catch (e: Exception) {
            return
        }
        main.postDelayed(sumir, cfg.optInt("durSec", 8) * 1000L)

        if (cfg.optBoolean("sons", true)) {
            val t = when (r.cor) {
                "verde" -> ToneGenerator.TONE_PROP_ACK
                "vermelho" -> ToneGenerator.TONE_PROP_NACK
                else -> ToneGenerator.TONE_PROP_BEEP
            }
            try {
                tone?.startTone(t, 400)
            } catch (e: Exception) {
            }
        }
        if (cfg.optBoolean("voz", true) && ttsPronto) {
            val ordem = cfg.optJSONArray("vozOrdem")
            val partes = ArrayList<String>()
            val chaves = ArrayList<String>()
            if (ordem != null) for (i in 0 until ordem.length()) chaves.add(ordem.optString(i))
            if (chaves.isEmpty()) chaves.addAll(listOf("valor", "kmValor", "lucro"))
            for (k in chaves) {
                when (k) {
                    "valor" -> partes.add(reais(p.valor))
                    "kmValor" -> partes.add(reais(r.rKm) + " por quilômetro")
                    "horaValor" -> partes.add(reais(r.rHora) + " por hora")
                    "lucro" -> partes.add("lucro de " + reais(r.lucro))
                    "nota" -> if (p.nota != null) partes.add("nota " + String.format(Locale("pt", "BR"), "%.1f", p.nota))
                }
            }
            val corTxt = when (r.cor) {
                "verde" -> "Boa corrida. "
                "vermelho" -> "Corrida ruim. "
                else -> "Corrida mediana. "
            }
            main.postDelayed({
                tts?.speak(corTxt + partes.joinToString(", "), TextToSpeech.QUEUE_FLUSH, null, "oferta")
            }, 450)
        }
    }

    private fun removerCartao() {
        main.removeCallbacks(sumir)
        val v = card ?: return
        try {
            wm?.removeView(v)
        } catch (e: Exception) {
        }
        card = null
    }

    private fun abrirMapa(end: String) {
        try {
            val i = Intent(Intent.ACTION_VIEW, Uri.parse("geo:0,0?q=" + Uri.encode(end)))
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(i)
        } catch (e: Exception) {
        }
    }

    /** Chamado pelo botao "Testar cartao" do app. */
    fun mostrarTeste() {
        val cfg = Store.config(this)
        val p = Parsed(18.50, 7.2, 22.0, 4.93, "Av. Paulista, 1000")
        val r = OfferParser.avaliar(cfg, p)
        main.post { mostrar("Teste", p, r, cfg) }
    }

    // ------------------------------------------------------------------
    // Print automatico (Android 11+). Salva em Imagens/RotaCerta.
    // ------------------------------------------------------------------
    @android.annotation.TargetApi(30)
    private fun tirarPrint(app: String, valor: Double) {
        if (Build.VERSION.SDK_INT < 30) return
        try {
            takeScreenshot(
                Display.DEFAULT_DISPLAY,
                mainExecutor,
                object : AccessibilityService.TakeScreenshotCallback {
                    override fun onSuccess(r: AccessibilityService.ScreenshotResult) {
                        try {
                            val hw = Bitmap.wrapHardwareBuffer(r.hardwareBuffer, r.colorSpace)
                            val bmp = hw?.copy(Bitmap.Config.ARGB_8888, false)
                            r.hardwareBuffer.close()
                            if (bmp != null) bg.post { salvarPrint(bmp, app, valor) }
                        } catch (e: Exception) {
                        }
                    }

                    override fun onFailure(errorCode: Int) {}
                }
            )
        } catch (e: Exception) {
        }
    }

    private fun salvarPrint(bmp: Bitmap, app: String, valor: Double) {
        try {
            val nome = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.US).format(Date()) +
                "_" + app + "_R" + valor.roundToInt() + ".jpg"
            val v = ContentValues()
            v.put(MediaStore.Images.Media.DISPLAY_NAME, nome)
            v.put(MediaStore.Images.Media.MIME_TYPE, "image/jpeg")
            v.put(MediaStore.Images.Media.RELATIVE_PATH, "Pictures/RotaCerta")
            val uri = contentResolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, v) ?: return
            contentResolver.openOutputStream(uri)?.use { bmp.compress(Bitmap.CompressFormat.JPEG, 85, it) }
        } catch (e: Exception) {
        } finally {
            bmp.recycle()
        }
    }

    override fun onDestroy() {
        instance = null
        removerCartao()
        tts?.shutdown()
        tone?.release()
        if (this::bgThread.isInitialized) bgThread.quitSafely()
        super.onDestroy()
    }
}

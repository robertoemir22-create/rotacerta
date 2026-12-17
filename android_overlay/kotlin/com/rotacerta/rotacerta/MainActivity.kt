package com.rotacerta.rotacerta

import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "rotacerta/native")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "saveConfig" -> {
                            Store.saveConfig(this, call.arguments as String)
                            result.success(null)
                        }
                        "isServiceEnabled" -> result.success(servicoLigado())
                        "openAccessibilitySettings" -> {
                            startActivity(
                                Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
                                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            )
                            result.success(null)
                        }
                        "openBatterySettings" -> {
                            try {
                                startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                            } catch (e: Exception) {
                                startActivity(
                                    Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                                        .setData(Uri.parse("package:$packageName"))
                                )
                            }
                            result.success(null)
                        }
                        "testCard" -> {
                            val s = OfferService.instance
                            if (s == null) {
                                result.success(false)
                            } else {
                                s.mostrarTeste()
                                result.success(true)
                            }
                        }
                        "getOffers" -> result.success(Store.offers(this))
                        "clearOffers" -> {
                            Store.clearOffers(this)
                            result.success(null)
                        }
                        "openMap" -> {
                            val end = call.arguments as String
                            startActivity(
                                Intent(Intent.ACTION_VIEW, Uri.parse("geo:0,0?q=" + Uri.encode(end)))
                            )
                            result.success(null)
                        }
                        "getLastText" -> result.success(OfferService.lastText)
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("erro", e.message, null)
                }
            }
    }

    private fun servicoLigado(): Boolean {
        val ativos = Settings.Secure.getString(
            contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false
        val comp = ComponentName(this, OfferService::class.java)
        val longo = comp.flattenToString()
        val curto = comp.flattenToShortString()
        return ativos.split(':').any { it.equals(longo, true) || it.equals(curto, true) }
    }
}

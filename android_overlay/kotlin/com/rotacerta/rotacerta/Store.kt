package com.rotacerta.rotacerta

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

object Store {
    private fun prefs(ctx: Context) =
        ctx.getSharedPreferences("rotacerta_native", Context.MODE_PRIVATE)

    fun saveConfig(ctx: Context, json: String) {
        prefs(ctx).edit().putString("cfg", json).apply()
    }

    fun config(ctx: Context): JSONObject = try {
        JSONObject(prefs(ctx).getString("cfg", "{}") ?: "{}")
    } catch (e: Exception) {
        JSONObject()
    }

    @Synchronized
    fun addOffer(ctx: Context, o: JSONObject) {
        val atual = try {
            JSONArray(prefs(ctx).getString("offers", "[]") ?: "[]")
        } catch (e: Exception) {
            JSONArray()
        }
        val novo = JSONArray()
        novo.put(o)
        var i = 0
        while (i < atual.length() && i < 99) {
            novo.put(atual.get(i))
            i++
        }
        prefs(ctx).edit().putString("offers", novo.toString()).apply()
    }

    @Synchronized
    fun offers(ctx: Context): String = prefs(ctx).getString("offers", "[]") ?: "[]"

    @Synchronized
    fun clearOffers(ctx: Context) {
        prefs(ctx).edit().putString("offers", "[]").apply()
    }
}

package __PKG__

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

/// ডার্ট থেকে আজানের অ্যালার্ম বসায়/বাতিল করে। রিবুটের পর BootReceiver আবার বসায়।
object AdhanScheduler {
    private const val PREFS = "noor_adhan"
    private const val KEY = "items"

    private fun flags() = PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= 23) PendingIntent.FLAG_IMMUTABLE else 0)

    fun handle(ctx: Context, call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "schedule" -> {
                    val items = call.argument<List<Map<String, Any?>>>("items") ?: emptyList()
                    val arr = JSONArray()
                    for (m in items) arr.put(JSONObject(m))
                    ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString(KEY, arr.toString()).apply()
                    scheduleAll(ctx, arr)
                    result.success(true)
                }
                "cancelAll" -> {
                    cancelAll(ctx)
                    result.success(true)
                }
                "playNow" -> {
                    val i = Intent(ctx, AdhanService::class.java).setAction(AdhanService.ACTION_PLAY)
                    i.putExtra("title", "আজান পরীক্ষা")
                    i.putExtra("body", "এটি পরীক্ষামূলক আজান")
                    i.putExtra("raw", call.argument<String>("raw") ?: "adhan")
                    if (Build.VERSION.SDK_INT >= 26) ctx.startForegroundService(i) else ctx.startService(i)
                    result.success(true)
                }
                "status" -> {
                    val sp = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                    val now = System.currentTimeMillis()
                    var count = 0
                    var next = 0L
                    val saved = sp.getString(KEY, null)
                    if (saved != null) {
                        val arr = JSONArray(saved)
                        for (k in 0 until arr.length()) {
                            val at = arr.getJSONObject(k).getLong("at")
                            if (at > now) {
                                count++
                                if (next == 0L || at < next) next = at
                            }
                        }
                    }
                    val m = HashMap<String, Any?>()
                    m["count"] = count
                    m["next"] = next
                    m["lastFire"] = sp.getLong("lastFire", 0L)
                    m["err"] = sp.getString("err", "") ?: ""
                    m["stopWhy"] = sp.getString("stopWhy", "") ?: ""
                    m["stopAt"] = sp.getLong("stopAt", 0L)
                    m["taskRemoved"] = sp.getString("taskRemoved", "") ?: ""
                    result.success(m)
                }
                "surahSet" -> {
                    val m = call.arguments as Map<*, *>
                    val o = JSONObject()
                    o.put("id", (m["id"] as Number).toInt())
                    o.put("hour", (m["hour"] as Number).toInt())
                    o.put("minute", (m["minute"] as Number).toInt())
                    o.put("repeat", m["repeat"] as? Boolean ?: true)
                    o.put("enabled", m["enabled"] as? Boolean ?: true)
                    o.put("title", m["title"] as? String ?: "সুরা তিলাওয়াত")
                    o.put("body", m["body"] as? String ?: "")
                    val items = JSONArray()
                    for (e0 in (m["items"] as? List<*> ?: emptyList<Any>())) {
                        val e = e0 as Map<*, *>
                        val x = JSONObject()
                        x.put("u", e["u"] as? String ?: "")
                        x.put("f", e["f"] as? String ?: "")
                        items.put(x)
                    }
                    o.put("items", items)
                    SurahAlarm.set(ctx, o)
                    result.success(SurahAlarm.nextTrigger(o.getInt("hour"), o.getInt("minute")))
                }
                "surahRemove" -> {
                    SurahAlarm.remove(ctx, (call.argument<Int>("id") ?: -1))
                    result.success(true)
                }
                "stop" -> {
                    val i = Intent(ctx, AdhanService::class.java).setAction(AdhanService.ACTION_STOP)
                    ctx.startService(i)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.error("adhan", e.message, null)
        }
    }

    private fun pi(ctx: Context, id: Int, o: JSONObject?): PendingIntent {
        val i = Intent(ctx, AdhanReceiver::class.java)
        if (o != null) {
            i.putExtra("title", o.optString("title"))
            i.putExtra("body", o.optString("body"))
            i.putExtra("raw", o.optString("raw", "adhan"))
        }
        return PendingIntent.getBroadcast(ctx, id, i, flags())
    }

    fun cancelAll(ctx: Context) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val saved = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY, null) ?: return
        val arr = JSONArray(saved)
        for (k in 0 until arr.length()) {
            val id = arr.getJSONObject(k).getInt("id")
            val p = pi(ctx, id, null)
            am.cancel(p)
            p.cancel()
        }
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().remove(KEY).apply()
    }

    fun scheduleAll(ctx: Context, arr: JSONArray) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val now = System.currentTimeMillis()
        val show = ctx.packageManager.getLaunchIntentForPackage(ctx.packageName)
            ?.let { PendingIntent.getActivity(ctx, 0, it, flags()) }
        for (k in 0 until arr.length()) {
            val o = arr.getJSONObject(k)
            val at = o.getLong("at")
            if (at <= now) continue
            am.setAlarmClock(AlarmManager.AlarmClockInfo(at, show), pi(ctx, o.getInt("id"), o))
        }
    }

    fun rescheduleFromPrefs(ctx: Context) {
        val saved = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY, null) ?: return
        scheduleAll(ctx, JSONArray(saved))
    }
}

class AdhanBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        try {
            AdhanScheduler.rescheduleFromPrefs(context)
            SurahAlarm.rescheduleAll(context)
        } catch (_: Exception) {
        }
    }
}

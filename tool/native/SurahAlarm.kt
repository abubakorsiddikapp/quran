package __PKG__

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

/// সুরা অ্যালার্ম: নির্ধারিত সময়ে পছন্দের সুরার তিলাওয়াত নিজে থেকে বাজায়।
/// প্রতিটি অ্যালার্মের আয়াত-অডিওর তালিকা (ফোনে নামানো ফাইল আগে, না থাকলে ইন্টারনেট লিংক) এখানেই জমা থাকে,
/// তাই অ্যাপ বন্ধ থাকলেও এবং ফোন রিস্টার্টের পরও কাজ করে।
object SurahAlarm {
    private const val PREFS = "noor_surah_alarms"
    private const val KEY = "alarms"

    private fun flags() = PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= 23) PendingIntent.FLAG_IMMUTABLE else 0)

    private fun load(ctx: Context): JSONArray {
        val s = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY, null) ?: return JSONArray()
        return try { JSONArray(s) } catch (_: Exception) { JSONArray() }
    }

    private fun save(ctx: Context, arr: JSONArray) {
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString(KEY, arr.toString()).apply()
    }

    private fun pi(ctx: Context, id: Int): PendingIntent {
        val i = Intent(ctx, SurahAlarmReceiver::class.java).putExtra("alarmId", id)
        return PendingIntent.getBroadcast(ctx, 50000 + id, i, flags())
    }

    fun nextTrigger(hour: Int, minute: Int): Long {
        val c = Calendar.getInstance()
        c.set(Calendar.HOUR_OF_DAY, hour)
        c.set(Calendar.MINUTE, minute)
        c.set(Calendar.SECOND, 0)
        c.set(Calendar.MILLISECOND, 0)
        if (c.timeInMillis <= System.currentTimeMillis() + 1000) c.add(Calendar.DAY_OF_YEAR, 1)
        return c.timeInMillis
    }

    private fun arm(ctx: Context, o: JSONObject) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val id = o.getInt("id")
        if (!o.optBoolean("enabled", true)) {
            am.cancel(pi(ctx, id))
            return
        }
        val at = nextTrigger(o.getInt("hour"), o.getInt("minute"))
        val show = ctx.packageManager.getLaunchIntentForPackage(ctx.packageName)
            ?.let { PendingIntent.getActivity(ctx, 0, it, flags()) }
        am.setAlarmClock(AlarmManager.AlarmClockInfo(at, show), pi(ctx, id))
    }

    /// নতুন/বদলানো অ্যালার্ম সংরক্ষণ ও চালু
    fun set(ctx: Context, o: JSONObject) {
        val arr = load(ctx)
        val out = JSONArray()
        val id = o.getInt("id")
        for (k in 0 until arr.length()) {
            val x = arr.getJSONObject(k)
            if (x.getInt("id") != id) out.put(x)
        }
        out.put(o)
        save(ctx, out)
        arm(ctx, o)
    }

    fun remove(ctx: Context, id: Int) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val p = pi(ctx, id)
        am.cancel(p)
        p.cancel()
        val arr = load(ctx)
        val out = JSONArray()
        for (k in 0 until arr.length()) {
            val x = arr.getJSONObject(k)
            if (x.getInt("id") != id) out.put(x)
        }
        save(ctx, out)
    }

    fun get(ctx: Context, id: Int): JSONObject? {
        val arr = load(ctx)
        for (k in 0 until arr.length()) {
            val x = arr.getJSONObject(k)
            if (x.getInt("id") == id) return x
        }
        return null
    }

    fun rescheduleAll(ctx: Context) {
        val arr = load(ctx)
        for (k in 0 until arr.length()) {
            try { arm(ctx, arr.getJSONObject(k)) } catch (_: Exception) {}
        }
    }

    /// অ্যালার্ম বেজে গেলে: রিপিট হলে আগামীকালের জন্য আবার বসায়, নইলে বন্ধ করে দেয়।
    fun afterFire(ctx: Context, o: JSONObject) {
        if (o.optBoolean("repeat", true)) {
            arm(ctx, o)
        } else {
            o.put("enabled", false)
            val arr = load(ctx)
            val out = JSONArray()
            for (k in 0 until arr.length()) {
                val x = arr.getJSONObject(k)
                out.put(if (x.getInt("id") == o.getInt("id")) o else x)
            }
            save(ctx, out)
        }
    }
}

class SurahAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra("alarmId", -1)
        val o = SurahAlarm.get(context, id) ?: return
        try {
            context.getSharedPreferences("noor_adhan", Context.MODE_PRIVATE).edit()
                .putLong("lastFire", System.currentTimeMillis()).putString("err", "").apply()
        } catch (_: Exception) {
        }
        val svc = Intent(context, AdhanService::class.java)
        svc.action = AdhanService.ACTION_PLAY
        svc.putExtra("title", o.optString("title", "সুরা তিলাওয়াত"))
        svc.putExtra("body", o.optString("body", ""))
        svc.putExtra("playlist", o.optJSONArray("items")?.toString() ?: "[]")
        try {
            if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(svc) else context.startService(svc)
        } catch (e: Exception) {
            try {
                context.getSharedPreferences("noor_adhan", Context.MODE_PRIVATE).edit().putString("err", "surah start: " + e.toString()).apply()
            } catch (_: Exception) {
            }
        }
        SurahAlarm.afterFire(context, o)
    }
}

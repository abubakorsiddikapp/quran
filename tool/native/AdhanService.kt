package __PKG__

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Handler
import android.os.Looper
import android.media.MediaPlayer
import android.os.Build
import android.os.IBinder
import android.os.PowerManager

/// আজান বাজায় ফোরগ্রাউন্ড সার্ভিসে: নোটিফিকেশন টানলে/খুললে থামে না।
/// ইউজার "আজান বন্ধ করুন" চাপলে (বা আজান শেষ হলে) তবেই থামে। অডিও ফোনেই থাকে, নেট লাগে না।
class AdhanService : Service() {
    private var player: MediaPlayer? = null
    private var wake: PowerManager.WakeLock? = null
    private val handler = Handler(Looper.getMainLooper())
    private var watching = false
    private var finished = false
    private var restarts = 0
    private var focusReq: AudioFocusRequest? = null

    // ফোন/সিস্টেম (নোটিফিকেশন শেড খোলা, অন্য অ্যাপ চালু ইত্যাদিতে) আজান থামিয়ে দিলে নিজে থেকেই আবার চালু করে।
    private val watchdog = object : Runnable {
        override fun run() {
            if (!watching || finished) return
            val p = player
            try {
                if (p != null && !p.isPlaying && restarts < 25) {
                    restarts++
                    err("সিস্টেম আজান থামিয়েছিল, আবার চালু ($restarts)")
                    p.start()
                }
            } catch (e: Exception) {
                err("watchdog: " + e.toString())
            }
            handler.postDelayed(this, 700)
        }
    }

    private fun takeFocus() {
        try {
            val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
            if (Build.VERSION.SDK_INT >= 26) {
                val r = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
                    .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build())
                    .setOnAudioFocusChangeListener { change ->
                        // ফোকাস হারালেও আজান থামানো হবে না
                        if (change == AudioManager.AUDIOFOCUS_LOSS || change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT) {
                            try { getSharedPreferences("noor_adhan", Context.MODE_PRIVATE).edit().putString("focus", "ফোকাস হারিয়েছে ($change), তবুও চলছে").apply() } catch (_: Exception) {}
                            try { if (player?.isPlaying == false) player?.start() } catch (_: Exception) {}
                        }
                    }
                    .build()
                focusReq = r
                am.requestAudioFocus(r)
            }
        } catch (_: Exception) {}
    }

    private fun startWatch() {
        finished = false
        restarts = 0
        if (!watching) {
            watching = true
            handler.postDelayed(watchdog, 1500)
        }
    }

    companion object {
        const val ACTION_PLAY = "noor.adhan.PLAY"
        const val ACTION_STOP = "noor.adhan.STOP"
        const val CHANNEL = "adhan_playback_v1"
        const val NOTIF_ID = 7001
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        try { getSharedPreferences("noor_adhan", Context.MODE_PRIVATE).edit().putString("lastCmd", "${intent?.action} flags=$flags at=${System.currentTimeMillis()}").apply() } catch (_: Exception) {}
        if (intent?.action == ACTION_STOP) {
            stopAll("ব্যবহারকারী 'বন্ধ করুন' চেপেছে")
            return START_NOT_STICKY
        }
        val title = intent?.getStringExtra("title") ?: "নামাজের সময় হয়েছে"
        val body = intent?.getStringExtra("body") ?: ""
        val raw = intent?.getStringExtra("raw") ?: "adhan"
        val playlist = intent?.getStringExtra("playlist")
        try {
            val n = buildNotification(title, body)
            if (Build.VERSION.SDK_INT >= 29) {
                startForeground(NOTIF_ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
            } else {
                startForeground(NOTIF_ID, n)
            }
        } catch (e: Exception) {
            // ফোরগ্রাউন্ড শুরু না হলেও অডিও চালানোর চেষ্টা করা হবে
            err("fg: " + e.toString())
        }
        if (playlist != null) startList(playlist) else play(raw)
        return START_NOT_STICKY
    }

    private fun play(raw: String) {
        try {
            player?.release()
            player = null
            val id = resources.getIdentifier(raw, "raw", packageName)
            if (id == 0) {
                err("raw resource missing: " + raw)
                stopAll()
                return
            }
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            wake = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "noor:adhan").apply { acquire(15 * 60 * 1000L) }
            val afd = resources.openRawResourceFd(id)
            val mp = MediaPlayer()
            mp.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build()
            )
            mp.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
            afd.close()
            mp.setOnCompletionListener { m ->
                // সত্যিই শেষ হলো, নাকি মাঝপথে থেমে গেল — কারণ লিখে রাখা হয় (সেটিংসের আজান-পরীক্ষায় দেখা যায়)
                val pos = try { m.currentPosition } catch (_: Exception) { -1 }
                val dur = try { m.duration } catch (_: Exception) { -1 }
                if (dur > 0 && pos in 0 until (dur - 2500) && retried < 3) {
                    retried++
                    err("আগেই শেষ ধরেছিল $pos/$dur, আবার চালু")
                    resumeAdhan(raw, pos)
                } else {
                    stopAll("শেষ হয়েছে $pos/$dur ms")
                }
            }
            mp.setOnErrorListener { m, w, x ->
                val pos = try { m.currentPosition } catch (_: Exception) { 0 }
                err("mp error $w/$x at $pos")
                if (retried < 2) {
                    // মাঝপথে ত্রুটি হলে একই জায়গা থেকে আবার চালানোর চেষ্টা
                    retried++
                    resumeAdhan(raw, pos)
                } else {
                    stopAll("ত্রুটিতে থামল $w/$x at $pos")
                }
                true
            }
            mp.prepare()
            takeFocus()
            mp.start()
            player = mp
            startWatch()
        } catch (e: Exception) {
            err("play: " + e.toString())
            stopAll()
        }
    }

    private var retried = 0

    private fun resumeAdhan(raw: String, pos: Int) {
        try {
            player?.release()
            player = null
            val id = resources.getIdentifier(raw, "raw", packageName)
            val afd = resources.openRawResourceFd(id)
            val mp = MediaPlayer()
            mp.setAudioAttributes(
                AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build()
            )
            mp.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
            afd.close()
            mp.setOnCompletionListener { stopAll("শেষ হয়েছে (পুনরায় চালু হওয়ার পর)") }
            mp.setOnErrorListener { _, w, x -> err("mp error2 $w/$x"); stopAll("ত্রুটিতে থামল (২য়) $w/$x"); true }
            mp.prepare()
            mp.seekTo(pos)
            mp.start()
            player = mp
            startWatch()
        } catch (e: Exception) {
            stopAll("পুনরায় চালু ব্যর্থ: " + e.toString())
        }
    }

    // ---- সুরা অ্যালার্ম: আয়াতের অডিও পরপর বাজায় (ফোনে থাকা ফাইল আগে, নইলে ইন্টারনেট) ----
    private var list: List<Pair<String, String>> = emptyList()
    private var pos = 0
    private var failed = 0

    private fun startList(json: String) {
        try {
            val arr = org.json.JSONArray(json)
            val l = ArrayList<Pair<String, String>>()
            for (k in 0 until arr.length()) {
                val o = arr.getJSONObject(k)
                l.add(Pair(o.optString("u"), o.optString("f")))
            }
            list = l
            pos = 0
            failed = 0
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            try { if (wake?.isHeld == true) wake?.release() } catch (_: Exception) {}
            wake = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "noor:surah").apply { acquire(90 * 60 * 1000L) }
            playNextInList()
        } catch (e: Exception) {
            err("list: " + e.toString())
            stopAll()
        }
    }

    private fun playNextInList() {
        if (pos >= list.size) {
            stopAll()
            return
        }
        val (u, f) = list[pos]
        pos++
        try {
            player?.release()
            player = null
            val mp = MediaPlayer()
            mp.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build()
            )
            val file = if (f.isNotEmpty()) java.io.File(f) else null
            if (file != null && file.exists() && file.length() > 0) mp.setDataSource(file.absolutePath) else mp.setDataSource(u)
            mp.setWakeMode(applicationContext, PowerManager.PARTIAL_WAKE_LOCK)
            mp.setOnPreparedListener { it.start() }
            mp.setOnCompletionListener { playNextInList() }
            mp.setOnErrorListener { _, w, x ->
                failed++
                err("surah item error $w/$x")
                if (failed > 6 && failed >= pos) stopAll() else playNextInList()
                true
            }
            player = mp
            mp.prepareAsync()
        } catch (e: Exception) {
            failed++
            err("surah play: " + e.toString())
            if (failed > 6) stopAll() else playNextInList()
        }
    }

    private fun err(m: String) {
        try {
            getSharedPreferences("noor_adhan", Context.MODE_PRIVATE).edit().putString("err", m).apply()
        } catch (_: Exception) {
        }
    }

    private fun buildNotification(title: String, body: String): Notification {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) {
            val ch = NotificationChannel(CHANNEL, "আজান", NotificationManager.IMPORTANCE_HIGH)
            ch.setSound(null, null)
            ch.enableVibration(false)
            nm.createNotificationChannel(ch)
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= 23) PendingIntent.FLAG_IMMUTABLE else 0)
        val stopPi = PendingIntent.getService(this, 1, Intent(this, AdhanService::class.java).setAction(ACTION_STOP), flags)
        val launch = packageManager.getLaunchIntentForPackage(packageName)
        val openPi = if (launch != null) PendingIntent.getActivity(this, 2, launch, flags) else null
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, CHANNEL) else Notification.Builder(this)
        val icon = resources.getIdentifier("ic_launcher", "mipmap", packageName)
        b.setSmallIcon(if (icon != 0) icon else android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(title)
            .setContentText(body)
            .setOngoing(true)
            .setCategory(Notification.CATEGORY_ALARM)
            .addAction(android.R.drawable.ic_media_pause, "বন্ধ করুন", stopPi)
        if (openPi != null) b.setContentIntent(openPi)
        return b.build()
    }

    private fun stopAll(why: String = "ব্যবহারকারী/সিস্টেম বন্ধ করেছে") {
        finished = true
        watching = false
        handler.removeCallbacks(watchdog)
        try {
            if (Build.VERSION.SDK_INT >= 26) focusReq?.let { (getSystemService(Context.AUDIO_SERVICE) as AudioManager).abandonAudioFocusRequest(it) }
        } catch (_: Exception) {}
        try {
            getSharedPreferences("noor_adhan", Context.MODE_PRIVATE).edit().putString("stopWhy", why).putLong("stopAt", System.currentTimeMillis()).apply()
        } catch (_: Exception) {
        }
        try { player?.stop() } catch (_: Exception) {}
        try { player?.release() } catch (_: Exception) {}
        player = null
        try { if (wake?.isHeld == true) wake?.release() } catch (_: Exception) {}
        wake = null
        if (Build.VERSION.SDK_INT >= 24) stopForeground(Service.STOP_FOREGROUND_REMOVE) else stopForeground(true)
        stopSelf()
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        // অ্যাপ রিসেন্ট থেকে সরালেও আজান বাজতে থাকবে; শুধু কারণ লিখে রাখি
        try { getSharedPreferences("noor_adhan", Context.MODE_PRIVATE).edit().putString("taskRemoved", "অ্যাপ রিসেন্ট থেকে সরানো হয়েছিল").apply() } catch (_: Exception) {}
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        try {
            val sp = getSharedPreferences("noor_adhan", Context.MODE_PRIVATE)
            if (sp.getLong("stopAt", 0L) < System.currentTimeMillis() - 5000) {
                // stopAll ছাড়াই সার্ভিস শেষ — সিস্টেম/ফোনের ব্যাটারি-ম্যানেজার মেরে ফেলেছে
                sp.edit().putString("stopWhy", "সিস্টেম সার্ভিস বন্ধ করেছে (ব্যাটারি/মেমোরি ম্যানেজার)").putLong("stopAt", System.currentTimeMillis()).apply()
            }
        } catch (_: Exception) {}
        try { player?.release() } catch (_: Exception) {}
        player = null
        try { if (wake?.isHeld == true) wake?.release() } catch (_: Exception) {}
        super.onDestroy()
    }
}

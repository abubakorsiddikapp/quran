package __PKG__

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

/// অ্যালার্মের সময় হলে আজানের সার্ভিস চালু করে।
class AdhanReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val svc = Intent(context, AdhanService::class.java)
        svc.action = AdhanService.ACTION_PLAY
        svc.putExtra("title", intent.getStringExtra("title"))
        svc.putExtra("body", intent.getStringExtra("body"))
        svc.putExtra("raw", intent.getStringExtra("raw"))
        try {
            if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(svc) else context.startService(svc)
        } catch (_: Exception) {
        }
    }
}

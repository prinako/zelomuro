// SPDX-License-Identifier: Apache-2.0
package online.prinako.zelomuro.probe

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Binder
import android.os.Build
import android.os.IBinder
import java.util.concurrent.CopyOnWriteArrayList

/**
 * App-side Binder client validating `PROBE_READY` broadcasts strictly by:
 * - Sender permission `android.permission.DUMP`
 * - `sentFromUid == 2000` (Android 14+ when available) & reported UID == 2000
 * - Matching [ProbeProtocol.VERSION]
 * - Matching APK `sourceDir` and `lastUpdateTime`
 * - Constant-time match against the per-session 256-bit `sessionToken`
 */
class ProbeClient(
    private val context: Context,
    private val expectedTokenProvider: () -> String?,
) {
    private val deathToken = Binder()
    private val listeners = CopyOnWriteArrayList<(IProbeService?) -> Unit>()

    @Volatile
    var service: IProbeService? = null
        private set

    @Volatile
    private var receiverRegistered = false

    private val readyReceiver = object : BroadcastReceiver() {
        override fun onReceive(ctx: Context?, intent: Intent?) {
            if (intent?.action != ProbeProtocol.ACTION_READY) return
            val extras = intent.extras ?: return
            val binder = extras.getBinder(ProbeProtocol.EXTRA_BINDER) ?: return
            val protocol = intent.getIntExtra(ProbeProtocol.EXTRA_PROTOCOL, -1)
            val uid = intent.getIntExtra(ProbeProtocol.EXTRA_UID, -1)
            val source = intent.getStringExtra(ProbeProtocol.EXTRA_SOURCE)
            val updatedAt = intent.getLongExtra(ProbeProtocol.EXTRA_UPDATED_AT, -1L)
            val token = intent.getStringExtra(ProbeProtocol.EXTRA_TOKEN)

            if (protocol != ProbeProtocol.VERSION || uid != ProbeProtocol.SHELL_UID) return
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                val senderUid = sentFromUid
                if (senderUid >= 0 && senderUid != ProbeProtocol.SHELL_UID) return
            }

            val appInfo = context.applicationInfo
            val pkgInfo = runCatching { context.packageManager.getPackageInfo(context.packageName, 0) }.getOrNull()
            if (source != appInfo.sourceDir) return
            if (pkgInfo != null && updatedAt != pkgInfo.lastUpdateTime) return
            if (!ProbeProtocol.constantTimeEquals(expectedTokenProvider(), token)) return

            val iface = IProbeService.Stub.asInterface(binder) ?: return
            if (runCatching { iface.protocolVersion() }.getOrNull() != ProbeProtocol.VERSION) return

            runCatching {
                binder.linkToDeath({ clearService() }, 0)
                iface.attach(deathToken)
            }.onFailure {
                return
            }

            service = iface
            listeners.forEach { it(iface) }
        }
    }

    fun register() {
        if (receiverRegistered) return
        val filter = IntentFilter(ProbeProtocol.ACTION_READY)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.registerReceiver(
                readyReceiver,
                filter,
                ProbeProtocol.SENDER_PERMISSION,
                null,
                Context.RECEIVER_EXPORTED,
            )
        } else {
            context.registerReceiver(readyReceiver, filter, ProbeProtocol.SENDER_PERMISSION, null)
        }
        receiverRegistered = true
    }

    fun unregister() {
        if (!receiverRegistered) return
        runCatching { context.unregisterReceiver(readyReceiver) }
        receiverRegistered = false
        clearService()
    }

    fun addListener(listener: (IProbeService?) -> Unit) {
        listeners.add(listener)
        listener(service)
    }

    fun removeListener(listener: (IProbeService?) -> Unit) {
        listeners.remove(listener)
    }

    private fun clearService() {
        service = null
        listeners.forEach { it(null) }
    }
}

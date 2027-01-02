// SPDX-License-Identifier: Apache-2.0
package online.prinako.zelomuro.access

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService
import androidx.annotation.RequiresApi

/**
 * Quick Settings Tile letting users submit the 6-digit Wireless Debugging pairing code
 * from the notification shade when split-screen/RemoteInput isn't available.
 */
@RequiresApi(Build.VERSION_CODES.N)
class PairingTileService : TileService() {
    override fun onStartListening() {
        super.onStartListening()
        qsTile?.apply {
            state = Tile.STATE_INACTIVE
            label = "Zelomuro Pair"
            updateTile()
        }
    }

    override fun onClick() {
        super.onClick()
        val intent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            putExtra("zelomuro_open_pairing", true)
        }
        if (intent != null) {
            startActivityAndCollapse(intent)
        }
    }
}

/**
 * Handles `BOOT_COMPLETED` and `MY_PACKAGE_REPLACED` to restore user-enabled monitoring
 * sessions and reapply persistent `chain3` network rules when the chosen connection backend
 * is available.
 */
class ResumeReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context?, intent: Intent?) {
        val ctx = context?.applicationContext ?: return
        val action = intent?.action ?: return
        if (action == Intent.ACTION_BOOT_COMPLETED || action == Intent.ACTION_MY_PACKAGE_REPLACED) {
            online.prinako.zelomuro.firewall.FirewallController.hydrateFromVault(ctx)
        }
    }
}

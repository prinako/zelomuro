package online.prinako.zelomuro

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import online.prinako.zelomuro.firewall.FirewallController
import online.prinako.zelomuro.firewall.FirewallFlutterApi
import online.prinako.zelomuro.firewall.FirewallHostApi
import online.prinako.zelomuro.firewall.FirewallHostApiImpl
import online.prinako.zelomuro.inventory.InventoryHostApi
import online.prinako.zelomuro.inventory.InventoryHostApiImpl
import online.prinako.zelomuro.monitor.EnhancedHostApi
import online.prinako.zelomuro.monitor.EnhancedHostApiImpl
import online.prinako.zelomuro.storage.StorageHostApi
import online.prinako.zelomuro.storage.StorageHostApiImpl

class MainActivity : FlutterActivity() {
    private var inventoryApi: InventoryHostApiImpl? = null
    private var firewallApi: FirewallHostApiImpl? = null
    private var storageApi: StorageHostApiImpl? = null
    private var enhancedApi: EnhancedHostApiImpl? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        val invImpl = InventoryHostApiImpl(applicationContext)
        inventoryApi = invImpl
        InventoryHostApi.setUp(messenger, invImpl)

        val fwImpl = FirewallHostApiImpl(this)
        firewallApi = fwImpl
        FirewallHostApi.setUp(messenger, fwImpl)
        FirewallController.attachFlutterApi(FirewallFlutterApi(messenger))

        val stImpl = StorageHostApiImpl(this)
        storageApi = stImpl
        StorageHostApi.setUp(messenger, stImpl)

        val enhImpl = EnhancedHostApiImpl(this)
        enhancedApi = enhImpl
        EnhancedHostApi.setUp(messenger, enhImpl)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        EnhancedHostApi.setUp(messenger, null)
        enhancedApi?.dispose()
        enhancedApi = null

        StorageHostApi.setUp(messenger, null)
        storageApi?.dispose()
        storageApi = null

        FirewallController.attachFlutterApi(null)
        FirewallHostApi.setUp(messenger, null)
        firewallApi?.dispose()
        firewallApi = null

        InventoryHostApi.setUp(messenger, null)
        inventoryApi?.dispose()
        inventoryApi = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (firewallApi?.onActivityResult(requestCode, resultCode) == true) {
            return
        }
        if (storageApi?.onActivityResult(requestCode, resultCode, data) == true) {
            return
        }
        if (enhancedApi?.onActivityResult(requestCode, resultCode, data) == true) {
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }
}

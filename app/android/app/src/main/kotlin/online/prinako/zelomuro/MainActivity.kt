package online.prinako.zelomuro

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import online.prinako.zelomuro.inventory.InventoryHostApi
import online.prinako.zelomuro.inventory.InventoryHostApiImpl

class MainActivity : FlutterActivity() {
    private var inventoryApi: InventoryHostApiImpl? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val impl = InventoryHostApiImpl(applicationContext)
        inventoryApi = impl
        InventoryHostApi.setUp(flutterEngine.dartExecutor.binaryMessenger, impl)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        InventoryHostApi.setUp(flutterEngine.dartExecutor.binaryMessenger, null)
        inventoryApi?.dispose()
        inventoryApi = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}

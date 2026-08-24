package net.sandbadnet.app

import io.flutter.embedding.android.FlutterActivity

/**
 * flutter_v2ray_client registers its own MethodChannel and the VpnService
 * declared in AndroidManifest.xml, so no custom channel wiring is needed
 * here. Kept as a real subclass (instead of using the default activity)
 * so app-specific native code — e.g. a boot-completed auto-connect
 * receiver — has an obvious place to live later.
 */
class MainActivity : FlutterActivity()

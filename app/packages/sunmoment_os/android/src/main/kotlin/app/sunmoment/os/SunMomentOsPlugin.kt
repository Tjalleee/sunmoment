package app.sunmoment.os

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodChannel

/**
 * Registers the two channels in every Flutter engine: the app's and the
 * background one (WorkManager), which only gets plugins.
 */
class SunMomentOsPlugin : FlutterPlugin {
    private var crypto: MethodChannel? = null
    private var http: MethodChannel? = null
    private var net: OsHttp? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        crypto = MethodChannel(binding.binaryMessenger, "app.sunmoment/crypto").also {
            it.setMethodCallHandler { call, result -> OsCrypto.handle(call, result) }
        }
        val n = OsHttp()
        net = n
        http = MethodChannel(binding.binaryMessenger, "app.sunmoment/http").also {
            it.setMethodCallHandler { call, result -> n.handle(call, result) }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        crypto?.setMethodCallHandler(null)
        http?.setMethodCallHandler(null)
        net?.cancelAll()
        crypto = null
        http = null
        net = null
    }
}

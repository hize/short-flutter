package com.shortflick.playlets

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import com.secmtp.sdk.core.api.ATCustomContentInfo
import com.secmtp.sdk.core.api.ATSDKGlobalSetting
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var lifecycleChannel: MethodChannel? = null
    private var cacheChannel: MethodChannel? = null
    private var adMixChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "shortflick/review").setMethodCallHandler { call, result ->
            if (call.method != "rate" && call.method != "review") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val uri = Uri.parse("https://play.google.com/store/apps/details")
                .buildUpon().appendQueryParameter("id", packageName).build()
            try {
                startActivity(Intent(Intent.ACTION_VIEW, uri))
                result.success(null)
            } catch (_: ActivityNotFoundException) {
                result.error("review_unavailable", "No app can open the store page.", null)
            }
        }
        lifecycleChannel = MethodChannel(messenger, "shortflick/lifecycle")
        cacheChannel = MethodChannel(messenger, "shortflick/cache").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "getDirectory" -> result.success(cacheDir.absolutePath)
                    else -> result.notImplemented()
                }
            }
        }
        adMixChannel = MethodChannel(messenger, "com.shortflick.playlets/topon_mix").apply {
            setMethodCallHandler { call, result ->
                if (call.method != "pickWinner") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val placements = (call.arguments as? Map<*, *>)?.get("placements") as? List<*>
                val candidates = placements.orEmpty().filterIsInstance<String>()
                    .filter(String::isNotBlank).distinct()
                if (candidates.isEmpty()) {
                    result.success(null)
                    return@setMethodCallHandler
                }
                try {
                    val infos = candidates.map { ATCustomContentInfo(it, null) }
                    val winner = ATSDKGlobalSetting.customContentReviewResult(infos)
                        ?.getCustomContentString()
                    result.success(winner?.takeIf { it in candidates })
                } catch (_: RuntimeException) {
                    result.success(null)
                }
            }
        }
    }

    override fun onDestroy() {
        if (isFinishing && !isChangingConfigurations) {
            lifecycleChannel?.invokeMethod("terminate", null)
        }
        super.onDestroy()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        adMixChannel?.setMethodCallHandler(null)
        adMixChannel = null
        cacheChannel?.setMethodCallHandler(null)
        cacheChannel = null
        lifecycleChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}

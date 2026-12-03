package com.chailedger.android_app

import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.chailedger.app/widget"
    private val securityChannelName = "com.chailedger.app/security"
    private var widgetChannel: MethodChannel? = null
    private var initialWidgetAction: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        initialWidgetAction = intent?.getStringExtra(LedgerWidgetProvider.EXTRA_WIDGET_ACTION)
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val action = intent.getStringExtra(LedgerWidgetProvider.EXTRA_WIDGET_ACTION)
        if (action != null) {
            initialWidgetAction = action
            widgetChannel?.invokeMethod("onWidgetAction", action)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        widgetChannel = channel
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "updateWidget" -> {
                    val prefs = applicationContext.getSharedPreferences(
                        LedgerWidgetProvider.PREFS_NAME,
                        Context.MODE_PRIVATE
                    )
                    prefs.edit().apply {
                        putString("title", call.argument<String>("title") ?: "Ledger")
                        putString("subtitle", call.argument<String>("subtitle") ?: "")
                        putString("youllGet", call.argument<String>("youllGet") ?: "₹0.00")
                        putString("youllGive", call.argument<String>("youllGive") ?: "₹0.00")
                        putInt("overdueCount", call.argument<Int>("overdueCount") ?: 0)
                        putString("youllGetLabel", call.argument<String>("youllGetLabel") ?: "You'll get")
                        putString("youllGiveLabel", call.argument<String>("youllGiveLabel") ?: "Advance (Jama)")
                        putString("overdueLabel", call.argument<String>("overdueLabel") ?: "Overdue")
                        apply()
                    }
                    LedgerWidgetProvider.updateAllWidgets(applicationContext)
                    result.success(null)
                }
                "getInitialWidgetAction" -> {
                    val action = initialWidgetAction
                    initialWidgetAction = null
                    result.success(action)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, securityChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setSecureScreen" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        runOnUiThread {
                            if (enabled) {
                                window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                            } else {
                                window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                            }
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}

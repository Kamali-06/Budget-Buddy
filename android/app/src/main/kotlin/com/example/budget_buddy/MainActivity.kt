package com.example.budget_buddy

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
	private val CHANNEL = "com.example.budget_buddy/sms"

	override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
		super.configureFlutterEngine(flutterEngine)

		val reader = SmsReader(this)
		MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
			.setMethodCallHandler { call, result ->
				when (call.method) {
					"ensurePermission" -> {
						val ok = reader.ensurePermission()
						result.success(ok)
					}
					"recentSms" -> {
						val count = (call.argument<Int>("count") ?: 30)
						val list = reader.recentSms(count)
						result.success(list)
					}
					else -> result.notImplemented()
				}
			}
	}
}

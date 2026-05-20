package com.example.desafio200

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
	private val updateChannel = "desafio200/update_installer"
	private val appLifecycleChannel = "desafio200/app_lifecycle"

	override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
		super.configureFlutterEngine(flutterEngine)

		MethodChannel(flutterEngine.dartExecutor.binaryMessenger, updateChannel)
			.setMethodCallHandler { call, result ->
				when (call.method) {
					"canRequestPackageInstalls" -> {
						val allowed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
							packageManager.canRequestPackageInstalls()
						} else {
							true
						}
						result.success(allowed)
					}

					"openUnknownSourcesSettings" -> {
						try {
							if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
								val intent = Intent(
									Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
									Uri.parse("package:$packageName"),
								)
								intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
								startActivity(intent)
							} else {
								val intent = Intent(Settings.ACTION_SECURITY_SETTINGS)
								intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
								startActivity(intent)
							}
							result.success(true)
						} catch (e: Exception) {
							result.error("SETTINGS_ERROR", e.message, null)
						}
					}

					else -> result.notImplemented()
				}
			}

		MethodChannel(flutterEngine.dartExecutor.binaryMessenger, appLifecycleChannel)
			.setMethodCallHandler { call, result ->
				when (call.method) {
					"moveToBackground" -> {
						try {
							val moved = moveTaskToBack(true)
							result.success(moved)
						} catch (e: Exception) {
							result.error("MOVE_BACKGROUND_ERROR", e.message, null)
						}
					}

					else -> result.notImplemented()
				}
			}
	}
}

package com.sundarlucifer.lock_screen_version

import android.app.Notification
import android.app.NotificationManager
import android.content.Context
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** A plugin, so that the engine of the background push handler has it too. */
class LockScreenVersionPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var context: Context
    private lateinit var channel: MethodChannel

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "chat_app/lock_screen_version")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "apply") {
            result.notImplemented()
            return
        }
        val id = call.argument<Int>("id")!!
        val tag = call.argument<String>("tag")!!
        val title = call.argument<String>("title")
        val text = call.argument<String>("text")
        val manager = context.getSystemService(NotificationManager::class.java)
        // Posting is asynchronous: what is active may still be the notification
        // this one replaces.
        val posted = manager.activeNotifications
            .firstOrNull { it.id == id && it.tag == tag }
            ?.notification
            ?.takeIf {
                it.extras.getCharSequence(Notification.EXTRA_TITLE)?.toString() == title &&
                    it.extras.getCharSequence(Notification.EXTRA_TEXT)?.toString() == text
            }
        if (posted == null) {
            result.success(false)
            return
        }
        val publicVersion = Notification.Builder(context, posted.channelId)
            .setSmallIcon(posted.smallIcon)
            .setColor(posted.color)
            .setContentTitle(call.argument<String>("publicTitle"))
            .build()
        manager.notify(
            tag,
            id,
            Notification.Builder.recoverBuilder(context, posted)
                .setPublicVersion(publicVersion)
                .setOnlyAlertOnce(true)
                .build(),
        )
        result.success(true)
    }
}

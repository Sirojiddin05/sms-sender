package com.example.sms_sender  // Replace with your actual package

import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.util.Log
import android.provider.Telephony
import android.app.role.RoleManager
import android.telephony.SmsManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.sms/sender"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        Log.d("DEBUG_CHECK", "Flutter engine configured")
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "sendSms" -> {
                    val phone = call.argument<String>("phone") ?: ""
                    val message = call.argument<String>("message") ?: ""
                    sendSms(phone, message, result)
                }

                "requestDefaultSmsApp" -> requestDefaultSmsApp(result)
                "isDefaultSmsApp" -> checkIfDefaultSmsApp(result)
                else -> result.notImplemented()
            }
        }
    }

    private fun requestDefaultSmsApp(result: MethodChannel.Result) {
        val currentPackage = applicationContext.packageName

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val roleManager = getSystemService(RoleManager::class.java)
            if (roleManager?.isRoleAvailable(RoleManager.ROLE_SMS) == true &&
                !roleManager.isRoleHeld(RoleManager.ROLE_SMS)
            ) {
                val intent = roleManager.createRequestRoleIntent(RoleManager.ROLE_SMS)
                startActivity(intent)
                result.success("prompted")
            } else {
                result.success("already_default")
            }
        } else {
            val smsPackage = Telephony.Sms.getDefaultSmsPackage(this)
            Log.d("SMS_ROLE", "Default SMS: ${smsPackage}")
            if (smsPackage != currentPackage) {
                val intent = Intent(Telephony.Sms.Intents.ACTION_CHANGE_DEFAULT)
                intent.putExtra(Telephony.Sms.Intents.EXTRA_PACKAGE_NAME, currentPackage)
                startActivity(intent)
                result.success("prompted")
            } else {
                result.success("already_default")
            }
        }
    }

    private fun checkIfDefaultSmsApp(result: MethodChannel.Result) {
        val currentPackage = applicationContext.packageName
        val isDefault = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val roleManager = getSystemService(RoleManager::class.java)
            roleManager?.isRoleHeld(RoleManager.ROLE_SMS) == true
        } else {
            Telephony.Sms.getDefaultSmsPackage(this) == currentPackage
        }
        result.success(isDefault)
    }

    private fun sendSms(phone: String, message: String, result: MethodChannel.Result) {
        try {
            val smsManager = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                this.getSystemService(SmsManager::class.java)
            } else {
                SmsManager.getDefault()
            }

            val parts = smsManager.divideMessage(message)

            val sentIntents = ArrayList<PendingIntent>()
            val deliveredIntents = ArrayList<PendingIntent>()

            for (i in parts.indices) {
                val sentIntent = PendingIntent.getBroadcast(
                    this, i, Intent("SMS_SENT"), PendingIntent.FLAG_IMMUTABLE
                )
                val deliveredIntent = PendingIntent.getBroadcast(
                    this, i, Intent("SMS_DELIVERED"), PendingIntent.FLAG_IMMUTABLE
                )
                sentIntents.add(sentIntent)
                deliveredIntents.add(deliveredIntent)
            }

            smsManager.sendMultipartTextMessage(phone, null, parts, sentIntents, deliveredIntents)

            result.success("Multipart SMS send initiated")
        } catch (e: Exception) {
            result.error("EXCEPTION", "Exception: ${e.localizedMessage}", null)
        }
    }
}

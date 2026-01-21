package com.example.sms_sender

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.widget.Toast

class SmsDeliveredReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val resultText = when (resultCode) {
            Activity.RESULT_OK -> "SMS delivered to recipient"
            Activity.RESULT_CANCELED -> "Activity.RESULT_CANCELED"
            else -> "Delivery status unknown"
        }
        Toast.makeText(context, resultText, Toast.LENGTH_SHORT).show()
    }
}

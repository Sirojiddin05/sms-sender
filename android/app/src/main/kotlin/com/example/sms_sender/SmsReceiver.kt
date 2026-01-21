package com.example.sms_sender

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony
import android.util.Log

class SmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context?, intent: Intent?) {
        for (sms in Telephony.Sms.Intents.getMessagesFromIntent(intent)) {
            Log.d("SMS_RECEIVED", "From: ${sms.originatingAddress}, Message: ${sms.messageBody}")
        }
    }
}
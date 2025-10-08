package com.example.budget_buddy

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.database.Cursor
import android.net.Uri
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat

class SmsReader(private val activity: Activity) {
    fun ensurePermission(): Boolean {
        val has = ContextCompat.checkSelfPermission(activity, Manifest.permission.READ_SMS) == PackageManager.PERMISSION_GRANTED
        if (!has) {
            ActivityCompat.requestPermissions(activity, arrayOf(Manifest.permission.READ_SMS), 1011)
        }
        return has
    }

    fun recentSms(count: Int = 30): List<Map<String, Any?>> {
        val list = mutableListOf<Map<String, Any?>>()
        val uri = Uri.parse("content://sms/inbox")
        val projection = arrayOf("_id", "address", "body", "date")
        val sortOrder = "date DESC LIMIT $count"
        val cursor: Cursor? = activity.contentResolver.query(uri, projection, null, null, sortOrder)
        cursor?.use {
            val idxId = it.getColumnIndex("_id")
            val idxAddr = it.getColumnIndex("address")
            val idxBody = it.getColumnIndex("body")
            val idxDate = it.getColumnIndex("date")
            while (it.moveToNext()) {
                val id = if (idxId >= 0) it.getLong(idxId) else null
                val addr = if (idxAddr >= 0) it.getString(idxAddr) else null
                val body = if (idxBody >= 0) it.getString(idxBody) else null
                val date = if (idxDate >= 0) it.getLong(idxDate) else null
                list.add(mapOf(
                    "id" to id,
                    "address" to addr,
                    "body" to body,
                    "date" to date,
                ))
            }
        }
        return list
    }
}

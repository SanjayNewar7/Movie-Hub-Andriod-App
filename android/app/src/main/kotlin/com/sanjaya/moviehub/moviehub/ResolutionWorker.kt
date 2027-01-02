package com.sanjaya.moviehub.moviehub

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ApplicationInfo
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import androidx.work.Worker
import androidx.work.WorkerParameters
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

/** Periodically checks only receipts created on this installation. Delivery is inexact. */
class ResolutionWorker(context: Context, parameters: WorkerParameters) : Worker(context, parameters) {
    private fun apiBaseUrl(): String {
        val configured = applicationContext.getSharedPreferences("moviehub_inbox", Context.MODE_PRIVATE)
            .getString("apiBaseUrl", null)
        return if (configured in listOf("https://moviehub2026.netlify.app/api", "https://deploy-preview-1--moviehub2026.netlify.app/api")) configured!!
            else if (applicationContext.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0) "https://deploy-preview-1--moviehub2026.netlify.app/api"
            else "https://moviehub2026.netlify.app/api"
    }
    override fun doWork(): Result {
        val prefs = applicationContext.getSharedPreferences("moviehub_report_receipts", Context.MODE_PRIVATE)
        val receipts = prefs.all.mapNotNull { (id, value) ->
            val receipt = value as? String ?: return@mapNotNull null
            JSONObject().put("id", id).put("receipt", receipt)
        }
        var inboxFailed = false
        try { checkInbox() } catch (_: Exception) { inboxFailed = true }
        try {
            if (receipts.isEmpty()) return if (inboxFailed) Result.retry() else Result.success()
            // Batch requests; the reports API limits each request to 50 receipts.
            for (batch in receipts.chunked(50)) {
                val request = JSONObject().put("receipts", JSONArray(batch))
                val connection = URL("${apiBaseUrl()}/reports/updates")
                    .openConnection() as HttpURLConnection
                try {
                    connection.requestMethod = "POST"
                    connection.connectTimeout = 10000
                    connection.readTimeout = 10000
                    connection.setRequestProperty("Content-Type", "application/json")
                    connection.doOutput = true
                    connection.outputStream.use { it.write(request.toString().toByteArray(Charsets.UTF_8)) }
                    if (connection.responseCode !in 200..299) return Result.retry()
                    val response = JSONObject(connection.inputStream.bufferedReader().use { it.readText() })
                    val updates = response.getJSONArray("updates")
                    for (index in 0 until updates.length()) {
                        val item = updates.getJSONObject(index)
                        val id = item.getString("id")
                        if (showNotification(id, item.getString("movieId"), item.getString("movieTitle"))) {
                            prefs.edit().remove(id).apply()
                        }
                    }
                } finally { connection.disconnect() }
            }
            return if (inboxFailed) Result.retry() else Result.success()
        } catch (_: Exception) { return Result.retry() }
    }

    private fun postJson(url: String, value: JSONObject): JSONObject {
        val connection = URL(url).openConnection() as HttpURLConnection
        try {
            connection.requestMethod = "POST"
            connection.connectTimeout = 10000
            connection.readTimeout = 10000
            connection.setRequestProperty("Content-Type", "application/json")
            connection.doOutput = true
            connection.outputStream.use { it.write(value.toString().toByteArray(Charsets.UTF_8)) }
            if (connection.responseCode !in 200..299) throw IllegalStateException("Inbox HTTP ${connection.responseCode}")
            return JSONObject(connection.inputStream.bufferedReader().use { it.readText() })
        } finally { connection.disconnect() }
    }

    private fun checkInbox() {
        val prefs = applicationContext.getSharedPreferences("moviehub_inbox", Context.MODE_PRIVATE)
        val installationId = prefs.getString("installationId", null) ?: return
        val token = prefs.getString("token", null) ?: return
        val endpoint = "${apiBaseUrl()}/inbox/"
        val credentials = JSONObject().put("installationId", installationId).put("token", token)
        val response = postJson(endpoint + "poll", credentials)
        val messages = response.getJSONArray("messages")
        val delivered = JSONArray()
        for (index in 0 until messages.length()) {
            val item = messages.getJSONObject(index)
            if (showInboxNotification(item)) delivered.put(item.getString("id"))
        }
        if (delivered.length() > 0) {
            postJson(endpoint + "ack", JSONObject().put("installationId", installationId)
                .put("token", token).put("ids", delivered))
        }
    }

    private fun showInboxNotification(item: JSONObject): Boolean {
        if (Build.VERSION.SDK_INT >= 33 && ContextCompat.checkSelfPermission(
                applicationContext, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return false
        val manager = applicationContext.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 24 && !manager.areNotificationsEnabled()) return false
        val channelId = "moviehub_admin_messages"
        if (Build.VERSION.SDK_INT >= 26) manager.createNotificationChannel(NotificationChannel(
            channelId, "Movie Hub updates", NotificationManager.IMPORTANCE_DEFAULT))
        val id = item.getString("id")
        val action = item.getString("action")
        val intent = Intent(applicationContext, MainActivity::class.java)
            .putExtra("inboxAction", action)
            .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        val pending = PendingIntent.getActivity(applicationContext, id.hashCode(), intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val message = item.getString("message")
        val notification = NotificationCompat.Builder(applicationContext, channelId)
            .setSmallIcon(com.sanjaya.moviehub.R.drawable.ic_stat_moviehub)
            .setContentTitle(item.getString("title"))
            .setContentText(message)
            .setStyle(NotificationCompat.BigTextStyle().bigText(message))
            .setContentIntent(pending).setAutoCancel(true).build()
        manager.notify(id.hashCode(), notification)
        return true
    }

    private fun showNotification(id: String, movieId: String, movieTitle: String): Boolean {
        if (Build.VERSION.SDK_INT >= 33 && ContextCompat.checkSelfPermission(
                applicationContext, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return false
        val manager = applicationContext.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val channelId = "moviehub_report_updates"
        if (Build.VERSION.SDK_INT >= 26) manager.createNotificationChannel(NotificationChannel(
            channelId, "Report updates", NotificationManager.IMPORTANCE_DEFAULT))
        val intent = Intent(applicationContext, MainActivity::class.java)
            .putExtra("resolutionMovieId", movieId)
            .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        val pending = PendingIntent.getActivity(applicationContext, id.hashCode(), intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val notification = NotificationCompat.Builder(applicationContext, channelId)
            .setSmallIcon(com.sanjaya.moviehub.R.drawable.ic_stat_moviehub)
            .setContentTitle("Your movie report is resolved")
            .setContentText("$movieTitle is ready for another look. Thank you for helping us improve Movie Hub.")
            .setStyle(NotificationCompat.BigTextStyle().bigText(
                "$movieTitle is ready for another look. Thank you for helping us improve Movie Hub."))
            .setContentIntent(pending).setAutoCancel(true).build()
        manager.notify(id.hashCode(), notification)
        return true
    }
}

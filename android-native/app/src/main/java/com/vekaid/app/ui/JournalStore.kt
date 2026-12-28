package com.vekaid.app.ui

import android.content.Context
import android.util.AtomicFile
import com.vekaid.core.Journal
import com.vekaid.core.Mission
import com.vekaid.core.Review
import java.io.File
import java.io.FileNotFoundException
import java.time.LocalDate
import org.json.JSONArray
import org.json.JSONObject

internal fun Journal.encoded(): ByteArray {
    val tasks = JSONArray()
    missions.forEach {
        tasks.put(JSONObject().put("id", it.id).put("title", it.title).put("done", it.done)
            .put("outcome", it.outcome).put("evidence", it.evidence))
    }
    val history = JSONObject()
    reviews.forEach { (id, review) ->
        history.put(id.toString(), JSONObject().put("day", review.day.toString()).put("interval", review.interval))
    }
    return JSONObject().put("version", 1).put("missions", tasks).put("reviews", history)
        .toString().toByteArray()
}

internal fun AtomicFile.replace(bytes: ByteArray) {
    val stream = startWrite()
    try {
        stream.write(bytes)
        finishWrite(stream)
    } catch (error: Exception) {
        failWrite(stream)
        throw error
    }
}

internal object JournalStore {
    private fun file(context: Context) = AtomicFile(File(context.filesDir, "guest-journal-v1.json"))

    @Synchronized
    fun load(context: Context): Journal {
        val file = file(context)
        val bytes = try {
            file.readFully()
        } catch (error: FileNotFoundException) {
            if (file.baseFile.exists()) throw error
            return Journal()
        }
        val value = JSONObject(bytes.decodeToString(throwOnInvalidSequence = true))
        require(value.getInt("version") == 1)
        val items = value.getJSONArray("missions")
        val tasks = List(items.length()) { index ->
            val item = items.getJSONObject(index)
            Mission(item.getString("id"), item.getString("title"), item.getString("outcome"),
                item.getString("evidence"), item.getBoolean("done"))
        }
        val history = value.getJSONObject("reviews")
        val reviews = history.keys().asSequence().associate { key ->
            val item = history.getJSONObject(key)
            key.toInt() to Review(LocalDate.parse(item.getString("day")), item.getInt("interval"))
        }
        return Journal(tasks, reviews)
    }

    @Synchronized
    fun save(context: Context, previous: Journal, updated: Journal) {
        check(load(context) == previous)
        file(context).replace(updated.encoded())
        check(load(context) == updated)
    }
}

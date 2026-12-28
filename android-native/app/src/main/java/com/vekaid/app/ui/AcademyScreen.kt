package com.vekaid.app.ui

import android.content.res.AssetManager
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.vekaid.app.R
import com.vekaid.core.Journal
import java.time.LocalDate
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONObject

private data class Lesson(
    val id: Int,
    val domain: String?,
    val topic: String,
    val title: String,
    val question: String,
    val correct: String,
    val incorrect: String,
    val explanation: String,
    val practice: String,
)

private fun lessons(assets: AssetManager, locale: String): List<Lesson> {
    fun read(name: String) = assets.open("Academy-$name.json").bufferedReader().use { JSONObject(it.readText()) }
    val result = mutableListOf<Lesson>()
    fun append(items: JSONArray, domain: String? = null) {
        repeat(items.length()) { index ->
            val item = items.getJSONObject(index)
            result += Lesson(item.getInt("id"), domain, item.getString("topic"), item.getString("title"),
                item.getString("question"), item.getString("correct"), item.getString("incorrect"),
                item.getString("explanation"), item.getString("practice"))
        }
    }
    append(read(locale).getJSONArray("lessons"))
    for (name in listOf("practice-v1", "practice-v2")) {
        val pack = read(name)
        require(pack.getInt("schema") == 1)
        val domains = pack.getJSONObject("languages").getJSONArray(if (locale == "en") "en" else "fr")
        repeat(domains.length()) {
            val domain = domains.getJSONObject(it)
            append(domain.getJSONArray("questions"), domain.getString("id"))
        }
    }
    require(result.isNotEmpty() && result.distinctBy { it.id }.size == result.size)
    return result
}

@Composable
internal fun AcademyScreen(locale: String, initialDomain: String?, data: Journal, saving: Boolean, save: SaveJournal) {
    val assets = LocalContext.current.assets
    val catalog by produceState<List<Lesson>?>(null, locale) {
        value = withContext(Dispatchers.IO) { runCatching { lessons(assets, locale) }.getOrDefault(emptyList()) }
    }
    val cards = catalog
    if (cards.isNullOrEmpty()) {
        Page { Body(stringResource(if (cards == null) R.string.commerce_loading else R.string.storage_unavailable)) }
        return
    }

    var domain by rememberSaveable { mutableStateOf(initialDomain) }
    var query by rememberSaveable { mutableStateOf("") }
    var session by rememberSaveable { mutableStateOf(intArrayOf()) }
    var index by rememberSaveable { mutableStateOf(0) }
    var result by rememberSaveable { mutableStateOf<Boolean?>(null) }
    val lesson = cards.firstOrNull { it.id == session.getOrNull(index) }
    fun close() {
        session = intArrayOf()
        index = 0
        result = null
    }

    if (lesson != null) {
        BackHandler { if (!saving) close() }
        key(lesson.id) {
            val correctFirst = rememberSaveable { kotlin.random.Random.nextBoolean() }
            Page {
                Body("${lesson.topic} · \u2068${index + 1}/${session.size}\u2069")
                Title(lesson.question)
                val success = result
                if (success == null) {
                    for (correct in listOf(correctFirst, !correctFirst)) {
                        OutlinedButton(
                            onClick = { save(data.answer(lesson.id, correct, LocalDate.now())) { result = correct } },
                            enabled = !saving,
                            modifier = Modifier.fillMaxWidth(),
                        ) { Text(if (correct) lesson.correct else lesson.incorrect) }
                    }
                } else {
                    Panel(primary = true) {
                        Text(stringResource(if (success) R.string.quiz_correct else R.string.quiz_repeat),
                            modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite })
                        Text(lesson.correct, style = MaterialTheme.typography.titleMedium)
                        Body(lesson.explanation)
                    }
                    Body(lesson.practice, muted = false)
                    if (index + 1 < session.size) {
                        Button(onClick = { result = null; index++ }) { Text(stringResource(R.string.quiz_next)) }
                    } else {
                        Button(onClick = ::close) { Text(stringResource(R.string.quiz_new)) }
                    }
                }
                TextButton(onClick = ::close, enabled = !saving) { Text(stringResource(R.string.study_close)) }
            }
        }
        return
    }

    val matches = remember(cards, query, domain) {
        cards.filter { (domain == null || it.domain == domain) &&
            (it.title.contains(query, true) || it.topic.contains(query, true) || it.question.contains(query, true)) }
    }
    LazyColumn(Modifier.imePadding(), contentPadding = PaddingValues(20.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)) {
        item {
            Title(stringResource(R.string.dock_academy))
            Body(stringResource(R.string.study_studied) + " · \u2068${data.reviews.size}/${cards.size}\u2069")
            if (locale != "fr" && locale != "en") Body(stringResource(R.string.study_fr))
        }
        if (domain != null) item {
            Body(cards.firstOrNull { it.domain == domain }?.topic.orEmpty())
            TextButton(onClick = { domain = null }) { Text(stringResource(R.string.study_discover)) }
        }
        item {
            OutlinedTextField(query, { query = it }, Modifier.fillMaxWidth(),
                label = { Text(stringResource(R.string.study_search)) }, singleLine = true)
        }
        if (matches.isEmpty()) item { Body(stringResource(R.string.study_empty)) }
        else item {
            Body(stringResource(R.string.study_study), muted = false)
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                listOf(10, 20, 50).map { minOf(it, matches.size) }.distinct().forEach { count ->
                    Button(onClick = {
                        session = data.queue(matches.map { it.id }, LocalDate.now(), count).toIntArray()
                    }, enabled = !saving) { Text(count.toString()) }
                }
            }
        }
        items(matches, key = { it.id }) { card ->
            Panel {
                Body(card.topic)
                Text(card.title, style = MaterialTheme.typography.titleMedium)
                TextButton(onClick = { session = intArrayOf(card.id) }, enabled = !saving) {
                    Text(stringResource(R.string.quiz_review))
                }
                if (card.id in data.reviews) {
                    Body(stringResource(R.string.study_studied))
                    TextButton(onClick = { save(data.copy(reviews = data.reviews - card.id)) {} }, enabled = !saving) {
                        Text(stringResource(R.string.quiz_forget))
                    }
                }
            }
        }
    }
}

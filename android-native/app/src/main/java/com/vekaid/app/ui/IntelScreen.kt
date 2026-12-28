package com.vekaid.app.ui

import android.content.Context
import android.util.AtomicFile
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import com.vekaid.app.R
import com.vekaid.core.publicSource
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import java.net.URL
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.time.format.FormatStyle
import javax.net.ssl.HttpsURLConnection
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject

private const val ENDPOINT = "https://api.github.com/repos/Vekaid-T-Engine/vekaid-app/contents/daily-briefing.json?ref=briefing-live"
private const val LIMIT = 1_048_576

private data class Copy(
    val title: String, val category: String, val summary: String, val sections: List<Pair<String, String>>,
)
private data class Article(val source: String, val date: LocalDate, val url: String, val copy: Copy, val fallback: Boolean)
private data class Edition(val generated: Instant, val articles: List<Article>)

private fun JSONObject.field(key: String, limit: Int = 2048): String {
    val value = get(key) as String
    require(value.isNotBlank() && value.length <= limit)
    require(value.none { (it.code < 32 && it !in "\r\n\t") || it.code in 0x202A..0x202E })
    return value
}

private fun JSONObject.content(): Copy {
    val parts = getJSONArray("sections")
    require(parts.length() in 6..16)
    return Copy(field("title"), field("category"), field("summary", 6000), List(parts.length()) {
        val section = parts.getJSONObject(it)
        section.field("heading") to section.field("body", 6000)
    })
}

private fun decode(bytes: ByteArray, locale: String): Edition {
    require(bytes.size <= LIMIT)
    val root = JSONObject(bytes.decodeToString(throwOnInvalidSequence = true))
    val generated = Instant.parse(root.field("generatedAt"))
    require(root.get("version") == 1 && generated <= Instant.now().plusSeconds(300))
    val source = root.getJSONArray("items")
    val urls = mutableSetOf<String>()
    val ids = mutableSetOf<String>()
    require(source.length() in 1..15)
    return Edition(generated, List(source.length()) { index ->
        val item = source.getJSONObject(index)
        val day = LocalDate.parse(item.field("date"))
        require(day <= generated.atZone(ZoneId.of("UTC")).toLocalDate())
        val url = item.field("url")
        require(publicSource(url) && urls.add(url))
        val keys = item.getJSONArray("ids")
        require(keys.length() in 1..32)
        repeat(keys.length()) {
            val id = keys.get(it) as String
            require(id.isNotBlank() && id.length <= 128 && ids.add(id))
        }
        val original = item.content()
        val translated = runCatching { item.getJSONObject("translations").getJSONObject(locale).content() }
            .getOrNull()?.takeIf { it.sections.size == original.sections.size }
        Article(item.field("source"), day, url, translated ?: original, translated == null && locale != "fr")
    })
}

private fun fetch(): ByteArray {
    val connection = URL(ENDPOINT).openConnection() as HttpsURLConnection
    try {
        connection.instanceFollowRedirects = false
        connection.connectTimeout = 5000
        connection.readTimeout = 5000
        connection.useCaches = false
        connection.setRequestProperty("Accept", "application/vnd.github.raw+json")
        if (connection.responseCode != 200) throw IOException()
        require(connection.contentLengthLong <= LIMIT)
        return connection.inputStream.use { input ->
            val output = ByteArrayOutputStream()
            val block = ByteArray(8192)
            val deadline = System.nanoTime() + 10_000_000_000L
            while (true) {
                val count = input.read(block)
                if (count < 0) break
                if (System.nanoTime() > deadline) throw IOException()
                require(output.size() + count <= LIMIT)
                output.write(block, 0, count)
            }
            output.toByteArray()
        }
    } finally {
        connection.disconnect()
    }
}

private object Briefings {
    private fun cache(context: Context) = AtomicFile(File(context.cacheDir, "briefing-v1.json"))

    @Synchronized
    fun local(context: Context, locale: String): Edition? {
        val stored = runCatching {
            val file = cache(context)
            require(file.baseFile.length() <= LIMIT)
            decode(file.readFully(), locale)
        }.getOrNull()
        val bundled = runCatching {
            context.assets.open("briefing-pinned.json").use { decode(it.readBytes(), locale) }
        }.getOrNull()
        return listOfNotNull(stored, bundled).maxByOrNull { it.generated }
    }

    @Synchronized
    fun publish(context: Context, locale: String, bytes: ByteArray, current: Edition?): Pair<Edition, Int> {
        val edition = decode(bytes, locale)
        val best = listOfNotNull(current, local(context, locale)).maxByOrNull { it.generated }
        if (best != null && edition.generated <= best.generated) {
            return best to if (best == edition) R.string.brief_synced else R.string.brief_local
        }
        val persisted = runCatching { cache(context).replace(bytes) }.isSuccess
        return edition to if (persisted) R.string.brief_synced else R.string.brief_cache_error
    }
}

@Composable
internal fun IntelScreen(locale: String) {
    val context = LocalContext.current
    var edition by remember(locale) { mutableStateOf<Edition?>(null) }
    var refreshing by remember { mutableStateOf(false) }
    var status by remember(locale) { mutableStateOf(R.string.commerce_loading) }
    var expanded by rememberSaveable { mutableStateOf<String?>(null) }
    LaunchedEffect(locale) {
        edition = withContext(Dispatchers.IO) { Briefings.local(context, locale) }
        status = if (edition == null) R.string.brief_invalid else R.string.brief_local
    }
    LaunchedEffect(refreshing, locale) {
        if (refreshing) {
            val current = edition
            val update = withContext(Dispatchers.IO) {
                try {
                    Briefings.publish(context, locale, fetch(), current)
                } catch (_: IOException) {
                    current to R.string.brief_offline
                } catch (_: Exception) {
                    current to R.string.brief_invalid
                }
            }
            edition = update.first
            status = update.second
            refreshing = false
        }
    }
    val version = edition
    val zone = ZoneId.of("Europe/Paris")
    val date = DateTimeFormatter.ofLocalizedDateTime(FormatStyle.SHORT)
    LazyColumn(contentPadding = PaddingValues(20.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        item {
            Title(stringResource(R.string.dock_intel))
            if (version != null) {
                val localDate = version.generated.atZone(zone)
                Body(stringResource(R.string.brief_edition) + " " + date.format(localDate) + " · Paris")
                if (localDate.toLocalDate() != LocalDate.now(zone)) Body(stringResource(R.string.brief_old), muted = false)
            }
            Body(stringResource(if (refreshing) R.string.brief_checking else status))
            Button(onClick = { refreshing = true }, enabled = !refreshing && status != R.string.commerce_loading) {
                Text(stringResource(R.string.brief_reload))
            }
        }
        items(version?.articles.orEmpty(), key = { it.url }) { article ->
            Panel {
                Body("${article.copy.category} · ${article.source} · ${article.date}")
                if (article.fallback) Body(stringResource(R.string.brief_fallback))
                Text(article.copy.title, style = MaterialTheme.typography.titleLarge)
                Body(article.copy.summary, muted = false)
                val open = expanded == article.url
                TextButton(onClick = { expanded = if (open) null else article.url }) {
                    Text(stringResource(if (open) R.string.study_close else R.string.read_briefing))
                }
                if (open) {
                    article.copy.sections.forEach { (heading, text) ->
                        Text(heading, style = MaterialTheme.typography.titleMedium)
                        Body(text)
                    }
                }
                PublicLink(stringResource(R.string.brief_source) + " · " + article.source, article.url)
            }
        }
    }
}

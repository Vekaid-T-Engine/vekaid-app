package com.vekaid.app.ui

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.Button
import androidx.compose.material3.Checkbox
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.vekaid.app.R
import com.vekaid.core.Journal
import com.vekaid.core.Mission
import java.util.UUID

internal typealias SaveJournal = (Journal, () -> Unit) -> Unit

@Composable
internal fun WorkScreen(data: Journal, saving: Boolean, save: SaveJournal) {
    var editing by rememberSaveable { mutableStateOf<String?>(null) }
    var query by rememberSaveable { mutableStateOf("") }
    val id = editing
    if (id != null) {
        val existing = data.missions.find { it.id == id }
        var title by rememberSaveable(id) { mutableStateOf(existing?.title.orEmpty()) }
        var outcome by rememberSaveable(id) { mutableStateOf(existing?.outcome.orEmpty()) }
        var evidence by rememberSaveable(id) { mutableStateOf(existing?.evidence.orEmpty()) }
        BackHandler { if (!saving) editing = null }
        Page {
            Title(stringResource(if (existing == null) R.string.mission_new else R.string.mission_details))
            OutlinedTextField(title, { title = it }, Modifier.fillMaxWidth(),
                enabled = !saving, label = { Text(stringResource(R.string.mission_title)) },
                isError = title.length > 200, singleLine = true)
            if (title.length > 200) Body(stringResource(R.string.mission_title_limit))
            OutlinedTextField(outcome, { outcome = it }, Modifier.fillMaxWidth(),
                enabled = !saving, label = { Text(stringResource(R.string.mission_outcome)) },
                isError = outcome.length > 4000, supportingText = { Text("\u2068${outcome.length}/4000\u2069") })
            OutlinedTextField(evidence, { evidence = it }, Modifier.fillMaxWidth(),
                enabled = !saving, label = { Text(stringResource(R.string.mission_evidence)) },
                isError = evidence.length > 4000, supportingText = { Text("\u2068${evidence.length}/4000\u2069") })
            Button(
                enabled = !saving && title.isNotBlank() && title.length <= 200 &&
                    outcome.length <= 4000 && evidence.length <= 4000,
                onClick = {
                    val updated = Mission(id, title.trim(), outcome.trim(), evidence.trim(), existing?.done ?: false)
                    save(data.save(updated)) { editing = null; query = "" }
                },
            ) { Text(stringResource(R.string.mission_save)) }
            TextButton(onClick = { editing = null }, enabled = !saving) { Text(stringResource(R.string.commerce_cancel)) }
        }
        return
    }

    val matches = data.missions.filter {
        it.title.contains(query, true) || it.outcome.contains(query, true) || it.evidence.contains(query, true)
    }
    LazyColumn(Modifier.imePadding(), contentPadding = PaddingValues(20.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)) {
        item {
            Title(stringResource(R.string.missions))
            Body(stringResource(R.string.commerce_page2_body))
        }
        item {
            if (data.missions.size < 1000) {
                Button(onClick = { editing = UUID.randomUUID().toString() }, enabled = !saving) {
                    Text(stringResource(R.string.mission_new))
                }
            } else Body(stringResource(R.string.mission_limit))
        }
        if (data.missions.isNotEmpty()) item {
            OutlinedTextField(query, { query = it }, Modifier.fillMaxWidth(),
                label = { Text(stringResource(R.string.mission_search)) }, singleLine = true)
        }
        if (matches.isEmpty()) item {
            Body(stringResource(if (data.missions.isEmpty()) R.string.mission_empty else R.string.mission_no_match))
        }
        items(matches, key = { it.id }) { task ->
            Panel {
                Text(task.title, style = MaterialTheme.typography.titleMedium)
                if (task.outcome.isNotBlank()) Body(task.outcome)
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Checkbox(task.done, { save(data.save(task.copy(done = it))) {} },
                        modifier = Modifier.semantics { contentDescription = task.title }, enabled = !saving)
                    Text(stringResource(if (task.done) R.string.mission_done else R.string.mission_active),
                        modifier = Modifier.weight(1f))
                    TextButton(onClick = { editing = task.id }, enabled = !saving) {
                        Text(stringResource(R.string.mission_details))
                    }
                }
            }
        }
    }
}

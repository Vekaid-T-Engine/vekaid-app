package com.vekaid.app.ui

import android.content.Context
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.imePadding
import androidx.compose.runtime.saveable.rememberSaveableStateHolder
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.rememberCoroutineScope
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import android.content.Intent
import android.net.Uri
import com.vekaid.core.Journal
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.systemBarsPadding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.List
import androidx.compose.material.icons.filled.Home
import androidx.compose.material.icons.filled.Info
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.Star
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.vekaid.app.R

/** The five historical destinations, in the iOS order. */
enum class Destination(val label: Int, val icon: ImageVector) {
    Home(R.string.dock_home, Icons.Filled.Home),
    Work(R.string.dock_work, Icons.AutoMirrored.Filled.List),
    Academy(R.string.dock_academy, Icons.Filled.Star),
    Intel(R.string.dock_intel, Icons.Filled.Info),
    You(R.string.dock_you, Icons.Filled.Person),
}

private enum class Stage { Welcome, Goals, SignIn, App }

private const val PREFERENCES = "vekaid.native"
private const val ONBOARDING_DONE = "onboarding.v1.completed"

@Composable
fun VekaidApp() {
    val context = LocalContext.current
    val preferences = remember { context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE) }
    var stage by rememberSaveable {
        mutableStateOf(if (preferences.getBoolean(ONBOARDING_DONE, false)) Stage.App else Stage.Welcome)
    }
    var destination by rememberSaveable { mutableStateOf(Destination.Home) }
    var studyDomain by rememberSaveable { mutableStateOf<String?>(null) }
    var signInReturnsToApp by rememberSaveable { mutableStateOf(false) }

    fun finishOnboarding(target: Destination) {
        preferences.edit().putBoolean(ONBOARDING_DONE, true).apply()
        destination = target
        stage = Stage.App
    }

    when (stage) {
        Stage.Welcome -> WelcomeScreen(
            onChoose = { stage = Stage.Goals },
            onExplore = { finishOnboarding(Destination.Home) },
            onSignIn = { signInReturnsToApp = false; stage = Stage.SignIn },
        )
        Stage.Goals -> {
            BackHandler { stage = Stage.Welcome }
            GoalsScreen(onBack = { stage = Stage.Welcome }, onFinish = { target, domain ->
                studyDomain = domain
                finishOnboarding(target)
            })
        }
        Stage.SignIn -> {
            val back = { stage = if (signInReturnsToApp) Stage.App else Stage.Welcome }
            BackHandler(onBack = back)
            SignInScreen(onClose = {
                if (signInReturnsToApp) back() else finishOnboarding(Destination.Home)
            })
        }
        Stage.App -> {
            // System back returns to Home before leaving the app (Android navigation convention).
            BackHandler(enabled = destination != Destination.Home) { destination = Destination.Home }
            MainShell(destination, studyDomain, onSelect = { destination = it },
                onSignIn = { signInReturnsToApp = true; stage = Stage.SignIn })
        }
    }
}

@Composable
internal fun Page(content: @Composable () -> Unit) {
    Column(
        Modifier
            .fillMaxSize()
            .systemBarsPadding()
            .imePadding()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 20.dp, vertical = 16.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Column(Modifier.widthIn(max = 600.dp).fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(16.dp)) {
            content()
        }
    }
}

@Composable
internal fun Title(text: String) {
    Text(text, style = MaterialTheme.typography.headlineMedium, fontWeight = FontWeight.Bold,
        modifier = Modifier.semantics { heading() })
}

@Composable
internal fun Body(text: String, muted: Boolean = true) {
    Text(text, style = MaterialTheme.typography.bodyLarge,
        color = if (muted) MaterialTheme.colorScheme.onSurfaceVariant else MaterialTheme.colorScheme.onSurface)
}

/** A card on a surface level: secondary by default, primary for the one block that leads. */
@Composable
internal fun Panel(primary: Boolean = false, content: @Composable () -> Unit) {
    Card(
        colors = CardDefaults.cardColors(
            containerColor = if (primary) MaterialTheme.colorScheme.surfaceContainerHigh else MaterialTheme.colorScheme.surfaceContainerLow,
        ),
        modifier = Modifier.fillMaxWidth(),
    ) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) { content() }
    }
}

@Composable
private fun WelcomeScreen(onChoose: () -> Unit, onExplore: () -> Unit, onSignIn: () -> Unit) {
    Page {
        Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
            VekaidMark(Modifier.size(120.dp))
            Spacer(Modifier.height(8.dp))
            Text("VEKAID", fontFamily = FontFamily.Monospace, fontWeight = FontWeight.SemiBold,
                letterSpacing = 8.sp, color = MaterialTheme.colorScheme.secondary)
        }
        Text(stringResource(R.string.commerce_welcome_tag), style = MaterialTheme.typography.labelLarge,
            color = MaterialTheme.colorScheme.secondary)
        Title(stringResource(R.string.onboarding_headline))
        Body(stringResource(R.string.commerce_page2_body))
        Panel(primary = true) {
            Value(R.string.commerce_page1_title, R.string.commerce_free_detail)
            Value(R.string.commerce_page3_title, R.string.commerce_page3_body)
        }
        Button(onClick = onChoose, modifier = Modifier.fillMaxWidth()) { Text(stringResource(R.string.onboarding_choose)) }
        OutlinedButton(onClick = onExplore, modifier = Modifier.fillMaxWidth()) { Text(stringResource(R.string.onboarding_explore)) }
        TextButton(onClick = onSignIn, modifier = Modifier.fillMaxWidth()) { Text(stringResource(R.string.commerce_sign_in_link)) }
    }
}

@Composable
private fun Value(title: Int, body: Int) {
    Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
        Text(stringResource(title), style = MaterialTheme.typography.titleMedium)
        Text(stringResource(body), style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
}

private val goals = listOf(
    R.string.goal_skills to Destination.Academy,
    R.string.goal_cybersecurity to Destination.Academy,
    R.string.goal_projects to Destination.Work,
    R.string.goal_diagnostics to Destination.Academy,
    R.string.goal_ai to Destination.Academy,
    R.string.goal_news to Destination.Intel,
)

@Composable
private fun GoalsScreen(onBack: () -> Unit, onFinish: (Destination, String?) -> Unit) {
    Page {
        TextButton(onClick = onBack) { Text(stringResource(R.string.onboarding_back)) }
        Title(stringResource(R.string.onboarding_question))
        Body(stringResource(R.string.onboarding_optional))
        goals.forEach { (label, target) ->
            val domain = when (label) {
                R.string.goal_cybersecurity -> "security"
                R.string.goal_diagnostics -> "hardware"
                R.string.goal_ai -> "agents"
                else -> null
            }
            OutlinedButton(onClick = { onFinish(target, domain) }, modifier = Modifier.fillMaxWidth()) { Text(stringResource(label)) }
        }
        TextButton(onClick = { onFinish(Destination.Home, null) }, modifier = Modifier.fillMaxWidth()) {
            Text(stringResource(R.string.onboarding_skip))
        }
    }
}

/**
 * Sign-in: Google through Credential Manager once a client ID exists (prerequisite), shown as
 * not enabled until then; no simulated sign-in. Guest mode keeps every feature.
 */
@Composable
private fun SignInScreen(onClose: () -> Unit) {
    Page {
        VekaidMark(Modifier.size(44.dp))
        Title(stringResource(R.string.commerce_sign_in_title))
        Body(stringResource(R.string.commerce_sign_in_subtitle))
        Button(onClick = {}, enabled = false, modifier = Modifier.fillMaxWidth()) {
            Text(stringResource(R.string.commerce_google_continue))
        }
        Text(stringResource(R.string.commerce_not_activated), style = MaterialTheme.typography.labelMedium)
        Text(stringResource(R.string.commerce_google_inactive), style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant)
        OutlinedButton(onClick = onClose, modifier = Modifier.fillMaxWidth()) {
            Text(stringResource(R.string.commerce_guest_continue))
        }
    }
}

@Composable
private fun MainShell(destination: Destination, studyDomain: String?, onSelect: (Destination) -> Unit, onSignIn: () -> Unit) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val pages = rememberSaveableStateHolder()
    var journal by remember { mutableStateOf<Journal?>(null) }
    var loadFailed by remember { mutableStateOf(false) }
    var saving by remember { mutableStateOf(false) }
    var saveFailed by remember { mutableStateOf(false) }

    LaunchedEffect(context) {
        withContext(Dispatchers.IO) { runCatching { JournalStore.load(context) } }
            .onSuccess { journal = it }.onFailure { loadFailed = true }
    }
    fun save(updated: Journal, onSuccess: () -> Unit) {
        val previous = journal ?: return
        if (saving) return
        saving = true
        saveFailed = false
        scope.launch {
            val result = withContext(Dispatchers.IO) { runCatching { JournalStore.save(context, previous, updated) } }
            saving = false
            if (result.isSuccess) {
                journal = updated
                onSuccess()
            } else saveFailed = true
        }
    }

    Scaffold(
        containerColor = MaterialTheme.colorScheme.background,
        bottomBar = {
            // Material 3 navigation bar on Android (no copy of the iOS Liquid Glass dock).
            NavigationBar(containerColor = MaterialTheme.colorScheme.surfaceContainerHighest) {
                Destination.entries.forEach { item ->
                    NavigationBarItem(
                        selected = item == destination,
                        onClick = { onSelect(item) },
                        icon = { Icon(item.icon, contentDescription = null) },
                        label = { Text(stringResource(item.label)) },
                    )
                }
            }
        },
    ) { padding ->
        Column(Modifier.padding(padding).consumeWindowInsets(padding)) {
            val current = journal
            val locale = stringResource(R.string.content_locale)
            if (saveFailed) {
                Button(onClick = { saveFailed = false }) {
                    Text(stringResource(if (destination == Destination.Work) R.string.mission_save_failed else R.string.study_save_error))
                }
            }
            pages.SaveableStateProvider(destination.name) {
                when {
                    destination == Destination.Intel -> IntelScreen(locale)
                    destination == Destination.You -> ProfileScreen(current, onSignIn)
                    loadFailed -> Page { Body(stringResource(R.string.storage_protected)) }
                    current == null -> Page { Body(stringResource(R.string.commerce_loading)) }
                    destination == Destination.Home -> HomeScreen(current, onSelect)
                    destination == Destination.Work -> WorkScreen(current, saving, ::save)
                    else -> AcademyScreen(locale, studyDomain, current, saving, ::save)
                }
            }
        }
    }
}

@Composable
private fun HomeScreen(data: Journal, onSelect: (Destination) -> Unit) {
    val active = data.missions.filterNot { it.done }
    Page {
        Title(stringResource(R.string.today))
        Panel(primary = true) {
            Body(stringResource(R.string.next_action))
            val mission = active.firstOrNull()
            Text(mission?.title ?: stringResource(R.string.start_mission), style = MaterialTheme.typography.titleLarge)
            mission?.outcome?.takeIf { it.isNotBlank() }?.let { Body(it) }
            Button(onClick = { onSelect(Destination.Work) }) {
                Text(stringResource(if (mission == null) R.string.mission_new else R.string.resume_mission))
            }
        }
        Body(stringResource(R.string.active_missions) + " · " + active.size)
        Panel {
            Body(stringResource(R.string.study_studied) + " · " + data.reviews.size)
            OutlinedButton(onClick = { onSelect(Destination.Academy) }) { Text(stringResource(R.string.open_academy)) }
        }
        Panel {
            Body(stringResource(R.string.briefing_info))
            OutlinedButton(onClick = { onSelect(Destination.Intel) }) { Text(stringResource(R.string.read_briefing)) }
        }
    }
}

@Composable
internal fun PublicLink(label: String, url: String) {
    val context = LocalContext.current
    var failed by remember(url) { mutableStateOf(false) }
    TextButton(onClick = {
        failed = runCatching { context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url))) }.isFailure
    }) { Text(label) }
    if (failed) Body(url)
}

@Composable
private fun ProfileScreen(journal: Journal?, onSignIn: () -> Unit) {
    val scope = rememberCoroutineScope()
    val resolver = LocalContext.current.contentResolver
    var exportFailed by remember { mutableStateOf(false) }
    val export = rememberLauncherForActivityResult(ActivityResultContracts.CreateDocument("application/json")) { uri ->
        if (uri != null && journal != null) {
            scope.launch {
                exportFailed = withContext(Dispatchers.IO) {
                    runCatching { checkNotNull(resolver.openOutputStream(uri)).use { it.write(journal.encoded()) } }.isFailure
                }
            }
        }
    }
    val help = "https://vekaid-t-engine.github.io/vekaid-app/vekaid-help"
    Page {
        Title(stringResource(R.string.dock_you))
        Panel(primary = true) {
            Body(stringResource(R.string.commerce_free_plan_status))
            Text(stringResource(R.string.commerce_guest_mode), style = MaterialTheme.typography.titleLarge)
            Body(stringResource(R.string.commerce_guest_detail))
            TextButton(onClick = onSignIn) { Text(stringResource(R.string.commerce_sign_in_title)) }
        }
        Panel {
            Body(stringResource(R.string.commerce_sync_off))
            OutlinedButton(onClick = { export.launch("VEKAID-Android.json") }, enabled = journal != null) {
                Text(stringResource(R.string.commerce_export_title))
            }
            if (exportFailed) Body(stringResource(R.string.commerce_export_failed))
        }
        Body(stringResource(R.string.commerce_privacy_tracking))
        PublicLink(stringResource(R.string.commerce_privacy_policy), "$help/privacy/index.html")
        PublicLink(stringResource(R.string.commerce_support_title), "$help/support/index.html")
    }
}

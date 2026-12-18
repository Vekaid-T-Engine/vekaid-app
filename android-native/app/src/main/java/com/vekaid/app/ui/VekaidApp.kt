package com.vekaid.app.ui

import android.content.Context
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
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
            GoalsScreen(onBack = { stage = Stage.Welcome }, onFinish = ::finishOnboarding)
        }
        Stage.SignIn -> {
            val back = { stage = if (signInReturnsToApp) Stage.App else Stage.Welcome }
            BackHandler(onBack = back)
            SignInScreen(onClose = back)
        }
        Stage.App -> {
            // System back returns to Home before leaving the app (Android navigation convention).
            BackHandler(enabled = destination != Destination.Home) { destination = Destination.Home }
            MainShell(destination, onSelect = { destination = it },
                onSignIn = { signInReturnsToApp = true; stage = Stage.SignIn })
        }
    }
}

@Composable
private fun Page(content: @Composable () -> Unit) {
    Column(
        Modifier
            .fillMaxSize()
            .systemBarsPadding()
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
private fun Title(text: String) {
    Text(text, style = MaterialTheme.typography.headlineMedium, fontWeight = FontWeight.Bold,
        modifier = Modifier.semantics { heading() })
}

@Composable
private fun Body(text: String, muted: Boolean = true) {
    Text(text, style = MaterialTheme.typography.bodyLarge,
        color = if (muted) MaterialTheme.colorScheme.onSurfaceVariant else MaterialTheme.colorScheme.onSurface)
}

/** A card on a surface level: secondary by default, primary for the one block that leads. */
@Composable
private fun Panel(primary: Boolean = false, content: @Composable () -> Unit) {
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
        Body(stringResource(R.string.onboarding_description))
        Panel(primary = true) {
            Value(R.string.commerce_page1_title, R.string.commerce_page1_body)
            Value(R.string.commerce_page2_title, R.string.commerce_page2_body)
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
    R.string.goal_computer to Destination.Intel,
    R.string.goal_agents to Destination.Work,
    R.string.goal_news to Destination.Intel,
)

@Composable
private fun GoalsScreen(onBack: () -> Unit, onFinish: (Destination) -> Unit) {
    Page {
        TextButton(onClick = onBack) { Text(stringResource(R.string.onboarding_back)) }
        Title(stringResource(R.string.onboarding_question))
        Body(stringResource(R.string.onboarding_optional))
        goals.forEach { (label, target) ->
            OutlinedButton(onClick = { onFinish(target) }, modifier = Modifier.fillMaxWidth()) { Text(stringResource(label)) }
        }
        TextButton(onClick = { onFinish(Destination.Home) }, modifier = Modifier.fillMaxWidth()) {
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
        Text(stringResource(R.string.commerce_sign_in_privacy), style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
}

@Composable
private fun MainShell(destination: Destination, onSelect: (Destination) -> Unit, onSignIn: () -> Unit) {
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
                        label = { Text(stringResource(item.label), maxLines = 1) },
                    )
                }
            }
        },
    ) { padding ->
        when (destination) {
            Destination.You -> ProfileScreen(padding, onSignIn)
            else -> PortingScreen(padding, destination)
        }
    }
}

@Composable
private fun PortingScreen(padding: PaddingValues, destination: Destination) {
    Column(Modifier.padding(padding)) {
        Page {
            Title(stringResource(destination.label))
            Panel(primary = true) {
                Text(stringResource(R.string.android_porting_title), style = MaterialTheme.typography.titleMedium)
                Body(stringResource(R.string.android_porting_body))
            }
        }
    }
}

@Composable
private fun ProfileScreen(padding: PaddingValues, onSignIn: () -> Unit) {
    Column(Modifier.padding(padding)) {
        Page {
            Title(stringResource(R.string.commerce_account_title))
            Panel(primary = true) {
                Text(stringResource(R.string.commerce_guest_mode), style = MaterialTheme.typography.titleMedium)
                Body(stringResource(R.string.commerce_guest_detail))
                TextButton(onClick = onSignIn) { Text(stringResource(R.string.commerce_sign_in_title)) }
            }
            Section(R.string.commerce_subscription_title) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text("VEKAID Premium", style = MaterialTheme.typography.titleMedium, modifier = Modifier.weight(1f))
                    Text(stringResource(R.string.commerce_free_plan_status), color = MaterialTheme.colorScheme.onSurfaceVariant)
                }
                Body(stringResource(R.string.android_offers_unavailable))
            }
            Section(R.string.commerce_sync_title) { Body(stringResource(R.string.commerce_sync_off)) }
            Section(R.string.commerce_privacy_title) {
                Body(stringResource(R.string.commerce_privacy_local), muted = false)
                Body(stringResource(R.string.commerce_privacy_tracking), muted = false)
                Body(stringResource(R.string.commerce_privacy_network), muted = false)
                Body(stringResource(R.string.commerce_privacy_control), muted = false)
                Body(stringResource(R.string.commerce_privacy_policy_pending))
            }
            Section(R.string.commerce_support_title) { Body(stringResource(R.string.commerce_support_pending)) }
        }
    }
}

@Composable
private fun Section(title: Int, content: @Composable () -> Unit) {
    Text(stringResource(title).uppercase(), style = MaterialTheme.typography.labelLarge,
        color = MaterialTheme.colorScheme.secondary, modifier = Modifier.semantics { heading() })
    Panel { content() }
}


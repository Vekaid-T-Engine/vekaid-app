package com.vekaid.app

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import com.vekaid.app.ui.VekaidApp
import com.vekaid.app.ui.VekaidTheme

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        // Edge-to-edge with transparent system bars; content insets are handled in Compose.
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
        setContent { VekaidTheme { VekaidApp() } }
    }
}

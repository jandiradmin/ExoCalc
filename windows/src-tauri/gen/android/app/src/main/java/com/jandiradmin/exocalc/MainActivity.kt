package com.jandiradmin.exocalc

import android.content.Intent
import android.graphics.Color
import android.os.Bundle
import android.view.View
import android.webkit.JavascriptInterface
import android.webkit.WebView
import androidx.activity.SystemBarStyle
import androidx.activity.enableEdgeToEdge
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat

class MainActivity : TauriActivity() {
  override fun onCreate(savedInstanceState: Bundle?) {
    enableEdgeToEdge(
      statusBarStyle = SystemBarStyle.dark(Color.TRANSPARENT),
      navigationBarStyle = SystemBarStyle.dark(Color.TRANSPARENT)
    )
    super.onCreate(savedInstanceState)
    // Keep the page clear of the status bar, the cutout, the navigation bar and the keyboard:
    // the web view shrinks, so the key bar at its bottom sits right above the keyboard.
    val root = findViewById<View>(android.R.id.content)
    root.setBackgroundColor(Color.parseColor("#202124"))
    ViewCompat.setOnApplyWindowInsetsListener(root) { v, insets ->
      val types = WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout() or WindowInsetsCompat.Type.ime()
      val b = insets.getInsets(types)
      v.setPadding(b.left, b.top, b.right, b.bottom)
      WindowInsetsCompat.CONSUMED
    }
  }

  /// window.ExoShare.text("…") in platform.js: the system share sheet.
  override fun onWebViewCreate(webView: WebView) {
    webView.addJavascriptInterface(Share(), "ExoShare")
  }

  inner class Share {
    @JavascriptInterface
    fun text(s: String) = runOnUiThread {
      val send = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, s)
      startActivity(Intent.createChooser(send, null))
    }
  }
}

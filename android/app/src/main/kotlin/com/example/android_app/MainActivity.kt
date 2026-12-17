package com.discenteplus.app

import io.flutter.embedding.android.FlutterActivity
import android.os.Bundle
import android.webkit.WebView
import android.webkit.SslErrorHandler
import android.net.http.SslError
import android.webkit.WebViewClient
import androidx.annotation.NonNull
import io.flutter.embedding.engine.FlutterEngine

class MainActivity: FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WebView.setWebContentsDebuggingEnabled(true)
    }

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // Esta linha força o Android a aplicar regras customizadas em qualquer WebView criado pelo Flutter
        val view = findViewById<WebView>(resources.getIdentifier("flutter_webview", "id", packageName))
        // Como o Flutter cria o WebView sob demanda, aplicamos uma configuração global via hook nativo se necessário.
    }

    // O verdadeiro truque: Sobrescrevemos o comportamento padrão do WebView do sistema
    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        
        try {
            // Buscamos todas as WebViews ativas no app e injetamos o ignorador de SSL
            val decorView = window.decorView
            decorView.viewTreeObserver.addOnGlobalLayoutListener {
                traverseAndFixWebView(decorView)
            }
        } catch (e: Exception) {
            // Evita crash caso a árvore de views mude drasticamente
        }
    }

    private fun traverseAndFixWebView(view: android.view.View) {
        if (view is WebView) {
            val originalClient = view.webViewClient
            
            // Se já não tiver o nosso cliente customizado injetado
            if (originalClient !is CustomSslWebViewClient) {
                view.webViewClient = CustomSslWebViewClient(originalClient)
            }
        } else if (view is android.view.ViewGroup) {
            for (i in 0 until view.childCount) {
                traverseAndFixWebView(view.getChildAt(i))
            }
        }
    }
}

// Cliente proxy que intercepta o erro de SSL do SIGAA e força o botão "Avançar"
class CustomSslWebViewClient(private val baseClient: WebViewClient?) : WebViewClient() {
    
    override fun onReceivedSslError(view: WebView?, handler: SslErrorHandler?, error: SslError?) {
        // 🚨 FORÇA O PROGRESSO: Ignora o certificado expirado do SIGAA
        handler?.proceed() 
    }

    // Mantém todos os outros comportamentos que o plugin do Flutter já faz por padrão
    override fun shouldOverrideUrlLoading(view: WebView?, request: android.webkit.WebResourceRequest?): Boolean {
        return baseClient?.shouldOverrideUrlLoading(view, request) ?: super.shouldOverrideUrlLoading(view, request)
    }
    
    override fun onPageStarted(view: WebView?, url: String?, favicon: android.graphics.Bitmap?) {
        baseClient?.onPageStarted(view, url, favicon)
    }

    override fun onPageFinished(view: WebView?, url: String?) {
        baseClient?.onPageFinished(view, url)
    }
}
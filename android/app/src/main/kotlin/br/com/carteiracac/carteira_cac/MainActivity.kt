package br.com.carteiracac.carteira_cac

import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity

/**
 * local_auth (biometria) exige FlutterFragmentActivity, não FlutterActivity.
 *
 * O conteúdo do app não aparece na miniatura da tela de apps recentes, mas a
 * pessoa continua podendo tirar print dos próprios documentos (FLAG_SECURE
 * permanente impediria isso).
 */
class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            setRecentsScreenshotEnabled(false)
        }
    }

    // Antes do Android 13 não existe a opção acima: a janela só fica "segura"
    // enquanto está saindo da frente, que é quando a miniatura é gerada.
    override fun onPause() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }
}

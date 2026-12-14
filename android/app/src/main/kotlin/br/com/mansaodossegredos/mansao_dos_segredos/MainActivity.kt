package br.com.mansaodossegredos.mansao_dos_segredos

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val updateChannel = "turmora/update_installer"
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, updateChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canInstallApk" -> {
                        val allowed = Build.VERSION.SDK_INT < Build.VERSION_CODES.O || packageManager.canRequestPackageInstalls()
                        result.success(allowed)
                    }
                    "openInstallPermission" -> {
                        try {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName")))
                            }
                            result.success(true)
                        } catch (error: Exception) {
                            result.error("permission_screen_failed", error.message, null)
                        }
                    }
                    "installApk" -> {
                        try {
                            val path = call.argument<String>("path")
                            if (path.isNullOrBlank()) {
                                result.error("apk_path_missing", "Arquivo de atualização não informado.", null)
                                return@setMethodCallHandler
                            }
                            val apkFile = File(path).canonicalFile
                            val updateDirectory = File(cacheDir, "updates").canonicalFile
                            if (!apkFile.path.startsWith(updateDirectory.path + File.separator) || !apkFile.isFile || apkFile.length() == 0L) {
                                result.error("apk_path_invalid", "Arquivo de atualização inválido.", null)
                                return@setMethodCallHandler
                            }
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !packageManager.canRequestPackageInstalls()) {
                                result.error("permission_required", "Permita instalações pela Turmora nas configurações do Android.", null)
                                return@setMethodCallHandler
                            }
                            val apkUri = FileProvider.getUriForFile(this, "$packageName.fileprovider", apkFile)
                            val installIntent = Intent(Intent.ACTION_VIEW).apply {
                                setDataAndType(apkUri, "application/vnd.android.package-archive")
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            startActivity(installIntent)
                            result.success(true)
                        } catch (error: Exception) {
                            result.error("apk_install_failed", error.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}

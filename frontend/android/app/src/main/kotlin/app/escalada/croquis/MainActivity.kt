// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

package app.escalada.croquis

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.graphics.drawable.ColorDrawable
import android.media.ExifInterface
import android.os.Build
import android.provider.Settings
import android.util.Log
import androidx.credentials.CredentialManager
import androidx.credentials.CustomCredential
import androidx.credentials.GetCredentialRequest
import androidx.credentials.exceptions.GetCredentialCancellationException
import androidx.credentials.exceptions.GetCredentialException
import androidx.credentials.exceptions.NoCredentialException
import com.google.android.gms.common.GoogleApiAvailability
import com.google.android.libraries.identity.googleid.GetGoogleIdOption
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.net.HttpURLConnection
import java.net.URI
import java.net.URL
import java.security.MessageDigest
import java.util.UUID
import kotlin.math.min

class MainActivity : FlutterActivity() {
    companion object {
        private const val CANAL_CICLO_VIDA = "app.escalada.croquis/ciclo_vida"
        private const val CANAL_SELETOR_MIDIA = "app.escalada.croquis/seletor_midia"
        private const val CANAL_AUTENTICACAO_NATIVA = "app.escalada.croquis/autenticacao_nativa"
        private const val CODIGO_SELECIONAR_FOTO = 9401
        private const val TAMANHO_AVATAR_PX = 512
        private const val QUALIDADE_AVATAR_WEBP = 80
    }

    private var resultadoPendenteFoto: MethodChannel.Result? = null
    private val escopoPrincipal = CoroutineScope(SupervisorJob() + Dispatchers.Main)

    /**
     * No build descartável de Smoke CI em emulador Android, preserva a mesma
     * `FlutterEngine` em `FlutterEngineCache` caso o SO recrie a `MainActivity`
     * (`RelaunchActivity`) durante o boot de um emulador limpo (`-wipe-data`),
     * impedindo o disparo de uma segunda engine (`2.ui`) sobre o estado já gravado.
     * Em produção (`BuildConfig.ARESTA_SMOKE_CI == false`), delega integralmente ao padrão.
     */
    override fun provideFlutterEngine(context: Context): FlutterEngine? {
        if (BuildConfig.ARESTA_SMOKE_CI && ehEmuladorAndroid()) {
            val cfg = extrairConfiguracaoSmokeValida()
            if (cfg != null) {
                val chave = "aresta_smoke_${cfg.second}"
                val cache = FlutterEngineCache.getInstance()
                val existente = cache.get(chave)
                if (existente != null) {
                    Log.i(
                        "ArestaSmokeCI",
                        "Reutilizando FlutterEngine em cache após recriação da MainActivity (chave=$chave)"
                    )
                    return existente
                }
                val novaEngine = FlutterEngine(context.applicationContext)
                cache.put(chave, novaEngine)
                Log.i(
                    "ArestaSmokeCI",
                    "Criando e cacheando FlutterEngine para jornada de smoke (chave=$chave)"
                )
                return novaEngine
            }
        }
        return super.provideFlutterEngine(context)
    }

    /**
     * Impede a destruição da `FlutterEngine` cacheada durante `RelaunchActivity`
     * exclusivamente no modo de Smoke CI em emulador Android.
     */
    override fun shouldDestroyEngineWithHost(): Boolean {
        if (BuildConfig.ARESTA_SMOKE_CI &&
            ehEmuladorAndroid() &&
            extrairConfiguracaoSmokeValida() != null
        ) {
            return false
        }
        return super.shouldDestroyEngineWithHost()
    }

    /**
     * Registra o canal nativo de ciclo de vida para permitir que o Flutter mova
     * a tarefa para segundo plano (`moveTaskToBack`) ao pressionar Voltar na raiz
     * da tela inicial (`HomeNode`), preservando a `MainActivity` e a `FlutterEngine`
     * vivas em memória em vez de destruí-las com `Activity.finish()`.
     * Também registra os canais nativos de seleção de foto e autenticação via CredentialManager.
     */
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CANAL_CICLO_VIDA
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "minimizarTarefa" -> {
                    val movido = moveTaskToBack(true)
                    result.success(movido)
                }
                "estaEmFirebaseTestLab" -> {
                    val valor = Settings.System.getString(contentResolver, "firebase.test.lab")
                    result.success("true".equals(valor, ignoreCase = true))
                }
                "obterMetadadosBuild" -> {
                    result.success(
                        mapOf(
                            "gitSha" to BuildConfig.ARESTA_GIT_SHA,
                            "gitCommitData" to BuildConfig.ARESTA_GIT_DATA
                        )
                    )
                }
                "diagnosticarAmbienteAppCheck" -> {
                    escopoPrincipal.launch {
                        val dados = withContext(Dispatchers.IO) {
                            coletarDiagnosticoAmbienteAppCheck()
                        }
                        result.success(dados)
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CANAL_SELETOR_MIDIA
        ).setMethodCallHandler { call, result ->
            if (call.method == "selecionarFotoPerfil") {
                if (BuildConfig.ARESTA_SMOKE_CI &&
                    ehEmuladorAndroid() &&
                    extrairConfiguracaoSmokeValida() != null
                ) {
                    val bmp = Bitmap.createBitmap(
                        TAMANHO_AVATAR_PX,
                        TAMANHO_AVATAR_PX,
                        Bitmap.Config.ARGB_8888
                    )
                    bmp.eraseColor(0xFFE05A47.toInt())
                    val saida = ByteArrayOutputStream()
                    val formatoWebp = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                        Bitmap.CompressFormat.WEBP_LOSSY
                    } else {
                        @Suppress("DEPRECATION")
                        Bitmap.CompressFormat.WEBP
                    }
                    bmp.compress(formatoWebp, QUALIDADE_AVATAR_WEBP, saida)
                    result.success(saida.toByteArray())
                    return@setMethodCallHandler
                }
                resultadoPendenteFoto?.success(null)
                resultadoPendenteFoto = result
                try {
                    val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
                        type = "image/*"
                        addCategory(Intent.CATEGORY_OPENABLE)
                    }
                    startActivityForResult(
                        Intent.createChooser(intent, "Selecionar foto de perfil"),
                        CODIGO_SELECIONAR_FOTO
                    )
                } catch (_: Exception) {
                    resultadoPendenteFoto = null
                    result.success(null)
                }
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CANAL_AUTENTICACAO_NATIVA
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "solicitarIdTokenGoogle" -> {
                    val webClientId = call.argument<String>("webClientId")?.trim().orEmpty()
                    val rawNonce = call.argument<String>("rawNonce")?.trim().orEmpty()
                    if (webClientId.isEmpty()) {
                        result.success(
                            mapOf(
                                "erroCodigo" to "configuracao_invalida",
                                "erroMensagem" to "webClientId ausente"
                            )
                        )
                        return@setMethodCallHandler
                    }
                    if (BuildConfig.ARESTA_SMOKE_CI && ehEmuladorAndroid()) {
                        val cfgSmoke = extrairConfiguracaoSmokeValida()
                        if (cfgSmoke != null) {
                            solicitarIdTokenLoopbackSmoke(
                                servidorUrl = cfgSmoke.first,
                                webClientId = webClientId,
                                rawNonceParam = rawNonce,
                                result = result
                            )
                            return@setMethodCallHandler
                        }
                    }
                    iniciarLoginNativoGoogle(
                        webClientId = webClientId,
                        rawNonce = rawNonce,
                        result = result
                    )
                }
                "solicitarIdTokenApple" -> {
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        if (BuildConfig.ARESTA_SMOKE_CI && ehEmuladorAndroid()) {
            MethodChannel(
                flutterEngine.dartExecutor.binaryMessenger,
                "app.escalada.croquis/smoke_ci"
            ).setMethodCallHandler { call, result ->
                if (call.method == "obterConfiguracaoSmoke") {
                    val cfg = extrairConfiguracaoSmokeValida()
                    if (cfg != null) {
                        result.success(
                            mapOf(
                                "ativo" to true,
                                "servidorUrl" to cfg.first,
                                "token" to cfg.second
                            )
                        )
                    } else {
                        result.success(mapOf("ativo" to false))
                    }
                } else {
                    result.notImplemented()
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
    }

    private fun coletarDiagnosticoAmbienteAppCheck(): Map<String, Any> {
        val gmsStatusCodigo = try {
            GoogleApiAvailability.getInstance().isGooglePlayServicesAvailable(this)
        } catch (_: Exception) {
            -1
        }
        return mapOf(
            "gmsStatusCodigo" to gmsStatusCodigo,
            "gmsVersao" to obterVersaoPacote("com.google.android.gms"),
            "gmsHabilitado" to estaPacoteHabilitado("com.google.android.gms"),
            "playStoreVersao" to obterVersaoPacote("com.android.vending"),
            "playStoreHabilitada" to estaPacoteHabilitado("com.android.vending")
        )
    }

    private fun obterVersaoPacote(nomePacote: String): Long {
        return try {
            val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(
                    nomePacote,
                    PackageManager.PackageInfoFlags.of(0)
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(nomePacote, 0)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                info.longVersionCode
            } else {
                @Suppress("DEPRECATION")
                info.versionCode.toLong()
            }
        } catch (_: Exception) {
            -1L
        }
    }

    private fun estaPacoteHabilitado(nomePacote: String): Boolean {
        return try {
            val appInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getApplicationInfo(
                    nomePacote,
                    PackageManager.ApplicationInfoFlags.of(0)
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.getApplicationInfo(nomePacote, 0)
            }
            appInfo.enabled
        } catch (_: Exception) {
            false
        }
    }

    private fun ehEmuladorAndroid(): Boolean {
        return Build.FINGERPRINT.contains("generic", ignoreCase = true) ||
            Build.HARDWARE.contains("ranchu", ignoreCase = true) ||
            Build.HARDWARE.contains("goldfish", ignoreCase = true) ||
            Build.PRODUCT.contains("sdk_gphone", ignoreCase = true) ||
            Build.MODEL.contains("Emulator", ignoreCase = true) ||
            Build.MODEL.contains("Android SDK built for", ignoreCase = true)
    }

    private fun extrairConfiguracaoSmokeValida(): Pair<String, String>? {
        val srvBruto = intent?.getStringExtra("smoke_server")?.trim()?.trimEnd('/').orEmpty()
        val tokBruto = intent?.getStringExtra("smoke_token")?.trim().orEmpty()
        if (srvBruto.isEmpty() || tokBruto.isEmpty()) return null
        return try {
            val uri = URI(srvBruto)
            val host = uri.host?.lowercase().orEmpty()
            val hostsLoopback = setOf("10.0.2.2", "127.0.0.1", "localhost")
            if (uri.scheme == "http" && uri.port > 0 && hostsLoopback.contains(host)) {
                Pair("http://$host:${uri.port}", tokBruto)
            } else {
                null
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun solicitarIdTokenLoopbackSmoke(
        servidorUrl: String,
        webClientId: String,
        rawNonceParam: String,
        result: MethodChannel.Result
    ) {
        escopoPrincipal.launch {
            try {
                val mapa = withContext(Dispatchers.IO) {
                    val rawNonce = rawNonceParam.ifEmpty {
                        UUID.randomUUID().toString().replace("-", "")
                    }
                    val nonceHash = sha256Hex(rawNonce)
                    val url = URL("$servidorUrl/__smoke__/oidc-token")
                    val conn = (url.openConnection() as HttpURLConnection).apply {
                        requestMethod = "POST"
                        connectTimeout = 5000
                        readTimeout = 5000
                        doOutput = true
                        setRequestProperty("Content-Type", "application/json")
                    }
                    val payloadReq = JSONObject().apply {
                        put("rawNonce", rawNonce)
                        put("nonceHash", nonceHash)
                        put("webClientId", webClientId)
                        put("provedor", "google")
                    }.toString()
                    conn.outputStream.use { it.write(payloadReq.toByteArray(Charsets.UTF_8)) }
                    val codigo = conn.responseCode
                    val texto = (if (codigo in 200..299) conn.inputStream else conn.errorStream)
                        ?.bufferedReader(Charsets.UTF_8)
                        ?.use { it.readText() }
                        .orEmpty()
                    if (codigo !in 200..299) {
                        mapOf(
                            "erroCodigo" to "smoke_http_$codigo",
                            "erroMensagem" to "HTTP $codigo: $texto"
                        )
                    } else {
                        val json = JSONObject(texto)
                        mapOf(
                            "idToken" to json.optString("idToken"),
                            "nonce" to json.optString("nonce", rawNonce),
                            "email" to json.optString("email", ""),
                            "nomeExibicao" to json.optString("nomeExibicao", "Escalador Smoke CI"),
                            "cancelado" to false
                        )
                    }
                }
                result.success(mapa)
            } catch (e: Exception) {
                result.success(
                    mapOf(
                        "erroCodigo" to e.javaClass.simpleName,
                        "erroMensagem" to (e.message ?: e.javaClass.simpleName)
                    )
                )
            }
        }
    }

    private fun iniciarLoginNativoGoogle(
        webClientId: String,
        rawNonce: String,
        result: MethodChannel.Result
    ) {
        val contexto = this
        escopoPrincipal.launch {
            try {
                val nonceHash = if (rawNonce.isNotEmpty()) sha256Hex(rawNonce) else null
                val construtorOpcao = GetGoogleIdOption.Builder()
                    .setFilterByAuthorizedAccounts(false)
                    .setServerClientId(webClientId)
                    .setAutoSelectEnabled(false)
                if (nonceHash != null) {
                    construtorOpcao.setNonce(nonceHash)
                }
                val opcaoGoogle = construtorOpcao.build()
                val requisicao = GetCredentialRequest.Builder()
                    .addCredentialOption(opcaoGoogle)
                    .build()

                val gerenciador = CredentialManager.create(contexto)
                val resposta = gerenciador.getCredential(
                    request = requisicao,
                    context = contexto
                )

                val credencial = resposta.credential
                if (credencial is CustomCredential &&
                    credencial.type == GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL
                ) {
                    val tokenGoogle = GoogleIdTokenCredential.createFrom(credencial.data)
                    result.success(
                        mapOf(
                            "idToken" to tokenGoogle.idToken,
                            "nonce" to rawNonce.ifEmpty { null },
                            "email" to tokenGoogle.id,
                            "nomeExibicao" to tokenGoogle.displayName,
                            "fotoUrl" to tokenGoogle.profilePictureUri?.toString(),
                            "cancelado" to false
                        )
                    )
                } else {
                    result.success(
                        mapOf(
                            "erroCodigo" to "credencial_inesperada",
                            "erroMensagem" to "Credencial inesperada: ${credencial.type}"
                        )
                    )
                }
            } catch (_: GetCredentialCancellationException) {
                result.success(mapOf("cancelado" to true))
            } catch (e: NoCredentialException) {
                result.success(
                    mapOf(
                        "erroCodigo" to "sem_credencial_dispositivo",
                        "erroMensagem" to (e.message ?: "No credentials available")
                    )
                )
            } catch (e: GetCredentialException) {
                result.success(
                    mapOf(
                        "erroCodigo" to e.type,
                        "erroMensagem" to (e.message ?: e.javaClass.simpleName)
                    )
                )
            } catch (e: Exception) {
                result.success(
                    mapOf(
                        "erroCodigo" to e.javaClass.simpleName,
                        "erroMensagem" to (e.message ?: e.javaClass.simpleName)
                    )
                )
            }
        }
    }

    private fun sha256Hex(texto: String): String {
        val digest = MessageDigest.getInstance("SHA-256")
        val bytes = digest.digest(texto.toByteArray(Charsets.UTF_8))
        return bytes.joinToString("") { "%02x".format(it) }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == CODIGO_SELECIONAR_FOTO) {
            val callback = resultadoPendenteFoto
            resultadoPendenteFoto = null
            if (resultCode != Activity.RESULT_OK || data?.data == null) {
                callback?.success(null)
                return
            }
            val uri = data.data!!
            escopoPrincipal.launch {
                val bytesProcessados = withContext(Dispatchers.Default) {
                    try {
                        val bytesOriginais = contentResolver.openInputStream(uri)?.use { stream ->
                            stream.readBytes()
                        }
                        if (bytesOriginais == null || bytesOriginais.isEmpty()) {
                            null
                        } else {
                            val bitmapDecodificado = BitmapFactory.decodeByteArray(
                                bytesOriginais,
                                0,
                                bytesOriginais.size
                            )
                            if (bitmapDecodificado == null) {
                                null
                            } else {
                                val bitmapOrientado = corrigirOrientacaoExif(
                                    bytesOriginais,
                                    bitmapDecodificado
                                )
                                val lado = min(bitmapOrientado.width, bitmapOrientado.height)
                                val x = (bitmapOrientado.width - lado) / 2
                                val y = (bitmapOrientado.height - lado) / 2
                                val quadrado = Bitmap.createBitmap(bitmapOrientado, x, y, lado, lado)
                                val redimensionado = Bitmap.createScaledBitmap(
                                    quadrado,
                                    TAMANHO_AVATAR_PX,
                                    TAMANHO_AVATAR_PX,
                                    true
                                )
                                val saida = ByteArrayOutputStream()
                                val formatoWebp = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                                    Bitmap.CompressFormat.WEBP_LOSSY
                                } else {
                                    @Suppress("DEPRECATION")
                                    Bitmap.CompressFormat.WEBP
                                }
                                redimensionado.compress(formatoWebp, QUALIDADE_AVATAR_WEBP, saida)
                                saida.toByteArray()
                            }
                        }
                    } catch (_: Exception) {
                        null
                    }
                }
                callback?.success(bytesProcessados)
            }
        }
    }

    /**
     * Lê o metadado EXIF `TAG_ORIENTATION` dos bytes originais da foto e aplica a matriz
     * de rotação/espelhamento correspondente para evitar que fotos da câmera em modo
     * retrato fiquem tombadas em 90 graus após `BitmapFactory.decodeByteArray`.
     */
    private fun corrigirOrientacaoExif(bytesOriginais: ByteArray, bitmap: Bitmap): Bitmap {
        return try {
            val exif = ExifInterface(ByteArrayInputStream(bytesOriginais))
            val orientacao = exif.getAttributeInt(
                ExifInterface.TAG_ORIENTATION,
                ExifInterface.ORIENTATION_NORMAL
            )
            val matriz = Matrix()
            when (orientacao) {
                ExifInterface.ORIENTATION_ROTATE_90 -> matriz.postRotate(90f)
                ExifInterface.ORIENTATION_ROTATE_180 -> matriz.postRotate(180f)
                ExifInterface.ORIENTATION_ROTATE_270 -> matriz.postRotate(270f)
                ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> matriz.postScale(-1f, 1f)
                ExifInterface.ORIENTATION_FLIP_VERTICAL -> matriz.postScale(1f, -1f)
                ExifInterface.ORIENTATION_TRANSPOSE -> {
                    matriz.postRotate(90f)
                    matriz.postScale(-1f, 1f)
                }
                ExifInterface.ORIENTATION_TRANSVERSE -> {
                    matriz.postRotate(270f)
                    matriz.postScale(-1f, 1f)
                }
                else -> return bitmap
            }
            Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matriz, true)
        } catch (_: Exception) {
            bitmap
        }
    }

    /**
     * Altera o fundo da janela nativa para a cor escura do tema (`#181312` deepBasalt)
     * assim que a atividade vai para segundo plano pela primeira vez.
     */
    override fun onStop() {
        super.onStop()
        window.setBackgroundDrawable(ColorDrawable(0xFF181312.toInt()))
    }

    override fun onDestroy() {
        if (BuildConfig.ARESTA_SMOKE_CI && ehEmuladorAndroid()) {
            Log.i(
                "ArestaSmokeCI",
                "MainActivity.onDestroy(isFinishing=$isFinishing, isChangingConfigurations=$isChangingConfigurations)"
            )
        }
        escopoPrincipal.cancel()
        super.onDestroy()
    }
}

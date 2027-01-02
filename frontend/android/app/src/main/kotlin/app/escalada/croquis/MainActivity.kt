// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

package app.escalada.croquis

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.drawable.ColorDrawable
import android.os.Build
import android.provider.Settings
import android.util.Log
import androidx.credentials.CredentialManager
import androidx.credentials.CustomCredential
import androidx.credentials.GetCredentialRequest
import androidx.credentials.exceptions.GetCredentialCancellationException
import androidx.credentials.exceptions.GetCredentialException
import androidx.credentials.exceptions.NoCredentialException
import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailability
import com.google.android.libraries.identity.googleid.GetGoogleIdOption
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential
import com.google.android.play.core.ktx.launchReview
import com.google.android.play.core.ktx.requestReview
import com.google.android.play.core.review.ReviewException
import com.google.android.play.core.review.ReviewManagerFactory
import com.google.android.play.core.review.model.ReviewErrorCode
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URI
import java.net.URL
import java.security.MessageDigest
import java.util.UUID
import java.util.concurrent.atomic.AtomicBoolean

class MainActivity : FlutterActivity() {
    companion object {
        private const val CANAL_CICLO_VIDA = "app.escalada.croquis/ciclo_vida"
        private const val CANAL_AUTENTICACAO_NATIVA = "app.escalada.croquis/autenticacao_nativa"
        private const val CANAL_AVALIACAO_LOJA = "app.escalada.croquis/avaliacao_loja"
    }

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
                    val flagTestLab = Settings.System.getString(contentResolver, "firebase.test.lab")
                    val versaoKernel = DetectorAmbienteAutomacaoLoja.lerVersaoKernelSegura()
                    val abisSuportadas = Build.SUPPORTED_ABIS ?: emptyArray()
                    result.success(
                        DetectorAmbienteAutomacaoLoja.ehAmbienteAutomacaoLoja(
                            flagFirebaseTestLab = flagTestLab,
                            versaoKernel = versaoKernel,
                            abisSuportadas = abisSuportadas
                        )
                    )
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

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CANAL_AVALIACAO_LOJA
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "estaEmAmbienteTeste" -> {
                    result.success(ehAmbienteTesteAvaliacaoLoja())
                }
                "solicitarAvaliacaoNativa" -> {
                    iniciarAvaliacaoNativaLoja(result)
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

    private fun ehAmbienteTesteAvaliacaoLoja(): Boolean {
        if (BuildConfig.ARESTA_SMOKE_CI) {
            return true
        }
        val flagTestLab = Settings.System.getString(contentResolver, "firebase.test.lab")
        val versaoKernel = DetectorAmbienteAutomacaoLoja.lerVersaoKernelSegura()
        val abisSuportadas = Build.SUPPORTED_ABIS ?: emptyArray()
        return DetectorAmbienteAutomacaoLoja.ehAmbienteAutomacaoLoja(
            flagFirebaseTestLab = flagTestLab,
            versaoKernel = versaoKernel,
            abisSuportadas = abisSuportadas
        )
    }

    private fun iniciarAvaliacaoNativaLoja(result: MethodChannel.Result) {
        val respondeu = AtomicBoolean(false)
        fun responder(payload: Map<String, Any?>) {
            if (respondeu.compareAndSet(false, true)) {
                result.success(payload)
            }
        }

        if (ehAmbienteTesteAvaliacaoLoja()) {
            responder(
                mapOf(
                    "status" to "indisponivel",
                    "codigoErro" to "ambiente_teste"
                )
            )
            return
        }

        val statusGms = try {
            GoogleApiAvailability.getInstance().isGooglePlayServicesAvailable(this)
        } catch (_: Exception) {
            -1
        }
        if (statusGms != ConnectionResult.SUCCESS) {
            responder(
                mapOf(
                    "status" to "indisponivel",
                    "codigoErro" to "google_play_services_indisponivel",
                    "mensagemErro" to "Google Play Services indisponivel (codigo=$statusGms)"
                )
            )
            return
        }

        if (!estaPacoteHabilitado("com.android.vending")) {
            responder(
                mapOf(
                    "status" to "indisponivel",
                    "codigoErro" to "play_store_indisponivel",
                    "mensagemErro" to "Google Play Store ausente ou desabilitada."
                )
            )
            return
        }

        escopoPrincipal.launch {
            try {
                val gerenciador = ReviewManagerFactory.create(this@MainActivity)
                val infoRevisao = gerenciador.requestReview()
                gerenciador.launchReview(this@MainActivity, infoRevisao)
                responder(mapOf("status" to "solicitado"))
            } catch (_: CancellationException) {
                responder(
                    mapOf(
                        "status" to "indisponivel",
                        "codigoErro" to "atividade_encerrada"
                    )
                )
            } catch (e: ReviewException) {
                if (e.errorCode == ReviewErrorCode.PLAY_STORE_NOT_FOUND ||
                    e.errorCode == ReviewErrorCode.INVALID_REQUEST
                ) {
                    responder(
                        mapOf(
                            "status" to "indisponivel",
                            "codigoErro" to "play_store_indisponivel",
                            "mensagemErro" to (e.message ?: "ReviewErrorCode=${e.errorCode}")
                        )
                    )
                } else {
                    responder(
                        mapOf(
                            "status" to "erro",
                            "codigoErro" to "review_${e.errorCode}",
                            "mensagemErro" to (e.message ?: "ReviewException=${e.errorCode}")
                        )
                    )
                }
            } catch (e: Exception) {
                responder(
                    mapOf(
                        "status" to "erro",
                        "codigoErro" to e.javaClass.simpleName,
                        "mensagemErro" to (e.message ?: e.javaClass.simpleName)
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

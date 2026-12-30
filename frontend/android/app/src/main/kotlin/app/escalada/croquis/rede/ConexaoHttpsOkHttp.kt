// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

package app.escalada.croquis.rede

import okhttp3.Call
import okhttp3.Headers
import okhttp3.MediaType.Companion.toMediaTypeOrNull
import okhttp3.OkHttpClient
import okhttp3.Protocol
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import okhttp3.Response
import java.io.ByteArrayOutputStream
import java.io.FileNotFoundException
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.lang.reflect.InvocationTargetException
import java.lang.reflect.Method
import java.net.Proxy
import java.net.URL
import java.security.KeyStore
import java.security.cert.Certificate
import java.util.Collections
import java.util.Locale
import java.util.concurrent.TimeUnit
import javax.net.ssl.HttpsURLConnection
import javax.net.ssl.SSLPeerUnverifiedException
import javax.net.ssl.TrustManagerFactory
import javax.net.ssl.X509TrustManager

/**
 * Implementação de [HttpsURLConnection] sobre [OkHttpClient] (OkHttp 5) com suporte nativo
 * a Happy Eyeballs (`fastFallback`), timeouts defensivos e tolerância a cabeçalhos `null`.
 *
 * Mantém fidelidade ao contrato esperado pelos SDKs Android do Firebase e do Sentry:
 * - Estende [HttpsURLConnection] (compatível com o cast direto em `firebase-crashlytics`);
 * - Promove `GET` com `doOutput == true` para `POST` (como faz `firebase-appcheck` `NetworkClient`);
 * - Suporta `connect()` chamado antes de `getOutputStream()` (como faz `io.sentry.transport.HttpConnection`);
 * - Ignora cabeçalhos com chave ou valor `null` (imune a `firebase-android-sdk#8832`);
 * - Preserva `readTimeout == 0` para hosts de streaming `realtime` (`ConfigRealtimeHttpClient`),
 *   enquanto aplica timeouts seguros quando RPCs comuns omitem `connectTimeout`/`readTimeout`.
 */
class ConexaoHttpsOkHttp(
    url: URL,
    private val clienteBase: OkHttpClient,
    private val proxyConexao: Proxy? = null
) : HttpsURLConnection(url) {

    companion object {
        /**
         * Referência em cache para [Call.execute] invocada diretamente para impedir que o plugin
         * de bytecode ASM do `firebase-perf` reescreva a camada de transporte HTTPS em
         * `FirebasePerfOkHttpClient.execute`, evitando dupla instrumentação e auto-rastreamento
         * quando o próprio `FirebasePerformance` (`CctTransportBackend`) envia métricas.
         */
        private val metodoExecutarChamada: Method = Call::class.java.getMethod("execute")
    }

    private val cabecalhosRequisicao = mutableListOf<Pair<String, String>>()
    private var bufferSaida: ByteArrayOutputStream? = null

    @Volatile
    private var chamadaAtiva: Call? = null

    @Volatile
    private var resposta: Response? = null

    private var erroExecucao: IOException? = null

    /**
     * Calcula o timeout efetivo de conexão TCP/TLS em milissegundos, protegendo contra
     * `connectTimeout == 0` (infinito) deixado pelo `NetworkClient` do Firebase App Check.
     */
    internal fun resolverConnectTimeoutEfetivoMs(): Long {
        val configurado = connectTimeout.toLong()
        return if (configurado > 0L) configurado else FabricaConexaoHttpsOkHttp.TIMEOUT_CONEXAO_PADRAO_MS
    }

    /**
     * Calcula o timeout efetivo de leitura em milissegundos, preservando `0` (ilimitado) apenas
     * em hosts de streaming `realtime` (ex.: `firebaseremoteconfigrealtime.googleapis.com`).
     */
    internal fun resolverReadTimeoutEfetivoMs(): Long {
        val configurado = readTimeout.toLong()
        if (configurado > 0L) return configurado
        val host = url.host.orEmpty()
        if (host.contains("realtime", ignoreCase = true)) {
            return 0L
        }
        return FabricaConexaoHttpsOkHttp.TIMEOUT_LEITURA_PADRAO_MS
    }

    override fun setRequestProperty(key: String?, value: String?) {
        if (key == null || value == null) return
        cabecalhosRequisicao.removeAll { it.first.equals(key, ignoreCase = true) }
        cabecalhosRequisicao.add(key to value)
    }

    override fun addRequestProperty(key: String?, value: String?) {
        if (key == null || value == null) return
        cabecalhosRequisicao.add(key to value)
    }

    override fun getRequestProperty(key: String?): String? {
        if (key == null) return null
        return cabecalhosRequisicao.lastOrNull { it.first.equals(key, ignoreCase = true) }?.second
    }

    override fun getRequestProperties(): Map<String, List<String>> {
        val mapa = linkedMapOf<String, MutableList<String>>()
        for ((chave, valor) in cabecalhosRequisicao) {
            mapa.getOrPut(chave) { mutableListOf() }.add(valor)
        }
        return Collections.unmodifiableMap(mapa.mapValues { Collections.unmodifiableList(it.value) })
    }

    override fun getOutputStream(): OutputStream {
        doOutput = true
        val existente = bufferSaida
        if (existente != null) return existente
        val novo = ByteArrayOutputStream()
        bufferSaida = novo
        return novo
    }

    override fun connect() {
        // Quando há corpo de saída (ex.: Sentry chama connect() antes de getOutputStream()),
        // o disparo efetivo ocorre de forma preguiçosa na leitura da resposta para não enviar corpo vazio.
        if (doOutput) {
            connected = true
            return
        }
        executarSeNecessario()
    }

    override fun getResponseCode(): Int {
        val resp = executarSeNecessario()
        responseCode = resp.code
        responseMessage = resp.message
        return resp.code
    }

    override fun getResponseMessage(): String {
        val resp = executarSeNecessario()
        responseCode = resp.code
        responseMessage = resp.message
        return resp.message
    }

    override fun getInputStream(): InputStream {
        val resp = executarSeNecessario()
        if (resp.code >= HTTP_BAD_REQUEST) {
            if (resp.code == HTTP_NOT_FOUND || resp.code == HTTP_GONE) {
                throw FileNotFoundException(url.toString())
            }
            throw IOException("HTTP ${resp.code} ${resp.message} em $url")
        }
        return resp.body.byteStream()
    }

    override fun getErrorStream(): InputStream? {
        val resp = resposta ?: return null
        if (resp.code < HTTP_BAD_REQUEST) return null
        return resp.body.byteStream()
    }

    override fun getHeaderField(name: String?): String? {
        val resp = executarSeNecessarioSeguro() ?: return null
        if (name == null) return formatarLinhaStatus(resp)
        return resp.headers.values(name).lastOrNull()
    }

    override fun getHeaderField(n: Int): String? {
        val resp = executarSeNecessarioSeguro() ?: return null
        if (n < 0) return null
        if (n == 0) return formatarLinhaStatus(resp)
        val indice = n - 1
        return if (indice < resp.headers.size) resp.headers.value(indice) else null
    }

    override fun getHeaderFieldKey(n: Int): String? {
        val resp = executarSeNecessarioSeguro() ?: return null
        if (n <= 0) return null
        val indice = n - 1
        return if (indice < resp.headers.size) resp.headers.name(indice) else null
    }

    override fun getHeaderFields(): Map<String?, List<String>> {
        val resp = executarSeNecessarioSeguro() ?: return emptyMap()
        val mapa = linkedMapOf<String?, MutableList<String>>()
        mapa[null] = mutableListOf(formatarLinhaStatus(resp))
        val headers: Headers = resp.headers
        for (i in 0 until headers.size) {
            val nome = headers.name(i)
            mapa.getOrPut(nome) { mutableListOf() }.add(headers.value(i))
        }
        return Collections.unmodifiableMap(mapa.mapValues { Collections.unmodifiableList(it.value) })
    }

    override fun getCipherSuite(): String? {
        return resposta?.handshake?.cipherSuite?.javaName
    }

    override fun getLocalCertificates(): Array<Certificate>? {
        val certs = resposta?.handshake?.localCertificates
        return if (certs.isNullOrEmpty()) null else certs.toTypedArray()
    }

    override fun getServerCertificates(): Array<Certificate> {
        val certs = resposta?.handshake?.peerCertificates
        if (certs.isNullOrEmpty()) {
            throw SSLPeerUnverifiedException("Handshake TLS ainda não concluído ou sem certificados do servidor.")
        }
        return certs.toTypedArray()
    }

    override fun usingProxy(): Boolean {
        return proxyConexao != null && proxyConexao.type() != Proxy.Type.DIRECT
    }

    override fun disconnect() {
        chamadaAtiva?.cancel()
        runCatching { resposta?.close() }
    }

    private fun executarSeNecessarioSeguro(): Response? {
        return try {
            executarSeNecessario()
        } catch (_: IOException) {
            null
        }
    }

    @Synchronized
    private fun executarSeNecessario(): Response {
        resposta?.let { return it }
        erroExecucao?.let { throw it }

        connected = true
        val metodoEfetivo = resolverMetodoHttpEfetivo()
        val corpo = construirCorpoRequisicao(metodoEfetivo)

        val construtorReq = Request.Builder().url(url)
        for ((chave, valor) in cabecalhosRequisicao) {
            construtorReq.addHeader(chave, valor)
        }
        construtorReq.method(metodoEfetivo, corpo)

        val clienteEfetivo = construirClientePorConexao()
        val chamada = clienteEfetivo.newCall(construtorReq.build())
        chamadaAtiva = chamada

        return try {
            val resp = executarChamadaSemReescritaPerf(chamada)
            resposta = resp
            responseCode = resp.code
            responseMessage = resp.message
            resp
        } catch (e: IOException) {
            erroExecucao = e
            throw e
        }
    }

    private fun executarChamadaSemReescritaPerf(chamada: Call): Response {
        return try {
            metodoExecutarChamada.invoke(chamada) as Response
        } catch (e: InvocationTargetException) {
            when (val causa = e.targetException) {
                is IOException -> throw causa
                is RuntimeException -> throw causa
                is Error -> throw causa
                else -> throw IOException("Falha ao executar chamada OkHttp", causa)
            }
        }
    }

    private fun resolverMetodoHttpEfetivo(): String {
        val metodoAtual = (method ?: "GET").uppercase(Locale.ROOT)
        return if (metodoAtual == "GET" && doOutput) "POST" else metodoAtual
    }

    private fun construirCorpoRequisicao(metodoEfetivo: String): okhttp3.RequestBody? {
        if (metodoEfetivo == "GET" || metodoEfetivo == "HEAD") {
            return null
        }
        val exigeCorpo = metodoEfetivo in setOf("POST", "PUT", "PATCH", "PROPPATCH", "REPORT")
        val bytes = bufferSaida?.toByteArray()
        if (bytes == null && !exigeCorpo && !doOutput) {
            return null
        }
        val tipoConteudo = getRequestProperty("Content-Type")?.toMediaTypeOrNull()
        return (bytes ?: ByteArray(0)).toRequestBody(tipoConteudo)
    }

    private fun construirClientePorConexao(): OkHttpClient {
        val builder = clienteBase.newBuilder()
            .connectTimeout(resolverConnectTimeoutEfetivoMs(), TimeUnit.MILLISECONDS)
            .readTimeout(resolverReadTimeoutEfetivoMs(), TimeUnit.MILLISECONDS)
            .followRedirects(instanceFollowRedirects)
            .followSslRedirects(instanceFollowRedirects)

        if (proxyConexao != null) {
            builder.proxy(proxyConexao)
        }
        val verificadorAtual = hostnameVerifier
        if (verificadorAtual != null && verificadorAtual !== getDefaultHostnameVerifier()) {
            builder.hostnameVerifier(verificadorAtual)
        }
        val sslFactoryAtual = sslSocketFactory
        if (sslFactoryAtual != null && sslFactoryAtual !== getDefaultSSLSocketFactory()) {
            obterTrustManagerPadraoSistema()?.let { trustManager ->
                builder.sslSocketFactory(sslFactoryAtual, trustManager)
            }
        }
        return builder.build()
    }

    private fun obterTrustManagerPadraoSistema(): X509TrustManager? {
        return runCatching {
            val fabrica = TrustManagerFactory.getInstance(TrustManagerFactory.getDefaultAlgorithm())
            fabrica.init(null as KeyStore?)
            fabrica.trustManagers.filterIsInstance<X509TrustManager>().firstOrNull()
        }.getOrNull()
    }

    private fun formatarLinhaStatus(resp: Response): String {
        val protocolo = if (resp.protocol == Protocol.HTTP_1_0) "HTTP/1.0" else "HTTP/1.1"
        return if (resp.message.isNotEmpty()) {
            "$protocolo ${resp.code} ${resp.message}"
        } else {
            "$protocolo ${resp.code}"
        }
    }
}

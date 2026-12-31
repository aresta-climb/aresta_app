// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

package app.escalada.croquis.rede

import android.util.Log
import okhttp3.OkHttpClient
import java.net.Proxy
import java.net.URL
import java.net.URLConnection
import java.net.URLStreamHandler
import java.net.URLStreamHandlerFactory
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Fábrica global de `URLStreamHandler` para conexões `https://` respaldada por OkHttp 5
 * com `fastFallback = true` (RFC 8305 — Happy Eyeballs) e timeouts seguros por padrão.
 *
 * Motivação: no Android, SDKs nativos do Firebase (`firebase-appcheck`, `firebase-installations`,
 * `firebase-config`, `firebase-crashlytics` e `transport-backend-cct`) usam `java.net.HttpURLConnection`
 * legado sem Happy Eyeballs — e `firebase-appcheck` (`NetworkClient.java`) sequer define
 * `connectTimeout`/`readTimeout`. Em redes Wi-Fi residenciais com rota IPv6 em buraco negro,
 * os 8 registros `AAAA` do Google fazem essas chamadas travarem por minutos.
 *
 * Ao interceptar exclusivamente o protocolo `https` (deixando `http`, `file`, `jar`, etc. intactos)
 * e devolver uma subclasse real de [javax.net.ssl.HttpsURLConnection], esta fábrica acelera a queda
 * para IPv4 para ~250 ms em todos os SDKs Java do processo sem quebrar o cast de `HttpsURLConnection`
 * no Crashlytics nem falhar com cabeçalhos `null` (`firebase-android-sdk#8832`).
 */
class FabricaConexaoHttpsOkHttp(
    private val clienteBase: OkHttpClient = criarClientePadrao()
) : URLStreamHandlerFactory {

    companion object {
        private const val TAG = "FabricaHttpsOkHttp"

        /** Timeout padrão de conexão TCP/TLS aplicado quando o chamador deixa `connectTimeout == 0`. */
        const val TIMEOUT_CONEXAO_PADRAO_MS = 15_000L

        /** Timeout padrão de leitura aplicado em RPCs comuns quando o chamador deixa `readTimeout == 0`. */
        const val TIMEOUT_LEITURA_PADRAO_MS = 30_000L

        /** Timeout padrão de escrita para requisições enviadas pelo cliente base. */
        const val TIMEOUT_ESCRITA_PADRAO_MS = 30_000L

        private val instaladaGlobalmente = AtomicBoolean(false)

        /**
         * Constrói o [OkHttpClient] compartilhado com Happy Eyeballs (`fastFallback = true`)
         * e pool de conexões reutilizado entre todas as conexões HTTPS abertas pelo processo.
         */
        fun criarClientePadrao(): OkHttpClient = OkHttpClient.Builder()
            .fastFallback(true)
            .connectTimeout(TIMEOUT_CONEXAO_PADRAO_MS, TimeUnit.MILLISECONDS)
            .readTimeout(TIMEOUT_LEITURA_PADRAO_MS, TimeUnit.MILLISECONDS)
            .writeTimeout(TIMEOUT_ESCRITA_PADRAO_MS, TimeUnit.MILLISECONDS)
            .retryOnConnectionFailure(true)
            .build()

        /**
         * Instala globalmente a fábrica via [URL.setURLStreamHandlerFactory] de forma idempotente.
         *
         * Deve ser invocada em `Application.attachBaseContext` para entrar em vigor antes de
         * qualquer `ContentProvider` (`FirebaseInitProvider`, `SentryInitProvider`, `WorkManager`).
         * Caso outra camada da JVM já tenha registrado uma fábrica anteriormente, absorve o [Error]
         * de forma segura sem derrubar o processo.
         *
         * @return `true` se a instalação ocorreu nesta chamada; `false` se já estava instalada ou se a JVM recusou.
         */
        fun instalarGlobalmente(
            clienteBase: OkHttpClient = criarClientePadrao(),
            registrador: (URLStreamHandlerFactory) -> Unit = URL::setURLStreamHandlerFactory
        ): Boolean {
            if (!instaladaGlobalmente.compareAndSet(false, true)) {
                return false
            }
            return try {
                registrador(FabricaConexaoHttpsOkHttp(clienteBase))
                true
            } catch (erro: Error) {
                instaladaGlobalmente.set(false)
                registrarAvisoSeguro(
                    "URLStreamHandlerFactory já estava definida na JVM; mantendo fábrica existente: ${erro.message}"
                )
                false
            }
        }

        internal fun resetarInstalacaoParaTestes() {
            instaladaGlobalmente.set(false)
        }

        private fun registrarAvisoSeguro(mensagem: String) {
            runCatching { Log.w(TAG, mensagem) }
        }
    }

    /**
     * Abre diretamente uma [ConexaoHttpsOkHttp] compartilhando o [clienteBase] desta fábrica.
     */
    fun abrirConexao(url: URL, proxy: Proxy? = null): ConexaoHttpsOkHttp {
        return ConexaoHttpsOkHttp(url, clienteBase, proxy)
    }

    override fun createURLStreamHandler(protocol: String): URLStreamHandler? {
        if (!protocol.equals("https", ignoreCase = true)) {
            return null
        }
        return object : URLStreamHandler() {
            override fun openConnection(url: URL): URLConnection {
                return abrirConexao(url)
            }

            override fun openConnection(url: URL, proxy: Proxy?): URLConnection {
                return abrirConexao(url, proxy)
            }

            override fun getDefaultPort(): Int = 443
        }
    }
}

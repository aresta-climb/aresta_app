// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

package app.escalada.croquis.rede

import okhttp3.Dns
import okhttp3.OkHttpClient
import okhttp3.mockwebserver.MockResponse
import okhttp3.mockwebserver.MockWebServer
import okhttp3.tls.HandshakeCertificates
import okhttp3.tls.HeldCertificate
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Before
import org.junit.Test
import java.io.ByteArrayOutputStream
import java.io.FileNotFoundException
import java.io.IOException
import java.net.InetAddress
import java.net.Socket
import java.net.SocketAddress
import java.net.URL
import java.net.URLStreamHandlerFactory
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.zip.GZIPOutputStream
import javax.net.SocketFactory
import javax.net.ssl.HttpsURLConnection

class FabricaConexaoHttpsOkHttpTest {
    private lateinit var servidorHttps: MockWebServer
    private lateinit var certificadosCliente: HandshakeCertificates
    private lateinit var clienteTeste: OkHttpClient

    @Before
    fun configurarServidorLocalHttps() {
        val certificadoLocal = HeldCertificate.Builder()
            .addSubjectAlternativeName("localhost")
            .addSubjectAlternativeName("127.0.0.1")
            .build()

        val certificadosServidor = HandshakeCertificates.Builder()
            .heldCertificate(certificadoLocal)
            .build()

        certificadosCliente = HandshakeCertificates.Builder()
            .addTrustedCertificate(certificadoLocal.certificate)
            .build()

        servidorHttps = MockWebServer()
        servidorHttps.useHttps(certificadosServidor.sslSocketFactory(), false)
        servidorHttps.start(InetAddress.getByName("127.0.0.1"), 0)

        clienteTeste = FabricaConexaoHttpsOkHttp.criarClientePadrao()
            .newBuilder()
            .sslSocketFactory(
                certificadosCliente.sslSocketFactory(),
                certificadosCliente.trustManager
            )
            .build()
    }

    @After
    fun encerrarServidorLocalHttps() {
        servidorHttps.shutdown()
        FabricaConexaoHttpsOkHttp.resetarInstalacaoParaTestes()
    }

    private fun urlLocal(caminho: String): URL =
        URL("https", "127.0.0.1", servidorHttps.port, caminho)

    @Test
    fun clientePadraoHabilitaFastFallbackETimeoutsExplicitos() {
        val cliente = FabricaConexaoHttpsOkHttp.criarClientePadrao()

        assertTrue(
            "OkHttp 5 deve habilitar fastFallback (Happy Eyeballs RFC 8305).",
            cliente.fastFallback
        )
        assertEquals(
            FabricaConexaoHttpsOkHttp.TIMEOUT_CONEXAO_PADRAO_MS.toInt(),
            cliente.connectTimeoutMillis
        )
        assertEquals(
            FabricaConexaoHttpsOkHttp.TIMEOUT_LEITURA_PADRAO_MS.toInt(),
            cliente.readTimeoutMillis
        )
        assertEquals(
            FabricaConexaoHttpsOkHttp.TIMEOUT_ESCRITA_PADRAO_MS.toInt(),
            cliente.writeTimeoutMillis
        )
    }

    @Test
    fun fabricaInterceptaApenasHttpsERetornaSubclasseRealDeHttpsURLConnection() {
        val fabrica = FabricaConexaoHttpsOkHttp(clienteTeste)

        assertNull(fabrica.createURLStreamHandler("http"))
        assertNull(fabrica.createURLStreamHandler("file"))
        assertNull(fabrica.createURLStreamHandler("jar"))

        val manipuladorHttps = fabrica.createURLStreamHandler("https")
        assertNotNull(manipuladorHttps)

        servidorHttps.enqueue(MockResponse().setResponseCode(200).setBody("{\"ok\":true}"))
        val url = URL("https", "127.0.0.1", servidorHttps.port, "/v1/settings", manipuladorHttps)
        val conexaoBruta = url.openConnection()

        // Crashlytics HttpGetRequest faz cast incondicional para HttpsURLConnection
        assertTrue(conexaoBruta is HttpsURLConnection)
        val conexao = conexaoBruta as HttpsURLConnection
        conexao.requestMethod = "GET"
        conexao.connectTimeout = 5000
        conexao.readTimeout = 5000
        conexao.connect()

        assertEquals(200, conexao.responseCode)
        assertEquals("{\"ok\":true}", conexao.inputStream.bufferedReader().readText())
        assertNull(conexao.errorStream)
        assertFalse(conexao.cipherSuite.isNullOrBlank())
        assertTrue(conexao.serverCertificates.isNotEmpty())
        conexao.disconnect()
    }

    @Test
    fun fluxoAppCheckNetworkClientComDoOutputSemSetRequestMethodETimeoutsZeroAplicaPadroesELeErro403() {
        servidorHttps.enqueue(
            MockResponse()
                .setResponseCode(200)
                .addHeader("Content-Type", "application/json")
                .setBody("{\"token\":\"jwt-ok\",\"ttl\":\"604800s\"}")
        )
        val fabrica = FabricaConexaoHttpsOkHttp(clienteTeste)
        val urlOk = urlLocal("/v1/projects/123/apps/abc:exchangePlayIntegrityToken")
        val conexaoOk = fabrica.abrirConexao(urlOk)

        // Replica exatamente o bytecode de com.google.firebase.appcheck.internal.NetworkClient:
        // doOutput = true sem setRequestMethod("POST") e connectTimeout/readTimeout = 0
        conexaoOk.doOutput = true
        val corpo = "{\"playIntegrityToken\":\"tok_123\"}".toByteArray(Charsets.UTF_8)
        conexaoOk.setFixedLengthStreamingMode(corpo.size)
        conexaoOk.setRequestProperty("Content-Type", "application/json")
        conexaoOk.setRequestProperty("X-Android-Package", "app.escalada.croquis")
        conexaoOk.outputStream.use { it.write(corpo) }

        assertEquals(
            FabricaConexaoHttpsOkHttp.TIMEOUT_CONEXAO_PADRAO_MS,
            conexaoOk.resolverConnectTimeoutEfetivoMs()
        )
        assertEquals(
            FabricaConexaoHttpsOkHttp.TIMEOUT_LEITURA_PADRAO_MS,
            conexaoOk.resolverReadTimeoutEfetivoMs()
        )
        assertEquals(200, conexaoOk.responseCode)
        assertEquals("{\"token\":\"jwt-ok\",\"ttl\":\"604800s\"}", conexaoOk.inputStream.bufferedReader().readText())
        conexaoOk.disconnect()

        val reqRecebida = servidorHttps.takeRequest(2, TimeUnit.SECONDS)!!
        assertEquals("POST", reqRecebida.method)
        assertEquals("{\"playIntegrityToken\":\"tok_123\"}", reqRecebida.body.readUtf8())
        assertEquals("app.escalada.croquis", reqRecebida.getHeader("X-Android-Package"))

        // Host realtime com readTimeout == 0 preserva leitura ilimitada (SSE do ConfigRealtimeHttpClient)
        val conexaoRealtime = fabrica.abrirConexao(
            URL("https://firebaseremoteconfigrealtime.googleapis.com/v1/projects/1/namespaces/firebase:streamFetchInvalidations")
        )
        assertEquals(0L, conexaoRealtime.resolverReadTimeoutEfetivoMs())
        assertEquals(
            FabricaConexaoHttpsOkHttp.TIMEOUT_CONEXAO_PADRAO_MS,
            conexaoRealtime.resolverConnectTimeoutEfetivoMs()
        )

        // Erro HTTP 403/404: getInputStream lança IOException/FileNotFoundException e getErrorStream entrega o corpo
        servidorHttps.enqueue(
            MockResponse()
                .setResponseCode(404)
                .setBody("{\"error\":{\"code\":404,\"message\":\"Not found\"}}")
        )
        val conexao404 = fabrica.abrirConexao(urlLocal("/ausente"))
        assertEquals(404, conexao404.responseCode)
        try {
            conexao404.inputStream
            fail("Esperava FileNotFoundException para HTTP 404")
        } catch (_: FileNotFoundException) {
            // Comportamento canônico do HttpURLConnection
        }
        assertEquals(
            "{\"error\":{\"code\":404,\"message\":\"Not found\"}}",
            conexao404.errorStream!!.bufferedReader().readText()
        )
        conexao404.disconnect()
    }

    @Test
    fun fluxoSentryChamaConnectAntesDeGetOutputStreamEnviaGzipELeHeadersDeRateLimit() {
        servidorHttps.enqueue(
            MockResponse()
                .setResponseCode(200)
                .addHeader("Retry-After", "60")
                .addHeader("X-Sentry-Rate-Limits", "30:error:key")
                .setBody("{\"id\":\"evt-1\"}")
        )
        val fabrica = FabricaConexaoHttpsOkHttp(clienteTeste)
        val conexao = fabrica.abrirConexao(urlLocal("/api/1/envelope/"))

        // Replica exatamente io.sentry.transport.HttpConnection: connect() ANTES de getOutputStream()
        conexao.requestMethod = "POST"
        conexao.doOutput = true
        conexao.connectTimeout = 5000
        conexao.readTimeout = 5000
        conexao.setRequestProperty("Content-Encoding", "gzip")
        conexao.setRequestProperty("Content-Type", "application/x-sentry-envelope")
        conexao.connect()

        val bytesGzip = ByteArrayOutputStream().apply {
            GZIPOutputStream(this).use { it.write("{\"event_id\":\"123\"}".toByteArray(Charsets.UTF_8)) }
        }.toByteArray()
        conexao.outputStream.use { it.write(bytesGzip) }

        assertEquals(200, conexao.responseCode)
        assertEquals("60", conexao.getHeaderField("Retry-After"))
        assertEquals("30:error:key", conexao.getHeaderField("X-Sentry-Rate-Limits"))
        assertTrue(conexao.getHeaderField(0)!!.contains("200"))
        assertNull(conexao.getHeaderFieldKey(0))
        assertTrue(conexao.headerFields.containsKey(null))
        assertEquals("{\"id\":\"evt-1\"}", conexao.inputStream.bufferedReader().readText())
        conexao.disconnect()

        val reqRecebida = servidorHttps.takeRequest(2, TimeUnit.SECONDS)!!
        assertEquals("POST", reqRecebida.method)
        assertEquals("gzip", reqRecebida.getHeader("Content-Encoding"))
        assertEquals(bytesGzip.size.toLong(), reqRecebida.bodySize)
    }

    @Test
    fun ignoraCabecalhosComValorOuChaveNulaSemLancarExcecaoEPreservaMultiplosValores() {
        servidorHttps.enqueue(MockResponse().setResponseCode(200).setBody("ok"))
        val fabrica = FabricaConexaoHttpsOkHttp(clienteTeste)
        val conexao = fabrica.abrirConexao(urlLocal("/headers"))

        // Imunidade ao bug firebase/firebase-android-sdk#8832 (X-Firebase-Locale = null)
        conexao.setRequestProperty("X-Firebase-Locale", null)
        conexao.addRequestProperty("X-Opcional", null)
        conexao.setRequestProperty(null, "ignorado")
        conexao.setRequestProperty("X-Substituido", "antigo")
        conexao.setRequestProperty("X-Substituido", "novo")
        conexao.addRequestProperty("X-Multiplo", "v1")
        conexao.addRequestProperty("X-Multiplo", "v2")

        assertEquals(200, conexao.responseCode)
        conexao.disconnect()

        val reqRecebida = servidorHttps.takeRequest(2, TimeUnit.SECONDS)!!
        assertNull(reqRecebida.getHeader("X-Firebase-Locale"))
        assertNull(reqRecebida.getHeader("X-Opcional"))
        assertEquals("novo", reqRecebida.getHeader("X-Substituido"))
        assertEquals(listOf("v1", "v2"), reqRecebida.headers.values("X-Multiplo"))
    }

    @Test
    fun respeitaInstanceFollowRedirectsFalseParaCctTransportBackend() {
        servidorHttps.enqueue(
            MockResponse()
                .setResponseCode(302)
                .addHeader("Location", servidorHttps.url("/destino").toString())
        )
        val fabrica = FabricaConexaoHttpsOkHttp(clienteTeste)
        val conexao = fabrica.abrirConexao(urlLocal("/log"))
        conexao.instanceFollowRedirects = false

        assertEquals(302, conexao.responseCode)
        assertTrue(conexao.getHeaderField("Location")!!.endsWith("/destino"))
        conexao.disconnect()
    }

    @Test
    fun happyEyeballsFastFallbackContornaEnderecoIpv6BuracoNegroRapidamente() {
        servidorHttps.enqueue(MockResponse().setResponseCode(200).setBody("via-ipv4-fallback"))

        // Simula rede residencial com IPv6 em buraco negro (SYN descartado silenciosamente)
        // seguido pelo IPv4 funcional (127.0.0.1) do servidor local
        val ipBuracoNegro = InetAddress.getByAddress(
            "localhost",
            byteArrayOf(
                0x20, 0x01, 0x0d, 0xb8.toByte(),
                0, 0, 0, 0,
                0, 0, 0, 0,
                0, 0, 0, 1
            )
        )
        val ipFuncional = InetAddress.getByName("127.0.0.1")
        val bloqueioBuracoNegro = CountDownLatch(1)

        val dnsSimulado = Dns { listOf(ipBuracoNegro, ipFuncional) }
        val socketFactorySimulada = object : SocketFactory() {
            private val padrao = getDefault()
            override fun createSocket(): Socket = object : Socket() {
                override fun connect(endpoint: SocketAddress?, timeout: Int) {
                    val inet = (endpoint as? java.net.InetSocketAddress)?.address
                    if (inet == ipBuracoNegro) {
                        // Bloqueia até o teste encerrar ou até o timeout (simulando DROP silencioso de IPv6)
                        val esperou = bloqueioBuracoNegro.await(
                            timeout.coerceAtLeast(5000).toLong(),
                            TimeUnit.MILLISECONDS
                        )
                        throw IOException("Buraco negro IPv6 simulado (cancelado=$esperou)")
                    }
                    super.connect(endpoint, timeout)
                }
            }
            override fun createSocket(host: String?, port: Int): Socket = padrao.createSocket(host, port)
            override fun createSocket(host: String?, port: Int, localHost: InetAddress?, localPort: Int): Socket =
                padrao.createSocket(host, port, localHost, localPort)
            override fun createSocket(host: InetAddress?, port: Int): Socket = padrao.createSocket(host, port)
            override fun createSocket(address: InetAddress?, port: Int, localAddress: InetAddress?, localPort: Int): Socket =
                padrao.createSocket(address, port, localAddress, localPort)
        }

        val clienteDualStack = clienteTeste.newBuilder()
            .dns(dnsSimulado)
            .socketFactory(socketFactorySimulada)
            .connectTimeout(10, TimeUnit.SECONDS)
            .build()

        val fabrica = FabricaConexaoHttpsOkHttp(clienteDualStack)
        val url = URL("https", "localhost", servidorHttps.port, "/v1/appcheck")
        val conexao = fabrica.abrirConexao(url)

        try {
            assertEquals(200, conexao.responseCode)
            assertEquals("via-ipv4-fallback", conexao.inputStream.bufferedReader().readText())
        } finally {
            bloqueioBuracoNegro.countDown()
            conexao.disconnect()
        }
    }

    @Test
    fun instalarGlobalmenteEhIdempotenteEAbsorveFactoryAlreadyDefined() {
        var chamadas = 0
        val registradorOk: (URLStreamHandlerFactory) -> Unit = { chamadas++ }

        assertTrue(FabricaConexaoHttpsOkHttp.instalarGlobalmente(registrador = registradorOk))
        assertFalse(FabricaConexaoHttpsOkHttp.instalarGlobalmente(registrador = registradorOk))
        assertEquals(1, chamadas)

        FabricaConexaoHttpsOkHttp.resetarInstalacaoParaTestes()
        val registradorErro: (URLStreamHandlerFactory) -> Unit = {
            throw Error("factory already defined")
        }
        assertFalse(FabricaConexaoHttpsOkHttp.instalarGlobalmente(registrador = registradorErro))
    }
}

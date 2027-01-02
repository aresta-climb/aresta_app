// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

package app.escalada.croquis

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

class DetectorAmbienteAutomacaoLojaTest {

    @Test
    fun detectaFirebaseTestLabQuandoFlagEhTrueIndependenteDeCaixa() {
        assertTrue(
            DetectorAmbienteAutomacaoLoja.ehAmbienteAutomacaoLoja(
                flagFirebaseTestLab = "true",
                versaoKernel = "Linux version 5.10.198-android12 (user@samsung)",
                abisSuportadas = arrayOf("arm64-v8a", "armeabi-v7a")
            )
        )
        assertTrue(
            DetectorAmbienteAutomacaoLoja.ehAmbienteAutomacaoLoja(
                flagFirebaseTestLab = "TRUE",
                versaoKernel = null,
                abisSuportadas = emptyArray()
            )
        )
    }

    @Test
    fun detectaSandboxVirtualizadaGooglePlayPorKernelInternoGoogleEAbiX86() {
        val kernelSandboxGooglePlay =
            "Linux version 4.19.198-506490-g939f3fa30b83-dirty " +
                "(android-build@apa28.mtv.corp.google.com) #1 SMP PREEMPT"

        assertTrue(
            DetectorAmbienteAutomacaoLoja.ehAmbienteAutomacaoLoja(
                flagFirebaseTestLab = null,
                versaoKernel = kernelSandboxGooglePlay,
                abisSuportadas = arrayOf("x86_64", "arm64-v8a", "x86", "armeabi-v7a")
            )
        )
        assertTrue(
            DetectorAmbienteAutomacaoLoja.ehAmbienteAutomacaoLoja(
                flagFirebaseTestLab = "false",
                versaoKernel = kernelSandboxGooglePlay.uppercase(),
                abisSuportadas = arrayOf("x86")
            )
        )
    }

    @Test
    fun naoClassificaSmartphoneFisicoArm64ComoRoboDeLoja() {
        assertFalse(
            DetectorAmbienteAutomacaoLoja.ehAmbienteAutomacaoLoja(
                flagFirebaseTestLab = null,
                versaoKernel = "Linux version 6.1.75-android14-11-g123456 (kleaf@build-host) #1 SMP PREEMPT",
                abisSuportadas = arrayOf("arm64-v8a", "armeabi-v7a", "armeabi")
            )
        )
        assertFalse(
            DetectorAmbienteAutomacaoLoja.ehAmbienteAutomacaoLoja(
                flagFirebaseTestLab = "false",
                versaoKernel = "Linux version 5.15.100 (android-build@apa28.mtv.corp.google.com)",
                abisSuportadas = arrayOf("arm64-v8a", "armeabi-v7a")
            )
        )
    }

    @Test
    fun naoClassificaChromebookComercialX86SemKernelInternoGoogleComoRoboDeLoja() {
        assertFalse(
            DetectorAmbienteAutomacaoLoja.ehAmbienteAutomacaoLoja(
                flagFirebaseTestLab = null,
                versaoKernel = "Linux version 6.6.30-02726-gabcdef (chrome-bot@chromeos-release) #1 SMP",
                abisSuportadas = arrayOf("x86_64", "x86", "arm64-v8a")
            )
        )
    }

    @Test
    fun retornaFalsoParaEntradasNulasOuVazias() {
        assertFalse(
            DetectorAmbienteAutomacaoLoja.ehAmbienteAutomacaoLoja(
                flagFirebaseTestLab = "",
                versaoKernel = "",
                abisSuportadas = emptyArray()
            )
        )
        assertFalse(
            DetectorAmbienteAutomacaoLoja.ehAmbienteAutomacaoLoja(
                flagFirebaseTestLab = null,
                versaoKernel = null,
                abisSuportadas = emptyArray()
            )
        )
    }

    @Test
    fun lerVersaoKernelSeguraLeProcVersionEFazFallbackSeguroParaOsVersion() {
        val arquivoTemporario = File.createTempFile("proc_version_teste", ".txt")
        try {
            arquivoTemporario.writeText(
                "Linux version 4.19.198 (android-build@apa28.mtv.corp.google.com)\n"
            )
            assertEquals(
                "Linux version 4.19.198 (android-build@apa28.mtv.corp.google.com)",
                DetectorAmbienteAutomacaoLoja.lerVersaoKernelSegura(
                    arquivoProcVersion = arquivoTemporario,
                    leitorOsVersion = { "fallback-ignorado" }
                )
            )

            arquivoTemporario.writeText("   \n")
            assertEquals(
                "4.19.198-fallback",
                DetectorAmbienteAutomacaoLoja.lerVersaoKernelSegura(
                    arquivoProcVersion = arquivoTemporario,
                    leitorOsVersion = { "4.19.198-fallback" }
                )
            )
        } finally {
            arquivoTemporario.delete()
        }

        val arquivoInexistente = File(
            System.getProperty("java.io.tmpdir"),
            "proc_version_inexistente_${System.nanoTime()}"
        )
        assertEquals(
            "5.15.0-os-property",
            DetectorAmbienteAutomacaoLoja.lerVersaoKernelSegura(
                arquivoProcVersion = arquivoInexistente,
                leitorOsVersion = { "5.15.0-os-property" }
            )
        )
        assertNull(
            DetectorAmbienteAutomacaoLoja.lerVersaoKernelSegura(
                arquivoProcVersion = arquivoInexistente,
                leitorOsVersion = { throw SecurityException("bloqueado") }
            )
        )
    }
}

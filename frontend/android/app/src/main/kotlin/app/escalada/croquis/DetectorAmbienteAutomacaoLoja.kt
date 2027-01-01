// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

package app.escalada.croquis

import java.io.File

/**
 * Identifica execuções automatizadas de revisão e validação de loja no Android
 * (Firebase Test Lab, Smoke CI e sandbox virtualizada de análise dinâmica da Google Play).
 *
 * Permite classificar eventos de telemetria como `pre_launch_report` (`robo_loja = true`)
 * e suprimir o pré-aquecimento de Play Integrity nesses ambientes virtuais, sem gerar
 * falsos positivos em smartphones físicos ARM64 ou Chromebooks comerciais `x86_64`.
 */
object DetectorAmbienteAutomacaoLoja {
    private const val MARCADOR_AUTOR_KERNEL_GOOGLE = "android-build@"
    private const val MARCADOR_DOMINIO_KERNEL_GOOGLE = ".mtv.corp.google.com"

    /**
     * Avalia deterministicamente se os sinais nativos correspondem a um robô/sandbox de loja.
     *
     * Retorna `true` quando `firebase.test.lab` é `"true"` (ignorando caixa) ou quando
     * o kernel foi compilado na infraestrutura interna do Google em Mountain View
     * (`android-build@` + `.mtv.corp.google.com`) aliado a ABI `x86_64` ou `x86`.
     */
    fun ehAmbienteAutomacaoLoja(
        flagFirebaseTestLab: String?,
        versaoKernel: String?,
        abisSuportadas: Array<String>
    ): Boolean {
        if ("true".equals(flagFirebaseTestLab?.trim(), ignoreCase = true)) {
            return true
        }
        val kernelNormalizado = versaoKernel?.lowercase().orEmpty()
        val possuiKernelInternoGoogle =
            kernelNormalizado.contains(MARCADOR_AUTOR_KERNEL_GOOGLE) &&
                kernelNormalizado.contains(MARCADOR_DOMINIO_KERNEL_GOOGLE)
        if (!possuiKernelInternoGoogle) {
            return false
        }
        return abisSuportadas.any { abi ->
            abi.equals("x86_64", ignoreCase = true) || abi.equals("x86", ignoreCase = true)
        }
    }

    /**
     * Lê a assinatura completa do kernel em `/proc/version` de forma segura contra restrições
     * de SELinux/I/O, recuando para a propriedade de sistema `os.version` quando indisponível.
     */
    fun lerVersaoKernelSegura(
        arquivoProcVersion: File = File("/proc/version"),
        leitorOsVersion: () -> String? = { System.getProperty("os.version") }
    ): String? {
        val deProcVersion = runCatching {
            if (arquivoProcVersion.exists() && arquivoProcVersion.canRead()) {
                arquivoProcVersion.readText(Charsets.UTF_8).trim().takeIf { it.isNotEmpty() }
            } else {
                null
            }
        }.getOrNull()
        if (deProcVersion != null) {
            return deProcVersion
        }
        return runCatching {
            leitorOsVersion()?.trim()?.takeIf { it.isNotEmpty() }
        }.getOrNull()
    }
}

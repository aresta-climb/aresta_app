// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';

import '../data/modelos/modelos_estatisticas_clima.dart';
import '../idioma/controlador_idioma_app.dart';
import '../navigation/funcoes_navegacao.dart';
import '../theme/cores_app.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../widgets/clima/componentes_estatisticas_clima.dart';

/// Página declarativa (Dumb UI) integrada à árvore de navegação (`EstatisticasClimaNode`)
/// que apresenta as fontes da camada de clima e fogo e o estado da validação de precisão.
///
/// Não exibe percentual de acerto: o índice anterior não era reproduzível a partir do repositório.
/// Um novo índice só será publicado quando gerado pelo pipeline de validação descrito em
/// `docs/guia_mudanca_poligonos_clima_fogo_fonte_verdade.md`.
class PaginaEstatisticasClima extends StatelessWidget {
  const PaginaEstatisticasClima({super.key});

  @override
  Widget build(BuildContext context) {
    context.idiomaApp;
    final cores = context.colors;
    final recuoInferior = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      key: const Key('pagina_estatisticas_clima'),
      backgroundColor: cores.deepBasalt,
      appBar: buildCommonAppBar(
        context,
        context.textos.caderneta.estatClimaTituloPagina,
        onBack: () => AppNav.back(context),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsetsDirectional.fromSTEB(16, 12, 16, 28 + recuoInferior),
          children: [
            _construirCartaoValidacaoPendente(context, cores),
            const SizedBox(height: 16),
            _construirSecaoFontesEspecificas(context, cores),
            const SizedBox(height: 16),
            _construirAvisoFinal(context, cores),
          ],
        ),
      ),
    );
  }

  Widget _construirCartaoValidacaoPendente(BuildContext context, AppColors cores) {
    return Container(
      key: const Key('cartao_validacao_pendente_clima'),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        color: cores.caveShadow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cores.rustIron.withValues(alpha: 0.45), width: 1.2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.hourglass_top_rounded, size: 22, color: cores.rustIron),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              context.textos.caderneta.estatClimaSubtituloHeroi,
              style: TextStyle(color: cores.chalkWhite, fontSize: 13, height: 1.48),
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirAvisoFinal(BuildContext context, AppColors cores) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cores.caveShadow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cores.graniteEdge),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: cores.rustIron),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              context.textos.caderneta.estatClimaAvisoFinal,
              style: TextStyle(color: cores.ashGrey, fontSize: 12.5, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirSecaoFontesEspecificas(BuildContext context, AppColors cores) {
    final estiloGrupo = TextStyle(
      color: cores.rustIron,
      fontSize: 11,
      fontWeight: FontWeight.w900,
    );
    return CartaoSecaoEstatisticaClima(
      icone: Icons.satellite_alt_rounded,
      titulo: context.textos.caderneta.estatClimaSecaoFontesTitulo,
      filho: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.textos.caderneta.estatClimaGrupoFontesMeteo, style: estiloGrupo),
          const SizedBox(height: 8),
          for (final fonte in FontesDadosClimaAresta.fontesMeteorologicas) ...[
            CartaoFonteDadosClima(fonte: fonte),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
          Text(context.textos.caderneta.estatClimaGrupoFontesNasa, style: estiloGrupo),
          const SizedBox(height: 8),
          for (final fonte in FontesDadosClimaAresta.fontesMissoesNasa) ...[
            CartaoFonteDadosClima(fonte: fonte),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

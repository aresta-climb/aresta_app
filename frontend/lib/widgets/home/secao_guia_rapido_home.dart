// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';

import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';

/// Seção explicativa "Guia Rápido do Aresta" exibida na tela inicial (`Home`).
///
/// Apresenta os 6 passos essenciais do aplicativo mantendo qualquer sequência de emojis
/// de alerta (`(🐝, 🪨, 🔩, ⚠️)`) como um bloco inline indivisível e alinhado pelo centro
/// óptico em todos os 9 idiomas do aplicativo, evitando quebras órfãs de linha
/// e desvios verticais entre glifos de fontes diferentes.
class SecaoGuiaRapidoHome extends StatelessWidget {
  static final RegExp _padraoGrupoEmojisAlerta = RegExp(
    r'([(\（])🐝([,،、])\s*🪨[,،、]\s*🔩[,،、]\s*⚠️([)\）])',
  );
  static const List<String> _emojisAlerta = <String>['🐝', '🪨', '🔩', '⚠️'];

  const SecaoGuiaRapidoHome({super.key});

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 40, 24, 24),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: cores.graniteEdge.withValues(alpha: 0.8),
          ),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: cores.rustIron.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                context.textos.home.comoFunciona,
                style: TextStyle(
                  color: cores.rustIron,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              context.textos.home.guiaRapidoTitulo,
              style: TextStyle(
                color: cores.chalkWhite,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              context.textos.home.guiaRapidoSubtitulo,
              style: TextStyle(
                color: cores.ashGrey,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            _CartaoPassoGuiaRapido(
              numero: '01',
              icone: Icons.search,
              titulo: context.textos.home.passo1Titulo,
              descricao: context.textos.home.passo1Desc,
              corIcone: const Color(0xFFE25844),
            ),
            _CartaoPassoGuiaRapido(
              numero: '02',
              icone: Icons.download_outlined,
              titulo: context.textos.home.passo2Titulo,
              descricao: context.textos.home.passo2Desc,
              corIcone: const Color(0xFF6D9578),
            ),
            _CartaoPassoGuiaRapido(
              numero: '03',
              icone: Icons.menu_book_outlined,
              titulo: context.textos.home.passo3Titulo,
              descricao: context.textos.home.passo3Desc,
              corIcone: const Color(0xFFBCA646),
            ),
            _CartaoPassoGuiaRapido(
              numero: '04',
              icone: Icons.emoji_events_outlined,
              titulo: context.textos.home.passo4Titulo,
              descricao: context.textos.home.passo4Desc,
              corIcone: const Color(0xFFA855F7),
            ),
            _CartaoPassoGuiaRapido(
              numero: '05',
              icone: Icons.home_rounded,
              titulo: context.textos.home.passo5Titulo,
              descricao: context.textos.home.passo5Desc,
              corIcone: const Color(0xFFE27D60),
            ),
            _CartaoPassoGuiaRapido(
              numero: '06',
              icone: Icons.share_outlined,
              titulo: context.textos.home.passo6Titulo,
              descricao: context.textos.home.passo6Desc,
              corIcone: const Color(0xFF5B81A7),
              ehUltimo: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _CartaoPassoGuiaRapido extends StatelessWidget {
  final String numero;
  final IconData icone;
  final String titulo;
  final String descricao;
  final Color corIcone;
  final bool ehUltimo;

  const _CartaoPassoGuiaRapido({
    required this.numero,
    required this.icone,
    required this.titulo,
    required this.descricao,
    required this.corIcone,
    this.ehUltimo = false,
  });

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    return Padding(
      padding: EdgeInsets.only(bottom: ehUltimo ? 0 : 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: corIcone.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: corIcone.withValues(alpha: 0.5),
                    width: 1.2,
                  ),
                ),
                child: Icon(icone, color: corIcone, size: 22),
              ),
              PositionedDirectional(
                top: -6,
                end: -6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: cores.deepBasalt,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: corIcone.withValues(alpha: 0.6)),
                  ),
                  child: Text(
                    numero,
                    style: TextStyle(
                      color: corIcone,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: cores.caveShadow,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: cores.graniteEdge.withValues(alpha: 0.8),
                ),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: TextStyle(
                      color: cores.chalkWhite,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _TextoDescricaoPassoGuia(
                    descricao: descricao,
                    corTexto: cores.ashGrey,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TextoDescricaoPassoGuia extends StatelessWidget {
  final String descricao;
  final Color corTexto;

  const _TextoDescricaoPassoGuia({
    required this.descricao,
    required this.corTexto,
  });

  @override
  Widget build(BuildContext context) {
    final estiloBase = TextStyle(
      color: corTexto,
      fontSize: 12.5,
      height: 1.4,
    );

    final correspondencia =
        SecaoGuiaRapidoHome._padraoGrupoEmojisAlerta.firstMatch(descricao);
    if (correspondencia == null) {
      return Text(descricao, style: estiloBase);
    }

    final prefixo = descricao.substring(0, correspondencia.start);
    final sufixo = descricao.substring(correspondencia.end);
    final sufixoAcoplado = sufixo.length <= 1 ? sufixo : '';
    final sufixoRestante = sufixo.length <= 1 ? '' : sufixo;

    return Text.rich(
      TextSpan(
        style: estiloBase,
        children: [
          TextSpan(text: prefixo),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: _GrupoEmojisAlertaAlinhado(
              corPontuacao: corTexto,
              abreParentese: correspondencia.group(1)!,
              separador: correspondencia.group(2)!,
              fechaParentese: correspondencia.group(3)!,
              sufixoFinal: sufixoAcoplado,
            ),
          ),
          if (sufixoRestante.isNotEmpty) TextSpan(text: sufixoRestante),
        ],
      ),
    );
  }
}

class _GrupoEmojisAlertaAlinhado extends StatelessWidget {
  final Color corPontuacao;
  final String abreParentese;
  final String separador;
  final String fechaParentese;
  final String sufixoFinal;

  const _GrupoEmojisAlertaAlinhado({
    required this.corPontuacao,
    required this.abreParentese,
    required this.separador,
    required this.fechaParentese,
    required this.sufixoFinal,
  });

  @override
  Widget build(BuildContext context) {
    const alturaLinha = 15.0;
    const comportamentoAltura = TextHeightBehavior(
      applyHeightToFirstAscent: false,
      applyHeightToLastDescent: false,
    );
    final estiloPontuacao = TextStyle(
      color: corPontuacao,
      fontSize: 12.5,
      height: 1.0,
    );
    final larguraSeparador = separador == ',' ? 5.0 : 8.0;

    return SizedBox(
      height: alturaLinha,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            height: alturaLinha,
            child: Center(
              child: Text(
                abreParentese,
                textHeightBehavior: comportamentoAltura,
                style: estiloPontuacao,
              ),
            ),
          ),
          for (var i = 0; i < SecaoGuiaRapidoHome._emojisAlerta.length; i++) ...[
            SizedBox(
              width: 14,
              height: alturaLinha,
              child: Center(
                child: Text(
                  SecaoGuiaRapidoHome._emojisAlerta[i],
                  textAlign: TextAlign.center,
                  textHeightBehavior: comportamentoAltura,
                  strutStyle: const StrutStyle(
                    fontSize: 11.5,
                    height: 1.0,
                    forceStrutHeight: true,
                  ),
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.0,
                  ),
                ),
              ),
            ),
            if (i < SecaoGuiaRapidoHome._emojisAlerta.length - 1)
              SizedBox(
                width: larguraSeparador,
                height: alturaLinha,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    separador,
                    textHeightBehavior: comportamentoAltura,
                    style: estiloPontuacao,
                  ),
                ),
              ),
          ],
          SizedBox(
            height: alturaLinha,
            child: Center(
              child: Text(
                '$fechaParentese$sufixoFinal',
                textHeightBehavior: comportamentoAltura,
                style: estiloPontuacao,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

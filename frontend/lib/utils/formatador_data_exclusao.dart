// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:intl/intl.dart';
import '../idioma/controlador_idioma_app.dart';

/// Formata um timestamp UTC de agendamento de exclusão convertendo-o para o fuso
/// local do dispositivo no idioma informado (ou no idioma ativo do aplicativo).
String formatarDataHoraExclusaoLocal(DateTime dataUtc, {IdiomaApp? idioma}) {
  final alvo = idioma ?? ControladorIdiomaApp.instancia.idiomaAtual;
  final local = dataUtc.toLocal();
  return DateFormat.yMMMMd(alvo.locale.toLanguageTag()).add_Hm().format(local);
}

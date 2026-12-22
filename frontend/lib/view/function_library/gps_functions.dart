// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../idioma/controlador_idioma_app.dart';

Widget buildGPSBody() {
  return Builder(
    builder: (context) => Center(
      child: Text(
        context.textos.pico.gpsEmBreve,
        style: const TextStyle(color: Colors.white),
      ),
    ),
  );
}

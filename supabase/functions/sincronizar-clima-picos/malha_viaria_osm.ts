// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import { agruparRegioesSinoticas } from "./geometria_contornos.ts";
import type { RegistroSaudeFontes } from "./saude_fontes.ts";
import type { PicoCoordenada } from "./tipos_clima.ts";

export interface RodoviaHierarquicaOsm {
  classe: "principal";
  nivel: 1;
  codigo: string;
  poligono: [number, number][];
}

export interface OpcoesMalhaViariaOsm {
  endpointsOverpass?: string[];
  saude?: RegistroSaudeFontes;
  timeoutMsPorEspelho?: number;
}

const ENDPOINTS_OVERPASS_PADRAO = [
  "https://overpass.private.coffee/api/interpreter",
  "https://maps.mail.ru/osm/tools/overpass/api/interpreter",
  "https://overpass-api.de/api/interpreter",
];

const REGEX_RODOVIA_FEDERAL_BR = /\bBR-\s*(\d{2,3})\b/i;

/** Calcula hash determinístico leve do catálogo de picos para atualização incremental das rodovias BR-xxx. */
export function calcularHashCatalogoViario(picos: PicoCoordenada[]): string {
  const ordenado = [...picos]
    .sort((a, b) => a.id.localeCompare(b.id))
    .map((p) => `${p.id}:${p.latitude.toFixed(3)},${p.longitude.toFixed(3)}`)
    .join("|");
  let h = 2166136261;
  for (let i = 0; i < ordenado.length; i++) {
    h ^= ordenado.charCodeAt(i);
    h = Math.imul(h, 16777619) >>> 0;
  }
  return `osm-br-v5-${picos.length}-${h.toString(16)}`;
}

function extrairCodigoRodoviaBr(tags: Record<string, string>): string {
  const texto = [
    tags.ref ?? "",
    tags.int_ref ?? "",
    tags.nat_ref ?? "",
    tags.official_ref ?? "",
    tags.name ?? "",
  ].join(" ; ");
  const m = REGEX_RODOVIA_FEDERAL_BR.exec(texto);
  if (!m) return "";
  return `BR-${m[1].padStart(3, "0")}`;
}

function simplificarRdp(
  pts: [number, number][],
  eps: number,
): [number, number][] {
  if (pts.length <= 2) return pts;
  const [ax, ay] = pts[0];
  const [bx, by] = pts[pts.length - 1];
  const dx = bx - ax;
  const dy = by - ay;
  const norm2 = dx * dx + dy * dy;
  let maxDist2 = -1;
  let idxMax = 0;

  for (let i = 1; i < pts.length - 1; i++) {
    const [px, py] = pts[i];
    let t = norm2 > 1e-12 ? ((px - ax) * dx + (py - ay) * dy) / norm2 : 0;
    t = Math.max(0, Math.min(1, t));
    const projX = ax + t * dx;
    const projY = ay + t * dy;
    const d2 = (px - projX) ** 2 + (py - projY) ** 2;
    if (d2 > maxDist2) {
      maxDist2 = d2;
      idxMax = i;
    }
  }

  if (maxDist2 > eps * eps) {
    const esq = simplificarRdp(pts.slice(0, idxMax + 1), eps);
    const dir = simplificarRdp(pts.slice(idxMax), eps);
    return [...esq.slice(0, -1), ...dir];
  }
  return [pts[0], pts[pts.length - 1]];
}

async function consultarOverpass(
  query: string,
  endpoints: string[],
  timeoutMs: number,
): Promise<{ elementos: Record<string, unknown>[]; espelho: string }> {
  const corpo = new URLSearchParams({ data: query }).toString();
  const falhas: string[] = [];

  for (const url of endpoints) {
    let host = url;
    try {
      host = new URL(url).host;
    } catch {
      // mantém URL literal se inválida
    }
    try {
      const resp = await fetch(url, {
        method: "POST",
        headers: {
          "Accept": "application/json",
          "Content-Type": "application/x-www-form-urlencoded",
          "User-Agent": "ArestaClimbSupabaseSync/2.6",
        },
        body: corpo,
        signal: AbortSignal.timeout(timeoutMs),
      });
      if (!resp.ok) {
        falhas.push(`${host}: HTTP ${resp.status}`);
        continue;
      }
      const json = await resp.json();
      if (
        typeof json?.remark === "string" &&
        (!Array.isArray(json?.elements) || json.elements.length === 0)
      ) {
        falhas.push(`${host}: ${json.remark}`);
        continue;
      }
      if (Array.isArray(json?.elements)) {
        return { elementos: json.elements, espelho: host };
      }
      falhas.push(`${host}: resposta sem lista elements`);
    } catch (erro) {
      const msg = erro instanceof Error ? erro.message : String(erro);
      falhas.push(`${host}: ${msg}`);
    }
  }
  throw new Error(
    `Falha ao consultar espelhos Overpass para rodovias BR (${falhas.join("; ")}).`,
  );
}

/** Extrai exclusivamente as rodovias federais principais (`BR-xxx`) nas regiões sinóticas dos picos. */
export async function coletarMalhaViariaHierarquicaOsm(
  picos: PicoCoordenada[],
  opcoes: OpcoesMalhaViariaOsm = {},
): Promise<RodoviaHierarquicaOsm[]> {
  const regioes = agruparRegioesSinoticas(picos);
  const clausulasPorRegiao = regioes
    .map((r) => {
      const caixa = `${r.minLat.toFixed(2)},${r.minLon.toFixed(2)},${r.maxLat.toFixed(2)},${r.maxLon.toFixed(2)}`;
      // Chaves exatas ("highway"="motorway"/"trunk") usam o índice B-tree do Overpass em segundos
      return [
        `way["highway"="motorway"]["ref"~"BR-"](${caixa});`,
        `way["highway"="trunk"]["ref"~"BR-"](${caixa});`,
        `way["highway"="motorway"]["nat_ref"~"BR-"](${caixa});`,
        `way["highway"="trunk"]["nat_ref"~"BR-"](${caixa});`,
      ].join("\n      ");
    })
    .join("\n      ");

  const query = `
    [out:json][timeout:30];
    (
      ${clausulasPorRegiao}
    );
    out geom;
  `;

  const endpoints = opcoes.endpointsOverpass ?? ENDPOINTS_OVERPASS_PADRAO;
  const timeoutMs = opcoes.timeoutMsPorEspelho ?? 25_000;

  let elementos: Record<string, unknown>[];
  let espelho: string;
  try {
    const consulta = await consultarOverpass(query, endpoints, timeoutMs);
    elementos = consulta.elementos;
    espelho = consulta.espelho;
  } catch (erro) {
    opcoes.saude?.registrarFalha("overpass_osm", erro);
    throw erro;
  }
  const saida: RodoviaHierarquicaOsm[] = [];

  for (const el of elementos) {
    if (
      el.type !== "way" ||
      !Array.isArray(el.geometry) ||
      el.geometry.length < 2
    ) {
      continue;
    }
    const tags = (el.tags ?? {}) as Record<string, string>;
    const hw = tags.highway ?? "";
    if (hw.endsWith("_link")) continue;
    const codigo = extrairCodigoRodoviaBr(tags);
    if (!codigo) continue;

    const bruto: [number, number][] = el.geometry.map(
      (pt: { lon: number; lat: number }) => [Number(pt.lon), Number(pt.lat)],
    );
    const simp = simplificarRdp(bruto, 0.00080);
    if (simp.length >= 2) {
      saida.push({
        classe: "principal",
        nivel: 1,
        codigo,
        poligono: simp.map(([x, y]) => [
          Number(x.toFixed(5)),
          Number(y.toFixed(5)),
        ]),
      });
    }
  }
  opcoes.saude?.registrarSucesso(
    "overpass_osm",
    `${saida.length} rodovias via ${espelho}`,
  );
  return saida;
}

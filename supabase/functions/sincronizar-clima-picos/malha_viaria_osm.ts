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
  "https://overpass.openstreetmap.fr/api/interpreter",
  "https://overpass.private.coffee/api/interpreter",
  "https://maps.mail.ru/osm/tools/overpass/api/interpreter",
  "https://lz4.overpass-api.de/api/interpreter",
  "https://overpass-api.de/api/interpreter",
];

const REGEX_RODOVIA_FEDERAL_BR = /\bBR-\s*(\d{2,3})\b/i;

const CLASSES_VIARIAS_EXCLUIDAS = new Set([
  "construction",
  "proposed",
  "service",
  "footway",
  "cycleway",
  "path",
  "steps",
  "pedestrian",
  "track",
]);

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
  return `osm-br-v6-${picos.length}-${h.toString(16)}`;
}

/** Costura fragmentos contíguos de mesma rodovia `BR-xxx` que compartilham extremidade (~11 m), reduzindo ~20 mil micro-ways para ~1 mil polilinhas contínuas. */
function costurarPolilinhasPorCodigo(
  brutas: Array<{ codigo: string; pontos: [number, number][] }>,
): Array<{ codigo: string; pontos: [number, number][] }> {
  const porCodigo = new Map<string, [number, number][][]>();
  for (const item of brutas) {
    let lista = porCodigo.get(item.codigo);
    if (!lista) {
      lista = [];
      porCodigo.set(item.codigo, lista);
    }
    lista.push(item.pontos);
  }

  const chavePt = (pt: [number, number]): string =>
    `${Math.round(pt[0] * 10000)},${Math.round(pt[1] * 10000)}`;

  const resultado: Array<{ codigo: string; pontos: [number, number][] }> = [];
  for (const [codigo, segmentos] of porCodigo.entries()) {
    const usados = new Uint8Array(segmentos.length);
    const porInicio = new Map<string, number[]>();
    const porFim = new Map<string, number[]>();

    for (let i = 0; i < segmentos.length; i++) {
      const seg = segmentos[i];
      const kIni = chavePt(seg[0]);
      const kFim = chavePt(seg[seg.length - 1]);
      (porInicio.get(kIni) ?? porInicio.set(kIni, []).get(kIni)!).push(i);
      (porFim.get(kFim) ?? porFim.set(kFim, []).get(kFim)!).push(i);
    }

    const pegarVizinhoLivre = (
      mapa: Map<string, number[]>,
      chave: string,
    ): number => {
      const cands = mapa.get(chave);
      if (!cands) return -1;
      for (const idx of cands) {
        if (!usados[idx]) return idx;
      }
      return -1;
    };

    for (let i = 0; i < segmentos.length; i++) {
      if (usados[i]) continue;
      usados[i] = 1;
      let cadeia: [number, number][] = [...segmentos[i]];

      // Estende para frente
      while (true) {
        const kFim = chavePt(cadeia[cadeia.length - 1]);
        const proxIni = pegarVizinhoLivre(porInicio, kFim);
        if (proxIni >= 0) {
          usados[proxIni] = 1;
          cadeia.push(...segmentos[proxIni].slice(1));
          continue;
        }
        const proxFim = pegarVizinhoLivre(porFim, kFim);
        if (proxFim >= 0) {
          usados[proxFim] = 1;
          const inv = [...segmentos[proxFim]].reverse();
          cadeia.push(...inv.slice(1));
          continue;
        }
        break;
      }

      // Estende para trás
      while (true) {
        const kIni = chavePt(cadeia[0]);
        const antFim = pegarVizinhoLivre(porFim, kIni);
        if (antFim >= 0) {
          usados[antFim] = 1;
          cadeia = [...segmentos[antFim].slice(0, -1), ...cadeia];
          continue;
        }
        const antIni = pegarVizinhoLivre(porInicio, kIni);
        if (antIni >= 0) {
          usados[antIni] = 1;
          const inv = [...segmentos[antIni]].reverse();
          cadeia = [...inv.slice(0, -1), ...cadeia];
          continue;
        }
        break;
      }

      resultado.push({ codigo, pontos: cadeia });
    }
  }
  return resultado;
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

/** Extrai exclusivamente as rodovias federais principais (`BR-xxx`, incluindo `highway=primary`) conectando BH aos picos. */
export async function coletarMalhaViariaHierarquicaOsm(
  picos: PicoCoordenada[],
  opcoes: OpcoesMalhaViariaOsm = {},
): Promise<RodoviaHierarquicaOsm[]> {
  const picosComOrigemBh: PicoCoordenada[] = [
    ...picos,
    { id: "__origem_bh", latitude: -19.9191, longitude: -43.9386 },
  ];
  const regioes = agruparRegioesSinoticas(picosComOrigemBh).map((r) => ({
    // Encolhe o excesso sinótico de nuvens (2,4° -> ~0,75° = ~83 km de margem rodoviária), mantendo 100% dos corredores BR-xxx entre BH e os picos com 2,4x menos área de busca
    minLat: Math.max(-85, r.minLat + 1.65),
    maxLat: Math.min(85, r.maxLat - 1.65),
    minLon: Math.max(-179.5, r.minLon + 1.65),
    maxLon: Math.min(179.5, r.maxLon - 1.65),
  }));
  const clausulasPorRegiao = regioes
    .map((r, idx) => {
      const caixa = `${r.minLat.toFixed(2)},${r.minLon.toFixed(2)},${r.maxLat.toFixed(2)},${r.maxLon.toFixed(2)}`;
      // Consulta O(1) pelas relações oficiais de rota federal BR-xxx -> resolve ways membros por chave primária
      // (cobrindo motorway, trunk e primary sem varredura lenta de todas as vias primárias estaduais/municipais)
      return [
        `relation["route"="road"]["ref"~"BR-"](${caixa})->.r${idx};`,
        `.r${idx} out body qt;`,
        `way(r.r${idx})(${caixa});`,
        `out geom qt;`,
      ].join("\n    ");
    })
    .join("\n    ");

  const query = `[out:json][timeout:35];\n    ${clausulasPorRegiao}`;

  const endpoints = opcoes.endpointsOverpass ?? ENDPOINTS_OVERPASS_PADRAO;
  const timeoutMs = opcoes.timeoutMsPorEspelho ?? 32_000;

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

  const codigoPorWayDaRelation = new Map<number, string>();
  for (const el of elementos) {
    if (el.type !== "relation" || !Array.isArray(el.members)) continue;
    const codigoRel = extrairCodigoRodoviaBr(
      (el.tags ?? {}) as Record<string, string>,
    );
    if (!codigoRel) continue;
    for (const m of el.members as Array<{ type?: string; ref?: number }>) {
      if (
        m.type === "way" &&
        typeof m.ref === "number" &&
        !codigoPorWayDaRelation.has(m.ref)
      ) {
        codigoPorWayDaRelation.set(m.ref, codigoRel);
      }
    }
  }

  const fragmentos: Array<{ codigo: string; pontos: [number, number][] }> = [];
  const idsWayVistos = new Set<number>();

  for (const el of elementos) {
    if (
      el.type !== "way" ||
      !Array.isArray(el.geometry) ||
      el.geometry.length < 2
    ) {
      continue;
    }
    if (typeof el.id === "number") {
      if (idsWayVistos.has(el.id)) continue;
      idsWayVistos.add(el.id);
    }
    const tags = (el.tags ?? {}) as Record<string, string>;
    const hw = tags.highway ?? "";
    if (hw.endsWith("_link") || CLASSES_VIARIAS_EXCLUIDAS.has(hw)) continue;
    const codigo =
      extrairCodigoRodoviaBr(tags) ||
      (typeof el.id === "number"
        ? (codigoPorWayDaRelation.get(el.id) ?? "")
        : "");
    if (!codigo) continue;

    const bruto: [number, number][] = el.geometry.map(
      (pt: { lon: number; lat: number }) => [Number(pt.lon), Number(pt.lat)],
    );
    if (bruto.length >= 2) {
      fragmentos.push({ codigo, pontos: bruto });
    }
  }

  const costuradas = costurarPolilinhasPorCodigo(fragmentos);
  const saida: RodoviaHierarquicaOsm[] = [];
  for (const item of costuradas) {
    const simp = simplificarRdp(item.pontos, 0.00110);
    if (simp.length >= 2) {
      saida.push({
        classe: "principal",
        nivel: 1,
        codigo: item.codigo,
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

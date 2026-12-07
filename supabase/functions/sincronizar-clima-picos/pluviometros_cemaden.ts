// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import { arredondar } from "./geometria_contornos.ts";
import type { RegistroSaudeFontes } from "./saude_fontes.ts";
import type { EventoChuvaJson, PicoCoordenada } from "./tipos_clima.ts";

export const URL_CEMADEN_CADASTRO_JSONP =
  "https://resources.cemaden.gov.br/dados/311_24.json";
export const URL_CEMADEN_LEITURAS_UF_BASE =
  "https://resources.cemaden.gov.br/graficos/interativo/getJson2.php";

/** Leitura física validada e recente (`<= 75 min`) de um pluviômetro telemétrico do CEMADEN. */
export interface EstacaoPluviometricaCemaden {
  idEstacao: number;
  uf: string;
  cidade: string;
  nomeEstacao: string;
  latitude: number;
  longitude: number;
  mmHoraAoVivo: number;
  acumulado1hMm: number;
  acumulado24hMm: number;
  idadeMinutos: number;
}

export interface OpcoesColetaCemaden {
  urlCadastroJsonp?: string;
  urlLeiturasUfBase?: string;
  agoraUtc?: Date;
  saude?: RegistroSaudeFontes;
}

/** Envelopes aproximados das UFs brasileiras para consultar apenas estados próximos aos picos. */
const ENVELOPES_UF: ReadonlyArray<{
  uf: string;
  minLat: number;
  maxLat: number;
  minLon: number;
  maxLon: number;
}> = [
  { uf: "MG", minLat: -22.95, maxLat: -14.20, minLon: -51.05, maxLon: -39.85 },
  { uf: "RJ", minLat: -23.40, maxLat: -20.75, minLon: -44.90, maxLon: -40.95 },
  { uf: "SP", minLat: -25.35, maxLat: -19.75, minLon: -53.15, maxLon: -44.15 },
  { uf: "ES", minLat: -21.35, maxLat: -17.85, minLon: -41.90, maxLon: -39.65 },
  { uf: "BA", minLat: -18.35, maxLat: -8.50, minLon: -46.65, maxLon: -37.30 },
  { uf: "GO", minLat: -19.50, maxLat: -12.35, minLon: -53.25, maxLon: -45.90 },
  { uf: "DF", minLat: -16.10, maxLat: -15.45, minLon: -48.30, maxLon: -47.30 },
  { uf: "PR", minLat: -26.75, maxLat: -22.50, minLon: -54.65, maxLon: -48.00 },
  { uf: "SC", minLat: -29.40, maxLat: -25.95, minLon: -53.85, maxLon: -48.30 },
  { uf: "RS", minLat: -33.80, maxLat: -27.05, minLon: -57.65, maxLon: -49.65 },
  { uf: "CE", minLat: -7.90, maxLat: -2.75, minLon: -41.45, maxLon: -37.20 },
  { uf: "RN", minLat: -6.99, maxLat: -4.80, minLon: -38.60, maxLon: -34.95 },
  { uf: "PE", minLat: -9.50, maxLat: -7.15, minLon: -41.35, maxLon: -34.80 },
  { uf: "PB", minLat: -8.35, maxLat: -6.00, minLon: -38.80, maxLon: -34.75 },
  { uf: "MT", minLat: -18.05, maxLat: -7.35, minLon: -61.65, maxLon: -50.20 },
  { uf: "MS", minLat: -24.10, maxLat: -17.15, minLon: -58.20, maxLon: -50.90 },
];


function selecionarUfsProximas(picos: PicoCoordenada[]): string[] {
  const margem = 1.2;
  const ufs = new Set<string>();
  for (const p of picos) {
    for (const env of ENVELOPES_UF) {
      if (
        p.latitude >= env.minLat - margem &&
        p.latitude <= env.maxLat + margem &&
        p.longitude >= env.minLon - margem &&
        p.longitude <= env.maxLon + margem
      ) {
        ufs.add(env.uf);
      }
    }
  }
  return Array.from(ufs);
}

function extrairCadastroJsonp(
  texto: string,
): Map<number, { latitude: number; longitude: number; uf: string }> {
  const ini = texto.indexOf("(");
  const fim = texto.lastIndexOf(")");
  const miolo = ini >= 0 && fim > ini ? texto.slice(ini + 1, fim) : texto;
  const parsed = JSON.parse(miolo);
  const lista = Array.isArray(parsed) ? parsed[0]?.estacao : parsed?.estacao;
  if (!Array.isArray(lista)) {
    throw new Error("Formato JSONP inesperado em 311_24.json");
  }
  const mapa = new Map<
    number,
    { latitude: number; longitude: number; uf: string }
  >();
  for (const e of lista) {
    if (Number(e?.status ?? 0) !== 0) continue;
    const id = Number(e?.idestacao);
    const lat = Number(e?.latitude);
    const lon = Number(e?.longitude);
    if (
      Number.isFinite(id) &&
      Number.isFinite(lat) &&
      Number.isFinite(lon) &&
      lat >= -35 &&
      lat <= 6 &&
      lon >= -75 &&
      lon <= -30
    ) {
      mapa.set(id, { latitude: lat, longitude: lon, uf: String(e?.uf ?? "") });
    }
  }
  return mapa;
}

/** Converte `"DD/MM/YY HH:mm"` (horário UTC retornado pelo `getJson2.php`) em epoch ms. */
function analisarDataHoraCemadenUtc(bruto: string): number | null {
  const m = /^(\d{2})\/(\d{2})\/(\d{2,4})\s+(\d{2}):(\d{2})$/.exec(
    bruto.trim(),
  );
  if (!m) return null;
  const dia = Number(m[1]);
  const mes = Number(m[2]);
  const anoBruto = Number(m[3]);
  const ano = anoBruto < 100 ? 2000 + anoBruto : anoBruto;
  const hora = Number(m[4]);
  const min = Number(m[5]);
  return Date.UTC(ano, mes - 1, dia, hora, min, 0);
}

function lerMilimetrosValidos(
  valor: unknown,
  tetoSanidadeMm: number,
): number | null {
  if (valor === null || valor === undefined || valor === "-") return null;
  const txt = String(valor).trim().replace(",", ".");
  if (txt === "" || txt === "-") return null;
  const n = Number(txt);
  if (!Number.isFinite(n) || n < 0 || n > tetoSanidadeMm) return null;
  return n;
}

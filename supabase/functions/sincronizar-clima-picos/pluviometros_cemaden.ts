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

/**
 * Coleta as leituras telemétricas de 10 min dos pluviômetros oficiais do CEMADEN nas UFs próximas
 * aos picos, descartando estações inativas, defasadas (`> 75 min`) ou com ruído elétrico de báscula.
 */
export async function coletarPluviometrosCemadenAoVivo(
  picos: PicoCoordenada[],
  opcoes: OpcoesColetaCemaden = {},
): Promise<EstacaoPluviometricaCemaden[]> {
  const urlCadastro = opcoes.urlCadastroJsonp ?? URL_CEMADEN_CADASTRO_JSONP;
  const urlUfBase = opcoes.urlLeiturasUfBase ?? URL_CEMADEN_LEITURAS_UF_BASE;
  const agoraMs = (opcoes.agoraUtc ?? new Date()).getTime();
  const saude = opcoes.saude;

  const ufsAlvo = selecionarUfsProximas(picos);
  if (ufsAlvo.length === 0) return [];

  try {
    const respCad = await fetch(urlCadastro, {
      headers: { "User-Agent": "ArestaSupabaseClimaSync/2.5" },
      signal: AbortSignal.timeout(7500),
    });
    if (!respCad.ok) {
      throw new Error(`Cadastro CEMADEN HTTP ${respCad.status}`);
    }
    const textoJsonp = (await respCad.text()).trim();
    const coordsPorId = extrairCadastroJsonp(textoJsonp);

    let falhasUf = 0;
    const leiturasBrutas: Array<Record<string, unknown>> = [];
    await Promise.all(
      ufsAlvo.map(async (uf) => {
        try {
          const separador = urlUfBase.includes("?") ? "&" : "?";
          const respUf = await fetch(`${urlUfBase}${separador}uf=${uf}`, {
            headers: { "User-Agent": "ArestaSupabaseClimaSync/2.5" },
            signal: AbortSignal.timeout(7000),
          });
          if (!respUf.ok) throw new Error(`UF ${uf} HTTP ${respUf.status}`);
          const jsonUf = await respUf.json();
          if (Array.isArray(jsonUf)) {
            for (const item of jsonUf) {
              if (item && typeof item === "object") {
                leiturasBrutas.push(item as Record<string, unknown>);
              }
            }
          }
        } catch (_) {
          falhasUf++;
        }
      }),
    );

    if (falhasUf === ufsAlvo.length) {
      throw new Error(`Todas as ${ufsAlvo.length} UFs do CEMADEN falharam`);
    }

    const validas: EstacaoPluviometricaCemaden[] = [];
    const idsVistos = new Set<number>();
    for (const item of leiturasBrutas) {
      const id = Number(item.idestacao);
      if (!Number.isFinite(id) || idsVistos.has(id)) continue;
      idsVistos.add(id);
      const cad = coordsPorId.get(id);
      if (!cad) continue;

      const instanteMs = analisarDataHoraCemadenUtc(
        String(item.datahoraUltimovalor ?? ""),
      );
      if (instanteMs === null) continue;
      const idadeMinutos = (agoraMs - instanteMs) / 60000;
      // Rejeita estações offline/congeladas (> 75 min) ou com relógio irreconciliável (> 45 min no futuro)
      if (idadeMinutos < -45 || idadeMinutos > 75) continue;

      const ult10m = lerMilimetrosValidos(item.ultimovalor, 50);
      const acc1h = lerMilimetrosValidos(item.acc1hr, 180);
      const acc24h = lerMilimetrosValidos(item.acc24hr, 450);
      if (ult10m === null) continue;

      const taxa10m = ult10m >= 0.2 ? ult10m * 6.0 : 0;
      const taxa1h =
        ult10m === 0 && acc1h !== null && acc1h >= 0.8 && idadeMinutos <= 35
          ? acc1h * 0.65
          : 0;
      const mmHoraAoVivo = Math.max(taxa10m, taxa1h);

      validas.push({
        idEstacao: id,
        uf: String(item.uf ?? cad.uf),
        cidade: String(item.cidade ?? ""),
        nomeEstacao: String(item.nomeestacao ?? ""),
        latitude: cad.latitude,
        longitude: cad.longitude,
        mmHoraAoVivo: arredondar(mmHoraAoVivo, 2),
        acumulado1hMm: acc1h ?? 0,
        acumulado24hMm: acc24h ?? 0,
        idadeMinutos: arredondar(idadeMinutos, 1),
      });
    }

    const chovendoAgora = validas.filter((e) => e.mmHoraAoVivo > 0).length;
    const resumo = `${validas.length} PCDs ativas (${chovendoAgora} com chuva agora)`;
    if (falhasUf > 0) {
      saude?.registrarParcial(
        "cemaden_pluviometros",
        `${resumo}; ${falhasUf}/${ufsAlvo.length} UFs falharam`,
      );
    } else {
      saude?.registrarSucesso("cemaden_pluviometros", resumo);
    }
    return validas;
  } catch (erro) {
    saude?.registrarFalha("cemaden_pluviometros", erro);
    console.warn(
      `[sincronizar-clima-picos] Pluviômetros CEMADEN indisponíveis (${erro}).`,
    );
    return [];
  }
}

/**
 * Interpola por inverso do quadrado da distância (Shepard IDW, `raio <= 0,16° ≈ 17,5 km`)
 * a taxa real de chuva medida em solo pelos pluviômetros telemétricos próximos.
 * Estações secas (`0 mm/h`) entram no denominador para conter a mancha onde não chove.
 */
export function interpolarChuvaPluviometrosCemaden(
  estacoes: ReadonlyArray<EstacaoPluviometricaCemaden>,
  lat: number,
  lon: number,
): number {
  if (estacoes.length === 0) return 0;
  const raioMaxGraus = 0.16;
  const eps2 = 0.022 * 0.022;
  const cosLat = Math.cos((lat * Math.PI) / 180);

  let menorDistMolhada = Infinity;
  let somaPesos = 0;
  let somaValores = 0;

  for (const e of estacoes) {
    const dy = lat - e.latitude;
    if (Math.abs(dy) > raioMaxGraus) continue;
    const dx = (lon - e.longitude) * cosLat;
    if (Math.abs(dx) > raioMaxGraus) continue;
    const d2 = dx * dx + dy * dy;
    if (d2 > raioMaxGraus * raioMaxGraus) continue;

    if (e.mmHoraAoVivo > 0) {
      const d = Math.sqrt(d2);
      if (d < menorDistMolhada) menorDistMolhada = d;
    }
    const peso = 1 / (d2 + eps2);
    somaPesos += peso;
    somaValores += e.mmHoraAoVivo * peso;
  }

  if (!Number.isFinite(menorDistMolhada) || somaPesos <= 0) return 0;
  const idw = somaValores / somaPesos;
  const decaimentoBorda = Math.max(
    0,
    1 - Math.pow(menorDistMolhada / raioMaxGraus, 2),
  );
  return arredondar(idw * decaimentoBorda, 2);
}

/**
 * Incorpora o acumulado físico medido nas últimas 24h por pluviômetros CEMADEN a até `~12 km`
 * de cada pico para que pancadas locais reais não passem despercebidas nos cards de umidade.
 */
export function mesclarPluviometrosCemadenNosPicos(
  picos: ReadonlyArray<PicoCoordenada>,
  chuvaPorPico: Record<string, EventoChuvaJson[]>,
  estacoes: ReadonlyArray<EstacaoPluviometricaCemaden>,
  dataReferenciaIso: string,
): Record<string, EventoChuvaJson[]> {
  if (estacoes.length === 0) return chuvaPorPico;
  const raioPicoGraus = 0.11;
  const resultado: Record<string, EventoChuvaJson[]> = { ...chuvaPorPico };

  for (const pico of picos) {
    const cosLat = Math.cos((pico.latitude * Math.PI) / 180);
    let menorDist = Infinity;
    let mmMedidoMaisProximo = 0;

    for (const e of estacoes) {
      const mmEstacao = Math.max(e.acumulado24hMm, e.acumulado1hMm);
      if (mmEstacao < 1.0 && e.mmHoraAoVivo < 0.6) continue;
      const d = Math.hypot(
        (pico.longitude - e.longitude) * cosLat,
        pico.latitude - e.latitude,
      );
      if (d <= raioPicoGraus && d < menorDist) {
        menorDist = d;
        mmMedidoMaisProximo = arredondar(
          Math.max(mmEstacao, e.mmHoraAoVivo * 0.5),
          1,
        );
      }
    }

    if (mmMedidoMaisProximo < 1.0) continue;

    const existentes = resultado[pico.id] ? [...resultado[pico.id]] : [];
    let atualizouHoje = false;
    for (let i = 0; i < existentes.length; i++) {
      if (existentes[i].data === dataReferenciaIso) {
        existentes[i] = {
          ...existentes[i],
          mm: Math.max(existentes[i].mm, mmMedidoMaisProximo),
        };
        atualizouHoje = true;
      }
    }
    if (!atualizouHoje) {
      existentes.push({ data: dataReferenciaIso, mm: mmMedidoMaisProximo });
    }
    resultado[pico.id] = existentes;
  }

  return resultado;
}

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

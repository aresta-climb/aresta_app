// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import type { RegistroSaudeFontes } from "./saude_fontes.ts";
import {
  type EventoChuvaJson,
  type PicoCoordenada,
  URL_OPEN_METEO_FORECAST,
} from "./tipos_clima.ts";

/** Amostra meteorológica pontual (precipitação confirmada por código WMO e vetor de vento 10m). */
export interface AmostraGradeClima {
  mmHora: number;
  tempestadeSeveraMmHora: number;
  ventoWx: number;
  ventoWy: number;
}

/** Envelope geográfico retangular de uma região sinótica. */
export interface EnvelopeRegiaoMeteo {
  minLat: number;
  maxLat: number;
  minLon: number;
  maxLon: number;
}

/** Malha regular mesoescala do Open-Meteo pronta para interpolação bilinear. */
export interface GradeMesoescalaOpenMeteo {
  minLat: number;
  minLon: number;
  passoLat: number;
  passoLon: number;
  grade: AmostraGradeClima[][];
}

export interface OpcoesMalhaOpenMeteo {
  urlOpenMeteoForecast?: string;
  atrasoRetentativa429Ms?: number;
  saude?: RegistroSaudeFontes;
}

/**
 * Consulta o histórico horário observado dos últimos 5 dias até o instante civil local atual
 * (`timezone=auto`) de cada pico, descartando horas futuras e filtrando condensação de modelo NWP
 * em céu nublado sem código WMO de precipitação real (`weather_code < 51`).
 */
export async function coletarHistoricoChuvaPicosOpenMeteo(
  picos: PicoCoordenada[],
  urlOpenMeteo: string = URL_OPEN_METEO_FORECAST,
): Promise<Record<string, EventoChuvaJson[]>> {
  const tamanhoLote = 40;
  const chuvaPorPico: Record<string, EventoChuvaJson[]> = {};

  for (let ini = 0; ini < picos.length; ini += tamanhoLote) {
    const lote = picos.slice(ini, ini + tamanhoLote);
    const lats = lote.map((p) => p.latitude.toFixed(5)).join(",");
    const lons = lote.map((p) => p.longitude.toFixed(5)).join(",");
    const url = `${urlOpenMeteo}?latitude=${lats}&longitude=${lons}&hourly=precipitation,weather_code&current=precipitation&past_days=5&forecast_days=1&timezone=auto`;

    const resp = await fetch(url, {
      headers: { "User-Agent": "ArestaSupabaseClimaSync/2.5" },
    });
    if (!resp.ok) {
      throw new Error(`Open-Meteo (histórico) retornou HTTP ${resp.status}`);
    }
    const json = await resp.json();
    const entradas = Array.isArray(json) ? json : [json];
    if (entradas.length !== lote.length) {
      throw new Error(
        `Contagem Open-Meteo inesperada (${entradas.length} != ${lote.length}).`,
      );
    }

    for (let k = 0; k < lote.length; k++) {
      const entrada = entradas[k];
      const horaAtualLocal = String(entrada?.current?.time ?? "");
      const horas: string[] = entrada?.hourly?.time ?? [];
      const precipitacoes: Array<number | null> =
        entrada?.hourly?.precipitation ?? [];
      const codigosWmo: Array<number | null> =
        entrada?.hourly?.weather_code ?? [];

      const acumuladoPorDiaLocal = new Map<string, number>();
      const picoHoraPorDiaLocal = new Map<string, number>();
      for (let h = 0; h < horas.length; h++) {
        const carimboHora = horas[h];
        if (!carimboHora || carimboHora.length < 10) continue;
        if (horaAtualLocal.length >= 13 && carimboHora > horaAtualLocal) {
          continue;
        }
        const mm = Number(precipitacoes[h] ?? 0);
        if (!Number.isFinite(mm) || mm < 0.12) continue;
        const wmoBruto = codigosWmo[h];
        if (wmoBruto !== undefined && wmoBruto !== null) {
          const codigoWmo = Number(wmoBruto);
          if (Number.isFinite(codigoWmo) && codigoWmo < 51 && mm < 0.40) {
            continue;
          }
        }
        const diaLocal = carimboHora.slice(0, 10);
        acumuladoPorDiaLocal.set(
          diaLocal,
          (acumuladoPorDiaLocal.get(diaLocal) ?? 0) + mm,
        );
        const picoAnt = picoHoraPorDiaLocal.get(diaLocal) ?? 0;
        if (mm > picoAnt) picoHoraPorDiaLocal.set(diaLocal, mm);
      }

      const eventosValidos: EventoChuvaJson[] = [];
      for (const [dataLocal, somaMm] of acumuladoPorDiaLocal.entries()) {
        const picoHora = picoHoraPorDiaLocal.get(dataLocal) ?? 0;
        if (somaMm >= 1.6 || (somaMm >= 1.0 && picoHora >= 0.55)) {
          eventosValidos.push({
            data: dataLocal,
            mm: Math.round(somaMm * 10) / 10,
          });
        }
      }

      if (eventosValidos.length > 0) {
        chuvaPorPico[lote[k].id] = eventosValidos;
      }
    }
  }

  return chuvaPorPico;
}

/** Cria uma malha mesoescala zerada (sem vento ou chuva sintéticos) quando o Open-Meteo está indisponível. */
export function criarGradeMesoescalaZerada(
  regiao: EnvelopeRegiaoMeteo,
): GradeMesoescalaOpenMeteo {
  const spanLat = regiao.maxLat - regiao.minLat;
  const spanLon = regiao.maxLon - regiao.minLon;
  const rows = Math.max(10, Math.min(18, Math.round(spanLat / 0.42) + 1));
  const cols = Math.max(10, Math.min(18, Math.round(spanLon / 0.42) + 1));
  return {
    minLat: regiao.minLat,
    minLon: regiao.minLon,
    passoLat: spanLat / (rows - 1),
    passoLon: spanLon / (cols - 1),
    grade: Array.from({ length: rows }, () =>
      Array.from({ length: cols }, () => ({
        mmHora: 0,
        tempestadeSeveraMmHora: 0,
        ventoWx: 0,
        ventoWy: 0,
      })),
    ),
  };
}

/**
 * Coleta a malha mesoescala (`~0,42° ≈ 46 km`, até `18×18`) do Open-Meteo para vento real a 10m
 * e precipitação convectiva em zonas cegas sem radar, convertendo `current.interval` (`900 s`) em `mm/h`.
 */
export async function coletarGradeMesoescalaOpenMeteo(
  regiao: EnvelopeRegiaoMeteo,
  opcoes: OpcoesMalhaOpenMeteo = {},
): Promise<GradeMesoescalaOpenMeteo> {
  const urlOpenMeteo = opcoes.urlOpenMeteoForecast ?? URL_OPEN_METEO_FORECAST;
  const atraso429Ms = opcoes.atrasoRetentativa429Ms ?? 900;
  const malha = criarGradeMesoescalaZerada(regiao);
  const rows = malha.grade.length;
  const cols = malha.grade[0].length;

  const pontos: Array<{ r: number; c: number; lat: number; lon: number }> = [];
  for (let r = 0; r < rows; r++) {
    const lat = malha.minLat + r * malha.passoLat;
    for (let c = 0; c < cols; c++) {
      pontos.push({ r, c, lat, lon: malha.minLon + c * malha.passoLon });
    }
  }

  const tamanhoLote = 90;
  const lotes: Array<typeof pontos> = [];
  for (let ini = 0; ini < pontos.length; ini += tamanhoLote) {
    lotes.push(pontos.slice(ini, ini + tamanhoLote));
  }

  await executarEmConcorrenciaLimitada(lotes, 2, async (lote) => {
    const latsStr = lote.map((p) => p.lat.toFixed(3)).join(",");
    const lonsStr = lote.map((p) => p.lon.toFixed(3)).join(",");
    const url = `${urlOpenMeteo}?latitude=${latsStr}&longitude=${lonsStr}&current=precipitation,rain,showers,weather_code,cloud_cover,wind_speed_10m,wind_direction_10m&timezone=UTC`;

    let resp = await fetch(url, {
      headers: { "User-Agent": "ArestaSupabaseClimaSync/2.5" },
    });
    if (resp.status === 429 && atraso429Ms > 0) {
      await new Promise((r) => setTimeout(r, atraso429Ms));
      resp = await fetch(url, {
        headers: { "User-Agent": "ArestaSupabaseClimaSync/2.5" },
      });
    }
    if (!resp.ok) {
      throw new Error(`Open-Meteo (malha ao vivo) retornou HTTP ${resp.status}`);
    }
    const json = await resp.json();
    const entradas = Array.isArray(json) ? json : [json];
    if (entradas.length !== lote.length) {
      throw new Error(
        `Contagem da malha Open-Meteo inesperada (${entradas.length} != ${lote.length}).`,
      );
    }

    for (let k = 0; k < lote.length; k++) {
      const cur = entradas[k]?.current ?? {};
      const intervaloSeg = Number(cur.interval);
      const fatorParaMmHora =
        Number.isFinite(intervaloSeg) && intervaloSeg > 0
          ? 3600 / Math.max(60, intervaloSeg)
          : 1;
      const precip = Number(cur.precipitation ?? 0) * fatorParaMmHora;
      const chuva =
        (Number(cur.rain ?? 0) + Number(cur.showers ?? 0)) * fatorParaMmHora;
      const codigoWmo = Number(cur.weather_code ?? 0);
      const coberturaNuvens = Number(cur.cloud_cover ?? 0);
      const taxaBruta = Math.max(
        0,
        Number.isFinite(precip) ? precip : 0,
        Number.isFinite(chuva) ? chuva : 0,
      );
      const chuvaConfirmadaModelo =
        codigoWmo >= 51 && coberturaNuvens >= 65 && taxaBruta >= 0.65;
      const tempestadeSevera =
        codigoWmo >= 63 && coberturaNuvens >= 85 && taxaBruta >= 2.5;

      const velBruta = Number(cur.wind_speed_10m);
      const dirBruta = Number(cur.wind_direction_10m);
      const temVentoReal =
        cur.wind_speed_10m !== undefined &&
        cur.wind_speed_10m !== null &&
        Number.isFinite(velBruta) &&
        velBruta > 0 &&
        cur.wind_direction_10m !== undefined &&
        cur.wind_direction_10m !== null &&
        Number.isFinite(dirBruta);
      const velKmh = temVentoReal ? Math.max(0, velBruta) : 0;
      const rumoParaRad = temVentoReal
        ? (((dirBruta + 180) % 360) * Math.PI) / 180
        : 0;

      const pt = lote[k];
      malha.grade[pt.r][pt.c] = {
        mmHora: chuvaConfirmadaModelo ? taxaBruta : 0,
        tempestadeSeveraMmHora: tempestadeSevera ? taxaBruta : 0,
        ventoWx: temVentoReal ? Math.sin(rumoParaRad) * velKmh : 0,
        ventoWy: temVentoReal ? Math.cos(rumoParaRad) * velKmh : 0,
      };
    }
  });

  opcoes.saude?.registrarSucesso(
    "open_meteo_malha",
    `${pontos.length} pontos (vento e zonas cegas)`,
  );
  return malha;
}

/** Interpola bilinearmente precipitação e componentes vetoriais de vento sobre [malha]. */
export function interpolarGradeMesoescalaOpenMeteo(
  malha: GradeMesoescalaOpenMeteo,
  lat: number,
  lon: number,
): AmostraGradeClima {
  const { grade, minLat, minLon, passoLat, passoLon } = malha;
  const rows = grade.length;
  const cols = grade[0].length;
  const rf = Math.max(0, Math.min(rows - 1.0001, (lat - minLat) / passoLat));
  const cf = Math.max(0, Math.min(cols - 1.0001, (lon - minLon) / passoLon));
  const r0 = Math.floor(rf);
  const c0 = Math.floor(cf);
  const r1 = Math.min(rows - 1, r0 + 1);
  const c1 = Math.min(cols - 1, c0 + 1);
  const tr = rf - r0;
  const tc = cf - c0;

  const a00 = grade[r0][c0];
  const a01 = grade[r0][c1];
  const a10 = grade[r1][c0];
  const a11 = grade[r1][c1];
  const bilerp = (v00: number, v01: number, v10: number, v11: number): number =>
    v00 + (v01 - v00) * tc + (v10 + (v11 - v10) * tc - (v00 + (v01 - v00) * tc)) * tr;

  return {
    mmHora: bilerp(a00.mmHora, a01.mmHora, a10.mmHora, a11.mmHora),
    tempestadeSeveraMmHora: bilerp(
      a00.tempestadeSeveraMmHora,
      a01.tempestadeSeveraMmHora,
      a10.tempestadeSeveraMmHora,
      a11.tempestadeSeveraMmHora,
    ),
    ventoWx: bilerp(a00.ventoWx, a01.ventoWx, a10.ventoWx, a11.ventoWx),
    ventoWy: bilerp(a00.ventoWy, a01.ventoWy, a10.ventoWy, a11.ventoWy),
  };
}

async function executarEmConcorrenciaLimitada<T>(
  itens: T[],
  limite: number,
  tarefa: (item: T) => Promise<void>,
): Promise<void> {
  let proximoIndice = 0;
  const trabalhadores = Array.from(
    { length: Math.min(limite, itens.length) },
    async () => {
      while (proximoIndice < itens.length) {
        const atual = itens[proximoIndice++];
        await tarefa(atual);
      }
    },
  );
  await Promise.all(trabalhadores);
}

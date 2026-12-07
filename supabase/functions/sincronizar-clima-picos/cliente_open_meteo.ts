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


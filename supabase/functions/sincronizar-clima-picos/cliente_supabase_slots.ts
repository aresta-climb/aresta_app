// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import type { CotaAltimetricaDem, EventoChuvaJson } from "./tipos_clima.ts";

export interface EstadoClimaPersistido {
  chuvaPorPico: Record<string, EventoChuvaJson[]>;
  ultimoHistoricoMeteoEm: string | null;
}

/** Lê o snapshot de altimetria já consolidado no Supabase (`atual`, com fallback para `copia_seguranca`). */
export async function lerAltimetriaExistenteSupabase(
  supabaseUrl: string,
  chaveServiceRole: string,
): Promise<Record<string, CotaAltimetricaDem>> {
  const tabela = "snapshots_altimetria_picos";
  for (const slot of ["atual", "copia_seguranca"]) {
    const resp = await fetch(
      `${supabaseUrl}/rest/v1/snapshots_altimetria_picos?slot=eq.${slot}&select=altimetria_por_pico&limit=1`,
      {
        headers: {
          apikey: chaveServiceRole,
          Authorization: `Bearer ${chaveServiceRole}`,
          Accept: "application/json",
        },
      },
    );
    if (!resp.ok) {
      // Erro de leitura (ex.: 403 sem GRANT ao service_role) não pode virar "sem dados":
      // isso fazia a altimetria ser reextraída e a malha viária refeita a cada execução.
      throw new Error(
        `Leitura de ${tabela} (${slot}) falhou: HTTP ${resp.status} ${await resp.text()}`,
      );
    }
    const linhas = await resp.json();
    if (
      Array.isArray(linhas) &&
      linhas.length > 0 &&
      linhas[0]?.altimetria_por_pico &&
      typeof linhas[0].altimetria_por_pico === "object"
    ) {
      return linhas[0].altimetria_por_pico as Record<
        string,
        CotaAltimetricaDem
      >;
    }
  }
  return {};
}

/** Lê o `versao_hash` atual da malha viária já salva no Supabase (`atual` ou `copia_seguranca`). */
export async function lerVersaoMalhaViariaSupabase(
  supabaseUrl: string,
  chaveServiceRole: string,
): Promise<string | null> {
  const tabela = "snapshots_malha_viaria_picos";
  for (const slot of ["atual", "copia_seguranca"]) {
    const resp = await fetch(
      `${supabaseUrl}/rest/v1/snapshots_malha_viaria_picos?slot=eq.${slot}&select=versao_hash&limit=1`,
      {
        headers: {
          apikey: chaveServiceRole,
          Authorization: `Bearer ${chaveServiceRole}`,
          Accept: "application/json",
        },
      },
    );
    if (!resp.ok) {
      // Erro de leitura (ex.: 403 sem GRANT ao service_role) não pode virar "sem dados":
      // isso fazia a altimetria ser reextraída e a malha viária refeita a cada execução.
      throw new Error(
        `Leitura de ${tabela} (${slot}) falhou: HTTP ${resp.status} ${await resp.text()}`,
      );
    }
    const linhas = await resp.json();
    if (
      Array.isArray(linhas) &&
      linhas.length > 0 &&
      typeof linhas[0]?.versao_hash === "string"
    ) {
      return linhas[0].versao_hash;
    }
  }
  return null;
}

/**
 * Lê a curva hídrica de 5 dias e o carimbo da última coleta horária do Open-Meteo em `estado_clima_picos`,
 * permitindo que ciclos de 10 minutos atualizem radar + pluviômetros sem reconsultar 120h de histórico a cada 10 min.
 */
export async function lerEstadoClimaExistenteSupabase(
  supabaseUrl: string,
  chaveServiceRole: string,
): Promise<EstadoClimaPersistido> {
  const tabela = "estado_clima_picos";
  for (const slot of ["atual", "copia_seguranca"]) {
    const resp = await fetch(
      `${supabaseUrl}/rest/v1/estado_clima_picos?slot=eq.${slot}&select=chuva_por_pico,saude_fontes&limit=1`,
      {
        headers: {
          apikey: chaveServiceRole,
          Authorization: `Bearer ${chaveServiceRole}`,
          Accept: "application/json",
        },
      },
    );
    if (!resp.ok) {
      throw new Error(
        `Leitura de ${tabela} (${slot}) falhou: HTTP ${resp.status} ${await resp.text()}`,
      );
    }
    const linhas = await resp.json();
    if (Array.isArray(linhas) && linhas.length > 0 && linhas[0]) {
      const brutoChuva = linhas[0].chuva_por_pico;
      const chuvaPorPico =
        brutoChuva && typeof brutoChuva === "object"
          ? (brutoChuva as Record<string, EventoChuvaJson[]>)
          : {};
      const histFonte = linhas[0]?.saude_fontes?.open_meteo_historico;
      const ultimoHistoricoMeteoEm =
        histFonte?.status === "ok" && typeof histFonte?.verificado_em === "string"
          ? histFonte.verificado_em
          : null;
      if (Object.keys(chuvaPorPico).length > 0 || ultimoHistoricoMeteoEm) {
        return { chuvaPorPico, ultimoHistoricoMeteoEm };
      }
    }
  }
  return { chuvaPorPico: {}, ultimoHistoricoMeteoEm: null };
}

/** Invoca uma RPC PostgREST transacional no Supabase para rotacionar os slots `atual` -> `copia_seguranca`. */
export async function chamarRpcSupabase(
  supabaseUrl: string,
  chaveServiceRole: string,
  nomeFuncao: string,
  parametros: Record<string, unknown>,
): Promise<void> {
  const resp = await fetch(`${supabaseUrl}/rest/v1/rpc/${nomeFuncao}`, {
    method: "POST",
    headers: {
      apikey: chaveServiceRole,
      Authorization: `Bearer ${chaveServiceRole}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify(parametros),
  });
  if (!resp.ok) {
    const erroTxt = await resp.text();
    throw new Error(`RPC ${nomeFuncao} falhou (${resp.status}): ${erroTxt}`);
  }
}

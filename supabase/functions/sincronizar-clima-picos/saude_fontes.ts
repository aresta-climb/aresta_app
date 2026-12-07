// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/** Estado de uma fonte externa em uma execução do coletor. */
export type StatusFonte = "ok" | "parcial" | "falha";

/** Registro serializado em `estado_clima_picos.saude_fontes`. */
export interface EstadoFonteJson {
  status: StatusFonte;
  verificado_em: string;
  detalhe: string;
}

const PESO_STATUS: Record<StatusFonte, number> = { ok: 0, parcial: 1, falha: 2 };

/**
 * Registro de saúde das fontes externas de uma execução do coletor.
 *
 * Existe para eliminar degradações silenciosas (Princípio VIII do `AGENTS.md`): toda falha
 * ou substituição de fonte fica gravada no snapshot e pode ser exibida no app e alertada.
 * O pior status de uma fonte na execução prevalece — um sucesso posterior nunca apaga uma falha.
 */
export class RegistroSaudeFontes {
  private readonly estados = new Map<string, EstadoFonteJson>();
  private readonly relogio: () => Date;

  constructor(relogio: () => Date = () => new Date()) {
    this.relogio = relogio;
  }

  registrarSucesso(fonte: string, detalhe = ""): void {
    this.registrar(fonte, "ok", detalhe);
  }

  /** Preserva o instante real de uma coleta anterior reutilizada dentro da janela de frescor. */
  registrarSucessoPreservado(
    fonte: string,
    verificadoEmIso: string,
    detalhe = "",
  ): void {
    const anterior = this.estados.get(fonte);
    if (anterior && PESO_STATUS[anterior.status] >= PESO_STATUS.ok) return;
    this.estados.set(fonte, {
      status: "ok",
      verificado_em: verificadoEmIso,
      detalhe,
    });
  }

  registrarParcial(fonte: string, detalhe: string): void {
    this.registrar(fonte, "parcial", detalhe);
  }

  registrarFalha(fonte: string, erro: unknown): void {
    const detalhe = erro instanceof Error ? erro.message : String(erro);
    this.registrar(fonte, "falha", detalhe);
  }

  possuiFalha(fonte: string): boolean {
    return this.estados.get(fonte)?.status === "falha";
  }

  /** Fontes com status `parcial` ou `falha` nesta execução. */
  fontesDegradadas(): string[] {
    return [...this.estados.entries()]
      .filter(([, e]) => e.status !== "ok")
      .map(([fonte]) => fonte);
  }

  paraJson(): Record<string, EstadoFonteJson> {
    return Object.fromEntries(this.estados.entries());
  }

  private registrar(fonte: string, status: StatusFonte, detalhe: string): void {
    const anterior = this.estados.get(fonte);
    if (anterior && PESO_STATUS[anterior.status] >= PESO_STATUS[status]) return;
    this.estados.set(fonte, {
      status,
      verificado_em: this.relogio().toISOString(),
      detalhe,
    });
  }
}

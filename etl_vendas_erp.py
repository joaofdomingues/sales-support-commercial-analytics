"""
Automação ETL Comercial & Preparação de Modelo Power BI (Rede de Concessionários)
Autor: João Domingues
Descrição: Lê exportações operacionais do ERP (Excel), valida integridade de encomendas,
           calcula faturação líquida, alertas de stock e escalões de rappel, e exporta
           tabelas normalizadas (Star Schema) prontas a importar no Power BI.
"""

import pandas as pd
from pathlib import Path

INPUT_EXCEL = Path("Moteo_Sales_Support_Dashboard_2026.xlsx")
OUTPUT_DIR = Path("data_powerbi")


def calcular_rappel(pct_atingimento: float) -> tuple[str, float]:
    if pct_atingimento >= 1.10:
        return "Ouro (>=110%)", 0.035
    if pct_atingimento >= 1.00:
        return "Prata (100-109%)", 0.020
    if pct_atingimento >= 0.90:
        return "Bronze (90-99%)", 0.010
    return "Sem Rappel", 0.0


def run_etl():
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

    df_erp = pd.read_excel(INPUT_EXCEL, sheet_name="Dados_Vendas_ERP")
    df_targets = pd.read_excel(INPUT_EXCEL, sheet_name="Objetivos_Rappel").rename(columns={"Mês": "Mes"})
    df_catalog = pd.read_excel(INPUT_EXCEL, sheet_name="Tabela_Precos_Catalogo")

    df_erp["Campanha"] = df_erp["Campanha"].fillna("Sem Campanha").str.strip()
    df_erp["Faturacao_Bruta_EUR"] = df_erp["Unidades_Vendidas"] * df_erp["PVP_Unitario_EUR"]
    df_erp["Faturacao_Liquida_EUR"] = df_erp["Faturacao_Bruta_EUR"] * (1 - df_erp["Desconto_Campanha_Pct"])
    df_erp["Alerta_Stock"] = df_erp["Stock_Concessionario"].apply(
        lambda s: "Repor Stock" if s <= 2 else "Stock OK"
    )

    dim_concessionario = (
        df_erp[["Cod_Concessionario", "Concessionario", "Regiao", "Cidade"]]
        .drop_duplicates()
        .sort_values("Cod_Concessionario")
    )
    dim_modelo = df_catalog[
        ["Cod_Modelo", "Modelo", "Segmento", "PVP_Recomendado_EUR", "Custo_Concessionario_EUR"]
    ].copy()
    dim_modelo["Margem_Unit_EUR"] = dim_modelo["PVP_Recomendado_EUR"] - dim_modelo["Custo_Concessionario_EUR"]

    vendas_mes = (
        df_erp.groupby(["Mes", "Cod_Concessionario"], as_index=False)
        .agg(
            Vendas_Realizadas=("Unidades_Vendidas", "sum"),
            Faturacao_Liquida_EUR=("Faturacao_Liquida_EUR", "sum"),
            Motos_Demo_Ativas=("Motos_Demonstracao", "sum"),
        )
    )
    base_targets = df_targets[["Mes", "Cod_Concessionario", "Concessionario", "Regiao", "Objetivo_Unidades", "Meta_Motos_Demo"]]
    resumo_rappel = base_targets.merge(vendas_mes, on=["Mes", "Cod_Concessionario"], how="left").fillna(0)
    resumo_rappel["Pct_Atingimento"] = resumo_rappel["Vendas_Realizadas"] / resumo_rappel["Objetivo_Unidades"]
    resumo_rappel[["Escalao_Rappel", "Taxa_Rappel_Pct"]] = resumo_rappel["Pct_Atingimento"].apply(
        lambda p: pd.Series(calcular_rappel(p))
    )
    resumo_rappel["Valor_Rappel_EUR"] = (
        resumo_rappel["Faturacao_Liquida_EUR"] * resumo_rappel["Taxa_Rappel_Pct"]
    ).round(2)
    resumo_rappel["Bonus_Demo_EUR"] = resumo_rappel.apply(
        lambda r: 250.0 if r["Motos_Demo_Ativas"] >= r["Meta_Motos_Demo"] else 0.0, axis=1
    )

    dim_concessionario.to_csv(OUTPUT_DIR / "Dim_Concessionario.csv", index=False, encoding="utf-8-sig")
    dim_modelo.to_csv(OUTPUT_DIR / "Dim_Modelo.csv", index=False, encoding="utf-8-sig")
    df_erp.to_csv(OUTPUT_DIR / "Fact_Vendas_ERP.csv", index=False, encoding="utf-8-sig")
    resumo_rappel.to_csv(OUTPUT_DIR / "Fact_Rappel_Mensal.csv", index=False, encoding="utf-8-sig")
    print("ETL concluído com sucesso. Ficheiros prontos em:", OUTPUT_DIR.resolve())


if __name__ == "__main__":
    run_etl()

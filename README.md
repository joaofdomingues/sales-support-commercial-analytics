# Projeto 2: Automação ETL Comercial & Modelo Analítico Power BI (Rede de Concessionários)

## Objetivo
Demonstrar um fluxo completo de **Sales Support & Business Intelligence** aplicado à gestão comercial de uma rede de concessionários de motociclos:
1. **Ingestão e Limpeza de Dados ERP (`etl_vendas_erp.py`)**: leitura automática de mapas operacionais de encomendas/faturação, validação de descontos de campanha, alertas de stock mínimo e apuramento mensal de escalões de rappel e bónus de motos de demonstração.
2. **Modelo Dimensional para Power BI (`data_powerbi/`)**: geração automática de tabelas normalizadas em esquema estrela (`Dim_Concessionario`, `Dim_Modelo`, `Fact_Vendas_ERP`, `Fact_Objetivos_Mensais`).
3. **Camada Analítica SQL & DAX (`queries_sql_e_dax.sql`)**: views SQL para reporting comercial e medidas DAX prontas a colar no Power BI Desktop.

## Estrutura do Pacote
- `etl_vendas_erp.py` — Script Python (pandas) de automação do fecho mensal e preparação de dados BI.
- `queries_sql_e_dax.sql` — Views SQL (performance, campanhas, stock) e medidas DAX para Power BI.
- `data_powerbi/` — Ficheiros CSV estruturados (`Dim_Concessionario.csv`, `Dim_Modelo.csv`, `Fact_Vendas_ERP.csv`, `Fact_Objetivos_Mensais.csv`) prontos a importar no Power BI.

## Como Executar
```bash
pip install pandas openpyxl
python etl_vendas_erp.py
```
No **Power BI Desktop**: *Obter Dados > Texto/CSV* -> importar os 4 ficheiros da pasta `data_powerbi/`, ligar `Cod_Concessionario` e `Cod_Modelo` na vista de Modelo e criar as medidas DAX incluídas em `queries_sql_e_dax.sql`.

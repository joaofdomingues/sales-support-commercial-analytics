-- ============================================================================
-- QUERIES SQL & MEDIDAS DAX PARA POWER BI — ANÁLISE COMERCIAL & REDE DE VENDAS
-- Autor: João Domingues
-- ============================================================================

-- 1. View SQL: Performance Mensal por Concessionário, Cumprimento de Meta e Rappel
CREATE OR REPLACE VIEW vw_performance_concessionarios AS
SELECT
    o.Mes,
    c.Cod_Concessionario,
    c.Concessionario,
    c.Regiao,
    o.Objetivo_Unidades,
    COALESCE(SUM(v.Unidades_Vendidas), 0) AS Vendas_Realizadas,
    ROUND(COALESCE(SUM(v.Unidades_Vendidas), 0) * 100.0 / NULLIF(o.Objetivo_Unidades, 0), 2) AS Pct_Atingimento,
    ROUND(COALESCE(SUM(v.Unidades_Vendidas * v.PVP_Unitario_EUR * (1 - v.Desconto_Campanha_Pct)), 0), 2) AS Faturacao_Liquida_EUR,
    CASE
        WHEN COALESCE(SUM(v.Unidades_Vendidas), 0) * 1.0 / o.Objetivo_Unidades >= 1.10 THEN 'Ouro (3.5%)'
        WHEN COALESCE(SUM(v.Unidades_Vendidas), 0) * 1.0 / o.Objetivo_Unidades >= 1.00 THEN 'Prata (2.0%)'
        WHEN COALESCE(SUM(v.Unidades_Vendidas), 0) * 1.0 / o.Objetivo_Unidades >= 0.90 THEN 'Bronze (1.0%)'
        ELSE 'Sem Rappel (0%)'
    END AS Escalao_Rappel
FROM Fact_Objetivos_Mensais o
JOIN Dim_Concessionario c ON o.Cod_Concessionario = c.Cod_Concessionario
LEFT JOIN Fact_Vendas_ERP v
    ON v.Mes = o.Mes AND v.Cod_Concessionario = o.Cod_Concessionario
GROUP BY o.Mes, c.Cod_Concessionario, c.Concessionario, c.Regiao, o.Objetivo_Unidades;

-- 2. Query SQL: Eficiência de Campanhas Promocionais e Impacto na Margem
SELECT
    v.Campanha,
    COUNT(DISTINCT v.ID_Encomenda) AS Total_Encomendas,
    SUM(v.Unidades_Vendidas) AS Unidades_Vendidas,
    ROUND(SUM(v.Unidades_Vendidas * v.PVP_Unitario_EUR), 2) AS Faturacao_Bruta_EUR,
    ROUND(SUM(v.Unidades_Vendidas * v.PVP_Unitario_EUR * v.Desconto_Campanha_Pct), 2) AS Investimento_Desconto_EUR,
    ROUND(SUM(v.Unidades_Vendidas * v.PVP_Unitario_EUR * (1 - v.Desconto_Campanha_Pct)), 2) AS Faturacao_Liquida_EUR
FROM Fact_Vendas_ERP v
GROUP BY v.Campanha
ORDER BY Faturacao_Liquida_EUR DESC;

-- 3. Query SQL: Alerta de Ruptura de Stock & Cobertura de Motos de Demonstração
SELECT
    c.Concessionario,
    c.Regiao,
    m.Modelo,
    m.Segmento,
    v.Stock_Concessionario,
    v.Motos_Demonstracao,
    CASE
        WHEN v.Stock_Concessionario <= 2 THEN 'CRÍTICO - Repor Stock'
        WHEN v.Stock_Concessionario <= 4 THEN 'ATENÇÃO - Monitorizar'
        ELSE 'OK'
    END AS Estado_Stock
FROM Fact_Vendas_ERP v
JOIN Dim_Concessionario c ON v.Cod_Concessionario = c.Cod_Concessionario
JOIN Dim_Modelo m ON v.Cod_Modelo = m.Cod_Modelo
WHERE v.Mes = (SELECT MAX(Mes) FROM Fact_Vendas_ERP)
ORDER BY v.Stock_Concessionario ASC;

/* ============================================================================
   MEDIDAS DAX PRONTAS PARA POWER BI (Copiar para Tabela de Medidas)
   ============================================================================

   Total Unidades Vendidas = SUM(Fact_Vendas_ERP[Unidades_Vendidas])

   Total Objetivo Unidades = SUM(Fact_Objetivos_Mensais[Objetivo_Unidades])

   % Atingimento Meta = DIVIDE([Total Unidades Vendidas], [Total Objetivo Unidades], 0)

   Faturação Líquida (€) = SUM(Fact_Vendas_ERP[Faturacao_Liquida_EUR])

   Desconto Campanhas (€) =
       SUM(Fact_Vendas_ERP[Faturacao_Bruta_EUR]) - [Faturação Líquida (€)]

   Taxa Rappel Aplicável =
       VAR Atingimento = [% Atingimento Meta]
       RETURN
           SWITCH(
               TRUE(),
               Atingimento >= 1.10, 0.035,
               Atingimento >= 1.00, 0.020,
               Atingimento >= 0.90, 0.010,
               0
           )

   Rappel Apurado (€) = [Faturação Líquida (€)] * [Taxa Rappel Aplicável]
*/

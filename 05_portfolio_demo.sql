-- Databricks notebook source
CREATE SCHEMA IF NOT EXISTS workspace.inventory_portfolio_demo;

-- COMMAND ----------
CREATE OR REPLACE TABLE workspace.inventory_portfolio_demo.demo_inventory
USING DELTA AS
SELECT *
FROM VALUES
  ('DEMO-001', 'Demo Operations', 'Internal', array('Demo Portal', 'Demo Drive'), 'fixed_years', 'permanent'),
  ('DEMO-002', 'Demo Operations', 'Restricted', array('Demo Portal'), 'fixed_years', 'fixed_years'),
  ('DEMO-003', 'Demo Operations', 'Internal', array('Demo Drive'), 'no_copy', 'review'),
  ('DEMO-004', 'Demo Operations', 'Internal', array('Demo Portal', 'Demo Archive'), 'no_copy', 'fixed_years'),
  ('DEMO-005', 'Demo Finance', 'Restricted', array('Demo Archive'), 'fixed_years', 'fixed_years'),
  ('DEMO-006', 'Demo Finance', 'Restricted', array('Demo Archive', 'Demo Drive'), 'permanent', 'permanent'),
  ('DEMO-007', 'Demo Finance', 'Internal', array('Demo Portal'), 'review', 'fixed_years'),
  ('DEMO-008', 'Demo Finance', 'Internal', array('Demo Drive'), 'no_copy', 'review'),
  ('DEMO-009', 'Demo Support', 'Internal', array('Demo Portal', 'Demo Drive'), 'no_copy', 'fixed_years'),
  ('DEMO-010', 'Demo Support', 'Internal', array('Demo Portal'), 'no_copy', 'fixed_years'),
  ('DEMO-011', 'Demo Support', 'Restricted', array('Demo Archive'), 'fixed_years', 'review'),
  ('DEMO-012', 'Demo Support', 'Internal', array('Demo Drive'), 'review', 'fixed_years')
AS demo(item_id, division, classification, system_names, paper_policy, electronic_policy);

-- COMMAND ----------
CREATE OR REPLACE TABLE workspace.inventory_portfolio_demo.gold_inventory_by_division
USING DELTA AS
SELECT division, classification, COUNT(*) AS inventory_count
FROM workspace.inventory_portfolio_demo.demo_inventory
GROUP BY division, classification;

-- COMMAND ----------
CREATE OR REPLACE TABLE workspace.inventory_portfolio_demo.gold_inventory_by_system
USING DELTA AS
SELECT system_name, COUNT(*) AS inventory_count
FROM (
  SELECT EXPLODE(system_names) AS system_name
  FROM workspace.inventory_portfolio_demo.demo_inventory
) AS item_systems
GROUP BY system_name;

-- COMMAND ----------
CREATE OR REPLACE TABLE workspace.inventory_portfolio_demo.gold_retention_summary
USING DELTA AS
SELECT division, medium, policy_class, COUNT(*) AS retention_count
FROM (
  SELECT division, 'paper' AS medium, paper_policy AS policy_class
  FROM workspace.inventory_portfolio_demo.demo_inventory
  UNION ALL
  SELECT division, 'electronic' AS medium, electronic_policy AS policy_class
  FROM workspace.inventory_portfolio_demo.demo_inventory
) AS item_retention
GROUP BY division, medium, policy_class;

-- COMMAND ----------
SELECT 'division' AS summary, SUM(inventory_count) AS total, 12 AS expected
FROM workspace.inventory_portfolio_demo.gold_inventory_by_division
UNION ALL
SELECT 'system', SUM(inventory_count), 16
FROM workspace.inventory_portfolio_demo.gold_inventory_by_system
UNION ALL
SELECT 'retention', SUM(retention_count), 24
FROM workspace.inventory_portfolio_demo.gold_retention_summary;

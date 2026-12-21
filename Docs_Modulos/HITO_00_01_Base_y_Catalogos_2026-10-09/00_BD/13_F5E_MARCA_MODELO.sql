-- =============================================================================
-- 13_F5E_MARCA_MODELO.sql  (F5e, D-036)  ·  UNA SOLA VEZ por base
-- Qué agrega: la marca y el modelo de cada equipo en columnas separadas («Marca», «Modelo»), tanto en los ítems declarados
--   (CAF_Persona_Item) como en el catálogo de equipos conocidos (CAF_Equipo_Conocido). «Marca_Modelo» se conserva como el texto
--   unido (marca + modelo): es lo que se busca, se muestra y se imprime en los formatos G-FSCA-009 y G-FSCA-010.
-- Requisitos: script 11. Idempotente. Lo que ya estaba guardado queda con «Marca» y «Modelo» vacíos y su «Marca_Modelo» intacto.
-- =============================================================================
SET search_path TO "TRIANONSATELITAL_CAF_PRODD";

ALTER TABLE "CAF_Persona_Item"     ADD COLUMN IF NOT EXISTS "Marca"  VARCHAR(100);
ALTER TABLE "CAF_Persona_Item"     ADD COLUMN IF NOT EXISTS "Modelo" VARCHAR(150);
ALTER TABLE "CAF_Equipo_Conocido"  ADD COLUMN IF NOT EXISTS "Marca"  VARCHAR(100);
ALTER TABLE "CAF_Equipo_Conocido"  ADD COLUMN IF NOT EXISTS "Modelo" VARCHAR(150);

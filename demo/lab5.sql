SELECT COUNT(*) AS total_rows
FROM team_members;


-- 1. Размер таблицы и индексов
-- expect: rows
SELECT
    pg_size_pretty(pg_total_relation_size('team_members')) AS table_total,
    pg_size_pretty(pg_relation_size('team_members')) AS table_only,
    pg_size_pretty(pg_indexes_size('team_members')) AS indexes;


-- 2. Запрос-1 ДО индекса
-- expect: plan seq
BEGIN;
DROP INDEX IF EXISTS team_members_role_team_idx;
DROP INDEX IF EXISTS team_members_team_start_idx;
DROP INDEX IF EXISTS team_members_covering_idx;

EXPLAIN ANALYZE
SELECT *
FROM team_members
WHERE role_in_team = 6 AND team_id = 15;

ROLLBACK;


-- 3. Запрос-1 ПОСЛЕ индекса
-- expect: plan team_members_role_team_idx
EXPLAIN ANALYZE
SELECT *
FROM team_members
WHERE role_in_team = 6 AND team_id = 15;


-- ============================================================


-- 4. Запрос-2 ДО индекса
-- expect: plan seq
BEGIN;
DROP INDEX IF EXISTS team_members_team_start_idx;
DROP INDEX IF EXISTS team_members_role_team_idx;
DROP INDEX IF EXISTS team_members_covering_idx;

EXPLAIN ANALYZE
SELECT *
FROM team_members
WHERE team_id = 4 AND start_play >= '2020-01-01' AND start_play < '2020-02-01';

ROLLBACK;


-- 5. Запрос-2 ПОСЛЕ индекса
-- expect: plan team_members_team_start_idx
EXPLAIN ANALYZE
SELECT *
FROM team_members
WHERE team_id = 4 AND start_play >= '2020-01-01' AND start_play < '2020-02-01';


-- ============================================================


-- 6. Запрос-3 ДО индекса
-- expect: plan seq
BEGIN;
DROP INDEX IF EXISTS team_members_end_play_idx;

EXPLAIN ANALYZE
SELECT *
FROM team_members
WHERE end_play >= '2024-01-01' AND end_play < '2024-02-01';

ROLLBACK;


-- 7. Запрос-3 ПОСЛЕ индекса
-- expect: plan team_members_end_play_idx
EXPLAIN ANALYZE SELECT * FROM team_members WHERE end_play >= '2024-01-01' AND end_play < '2024-02-01';


-- ============================================================


-- 8. Индекс существует, но условие подходит почти для всех строк
-- expect: plan seq
EXPLAIN ANALYZE SELECT * FROM team_members WHERE end_play >= '2015-01-01';


-- 9. ПОИСК ПО СЕРЕДИНЕ СТРОКИ
-- expect: plan seq
EXPLAIN ANALYZE SELECT * FROM players WHERE nickname LIKE '%player%';


-- ============================================================


-- 10. * ЧАСТИЧНЫЙ ИНДЕКС
-- available_to_join_tournaments_idx
EXPLAIN ANALYZE
SELECT tournament_name FROM tournaments WHERE status = 'planned' AND tournament_name = 'Autumn Pro Series';


-- 11. * ФУНКЦИОНАЛЬНЫЙ ИНДЕКС
-- team_members_lower_name_idx
EXPLAIN ANALYZE
SELECT * FROM players WHERE lower(first_name) = 'dylan';

-- 12. * ПОКРЫВАЮЩИЙ ИНДЕКС И INDEX ONLY SCAN
-- expect: plan only
VACUUM (ANALYZE) team_members;

EXPLAIN ANALYZE
SELECT
    player_id,
    role_in_team,
    end_play
FROM team_members
WHERE team_id = 6 AND start_play >= '2020-01-01' AND start_play < '2020-02-01';

-- 13. ** Полнотекстовый поиск через LIKE (без GIN)
-- expect: plan seq
EXPLAIN ANALYZE
SELECT id, first_name, second_name, nickname
FROM players
WHERE (
    coalesce(first_name, '') || ' ' ||
    coalesce(second_name, '') || ' ' ||
    coalesce(nickname, '')
) ILIKE '%John%';

-- 14. ** Полнотекстовый поиск через GIN
-- expect: plan players_search_gin_idx
SET enable_seqscan = off;

EXPLAIN ANALYZE
SELECT id, first_name, second_name, nickname
FROM players
WHERE to_tsvector(
        'simple',
        coalesce(first_name, '') || ' ' ||
        coalesce(second_name, '') || ' ' ||
        coalesce(nickname, '')
      ) @@ plainto_tsquery('simple', 'John');

RESET enable_seqscan;

-- ============================================================


-- 15. РАЗМЕРЫ ВСЕХ ИНДЕКСОВ team_members
SELECT
    indexname,
    indexdef,
    pg_size_pretty(pg_relation_size(indexname::regclass)) AS index_size
FROM pg_indexes
WHERE tablename = 'team_members'
ORDER BY pg_relation_size(indexname::regclass) DESC;


-- 16. РАЗМЕРЫ ВСЕХ ТАБЛИЦ
SELECT
    relname AS table_name,
    pg_size_pretty(pg_relation_size(oid)) AS table_size,
    pg_size_pretty(pg_indexes_size(oid)) AS indexes_size,
    pg_size_pretty(pg_total_relation_size(oid)) AS total_size
FROM pg_class
WHERE relkind = 'r'
  AND relnamespace = 'public'::regnamespace
ORDER BY pg_total_relation_size(oid) DESC;

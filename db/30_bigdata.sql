SELECT setseed(0.5);                        -- одинаковые случайные данные
SET session_replication_role = replica;     -- отключаем триггеры на время заливки

INSERT INTO players (first_name, second_name, nickname)
SELECT
    (ARRAY['John','Mike','Luke','Adam','Sam','Lauren','Zackary','Kevin','George','Paul','Bob','Collin'])[1 + (g % 12)] || ' ' || g,
    (ARRAY['Smith','Black','Nolan','Dawson','Davidson','Brown','Nelson','Frost'])[1 + (g % 8)] || ' ' || g,
    'nickname' || g
FROM generate_series(1, 100000) AS g;

SET session_replication_role = DEFAULT;

SELECT COUNT(*) AS players_count
FROM players;
--VACUUM ANALYZE team_members;
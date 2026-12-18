SELECT setseed(0.5);                        -- одинаковые случайные данные
SET session_replication_role = replica;     -- отключаем триггеры на время заливки

INSERT INTO players (first_name, second_name, nickname)
SELECT
    (ARRAY[
         'John', 'Mike', 'Luke', 'Adam', 'Sam', 'Lauren',
     'Zackary', 'Kevin', 'George', 'Paul', 'Bob', 'Collin'
         ])[1 + (g % 12)] || ' ' || g,

    (ARRAY[
        'Smith', 'Black', 'Nolan', 'Dawson',
        'Davidson', 'Brown', 'Nelson', 'Frost'
    ])[1 + (g % 8)] || ' ' || g,

    'nickname' || g

FROM generate_series(1, 100000) AS g;


WITH
    team_list AS (
        SELECT
            id,
            ROW_NUMBER() OVER (ORDER BY id) AS rn
        FROM teams
    ),

    role_list AS (
        SELECT
            id,
            ROW_NUMBER() OVER (ORDER BY id) AS rn
        FROM roles
    ),

    team_role_counts AS (
        SELECT
            (SELECT COUNT(*) FROM teams) AS team_count,
            (SELECT COUNT(*) FROM roles) AS role_count
    ),

    players_to_assign AS (
        SELECT
            p.id,
            ROW_NUMBER() OVER (ORDER BY p.id) AS rn
        FROM players p
        WHERE p.nickname LIKE 'nickname%'
          AND NOT EXISTS (
            SELECT 1
            FROM team_members tm
            WHERE tm.player_id = p.id
        )
    )

INSERT INTO team_members (
    player_id,
    role_in_team,
    team_id,
    start_play,
    end_play
)

SELECT
    p.id,
    r.id,
    t.id,

    TIMESTAMPTZ '2015-01-01 00:00:00+00'
        + ((p.rn * 13) % 3000) * INTERVAL '1 day',

    TIMESTAMPTZ '2015-01-01 00:00:00+00'
        + ((p.rn * 13) % 3000) * INTERVAL '1 day'
        + INTERVAL '180 days'

FROM players_to_assign p
    CROSS JOIN team_role_counts c
    JOIN team_list t
ON t.rn = (((p.rn - 1) / c.role_count) % c.team_count) + 1
    JOIN role_list r
    ON r.rn = ((p.rn - 1) % c.role_count) + 1;


SET session_replication_role = DEFAULT;

SELECT COUNT(*) AS players_count
FROM players;
--VACUUM ANALYZE team_members;
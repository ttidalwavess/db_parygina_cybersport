-- 1. Индекс для поиска игроков по роли и команде
CREATE INDEX IF NOT EXISTS team_members_role_team_idx
ON team_members (role_in_team, team_id);

-- 2. Индекс для поиска игроков, которые были в команде за все время
CREATE INDEX IF NOT EXISTS team_members_team_start_idx
ON team_members (team_id, start_play);

-- 3. Индекс для поиска участвующих в турнире команд
CREATE INDEX IF NOT EXISTS participating_teams_in_contest_idx
ON participating_teams (contest_name);

-- 4. Индекс для поиска игроков команды по дате начала участия
-- CREATE INDEX IF NOT EXISTS all_players_in_team_idx
-- ON team_members (team_id);

-- 4. поиск игрока по дате окончания участия
CREATE INDEX IF NOT EXISTS team_members_end_play_idx
ON team_members (end_play);

-- 5. частичный индекс *: еще можно записаться на турнир
CREATE INDEX IF NOT EXISTS available_to_join_tournaments_idx
ON tournaments (tournament_name) WHERE status = 'planned';

-- 6. функциональный индекс *: поиск по lower(name)
CREATE INDEX IF NOT EXISTS team_members_lower_name_idx
ON players (lower(first_name));

-- 7. покрывающий индекс для Index Only Scan *
CREATE INDEX IF NOT EXISTS team_members_covering_idx
ON team_members (team_id, start_play) INCLUDE (player_id, role_in_team, end_play);


CREATE INDEX IF NOT EXISTS players_search_gin_idx
ON players
USING GIN (
    to_tsvector(
        'simple',
        coalesce(first_name, '') || ' ' ||
        coalesce(second_name, '') || ' ' ||
        coalesce(nickname, '')
    )
);

-- ANALYZE team_members;

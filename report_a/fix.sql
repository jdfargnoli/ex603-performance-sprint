-- Report A: fix (precomputed summary for execution time)
-- Database: ex603_data
-- Run as a plain script (NOT inside BEGIN/COMMIT).

-- Why: with idx_plays_user_played the query already does an Index-Only Scan
-- and the planner already aggregates before the join. The remaining cost is
-- counting ~10,000 index entries on every run. Precomputing the counts
-- removes that work: the query reads at most ~27 rows.

-- 1. Summary: one row per user, per song, per year.
DROP MATERIALIZED VIEW IF EXISTS user_song_year_counts;

CREATE MATERIALIZED VIEW user_song_year_counts AS
SELECT user_id,
       track_id,
       date_trunc('year', played_at) AS year_start,
       COUNT(*)                      AS play_count
FROM   plays
GROUP  BY user_id, track_id, date_trunc('year', played_at);

-- 2. Unique index: required for REFRESH ... CONCURRENTLY.
CREATE UNIQUE INDEX user_song_year_counts_pk
    ON user_song_year_counts (user_id, year_start, track_id);

-- 3. Index in the report's exact order: the top 20 are read directly,
--    already sorted, with no Sort node.
CREATE INDEX user_song_year_counts_top
    ON user_song_year_counts (user_id, year_start, play_count DESC, track_id);

VACUUM ANALYZE user_song_year_counts;

-- 4. Rewritten report query against the summary.
EXPLAIN (ANALYZE, BUFFERS)
SELECT s.song_id,
       s.title,
       c.play_count
FROM   user_song_year_counts c
JOIN   songs s ON s.song_id = c.track_id
WHERE  c.user_id    = 1
  AND  c.year_start = '2025-01-01'
ORDER  BY c.play_count DESC, c.track_id ASC
LIMIT  20;

-- 5. Keep the summary current (run on a schedule, e.g. nightly):
-- REFRESH MATERIALIZED VIEW CONCURRENTLY user_song_year_counts;
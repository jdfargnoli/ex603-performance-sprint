-- Report C (bonus): fix (CREATE INDEX or query rewrite)
-- Database: ex603_data

DEALLOCATE ALL;

PREPARE recent_plays(int) AS
SELECT p.played_at, s.title
FROM   plays p
JOIN   songs s ON s.song_id = p.track_id
WHERE  p.user_id = $1
ORDER  BY p.played_at DESC
LIMIT  50;
RESET plan_cache_mode;   -- add at the end: restores the default for the session
EXPLAIN (ANALYZE, BUFFERS) EXECUTE recent_plays(1);

SET plan_cache_mode = force_generic_plan;
EXPLAIN (ANALYZE, BUFFERS) EXECUTE recent_plays(1);
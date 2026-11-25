-- Report C: experiment (fetch 50 plays first, then join songs once)
-- Database: ex603_data
--
-- Current plan: 0.122 ms, 25 buffers. 4 buffers are the plays index;
-- 21 are 20 separate index lookups into songs (27 rows, 1 page).
-- Idea: take the 50 newest plays from the index, then join the tiny songs
-- table once (Seq Scan of 1 page + small hash) instead of 20 lookups.

-- A. Baseline (current query), for comparison in the same session
EXPLAIN (ANALYZE, BUFFERS)
SELECT p.played_at, s.title
FROM   plays p
JOIN   songs s ON s.song_id = p.track_id
WHERE  p.user_id = 1
ORDER  BY p.played_at DESC
LIMIT  50;

-- B. Rewrite: limit first, join once
EXPLAIN (ANALYZE, BUFFERS)
WITH recent AS MATERIALIZED (
    SELECT played_at, track_id
    FROM   plays
    WHERE  user_id = 1
    ORDER  BY played_at DESC
    LIMIT  50
)
SELECT r.played_at, s.title
FROM   recent r
JOIN   songs s ON s.song_id = r.track_id
ORDER  BY r.played_at DESC;

-- C. Fair timing: run each version 3+ times; TIMING OFF removes per-node
--    instrumentation overhead, which is large relative to a 0.1 ms query.
EXPLAIN (ANALYZE, BUFFERS, TIMING OFF)
WITH recent AS MATERIALIZED (
    SELECT played_at, track_id
    FROM   plays
    WHERE  user_id = 1
    ORDER  BY played_at DESC
    LIMIT  50
)
SELECT r.played_at, s.title
FROM   recent r
JOIN   songs s ON s.song_id = r.track_id
ORDER  BY r.played_at DESC;
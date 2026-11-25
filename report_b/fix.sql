-- Report B: fix (CREATE INDEX or query rewrite)
-- Database: ex603_data


-- 1. Covering index: lets the query read only the index (Index-Only Scan)
--    instead of ~21,900 scattered table pages.
CREATE INDEX IF NOT EXISTS idx_plays_month_cover
    ON plays (played_at) INCLUDE (user_id, play_duration_seconds);

-- 2. Refresh the visibility map (so the heap can be skipped) and statistics.
VACUUM ANALYZE plays;

-- 3. Optimized query with plan output.
--    Remove the EXPLAIN line to return just the results.
EXPLAIN (ANALYZE, BUFFERS)
WITH top_listeners AS (
    SELECT user_id,
           SUM(play_duration_seconds) AS total_secs
    FROM   plays
    WHERE  played_at >= '2025-12-01'          -- SARGable half-open range
      AND  played_at <  '2026-01-01'
    GROUP  BY user_id
    ORDER  BY total_secs DESC NULLS LAST, user_id
    LIMIT  20                                 -- rank before joining
)
SELECT a.account_id,
       a.name,
       ROUND(t.total_secs / 60.0, 1) AS minutes
FROM   top_listeners t
JOIN   accounts a ON a.account_id = t.user_id
ORDER  BY t.total_secs DESC NULLS LAST, a.account_id;
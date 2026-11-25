-- Report B: fix (CREATE INDEX or query rewrite)
-- Database: ex603_data

-- Run as a plain script (NOT inside BEGIN/COMMIT): VACUUM cannot run
-- inside a transaction block.

-- Idea 1: Covering index led by played_at (the filter column), carrying
--   user_id and play_duration_seconds so the query never reads the
--   scattered table pages (~21,900 of them in the before plan).
CREATE INDEX IF NOT EXISTS idx_plays_month_cover
    ON plays (played_at) INCLUDE (user_id, play_duration_seconds);

-- Idea 2: Update the visibility map (true Index-Only Scan, Heap Fetches ~ 0)
--   and refresh planner statistics.
VACUUM ANALYZE plays;

-- Idea 3: SARGable predicate + aggregate before joining.
--   * DATE(played_at) BETWEEN ... hid the index and wrecked row estimates;
--     a half-open range on the bare column uses the index.
--   * Sum per user from plays alone, keep the top 20, then join accounts
--     for just those 20 names.
EXPLAIN (ANALYZE, BUFFERS)
WITH top_listeners AS (
    SELECT user_id,
           SUM(play_duration_seconds) AS total_secs
    FROM   plays
    WHERE  played_at >= '2025-12-01'
      AND  played_at <  '2026-01-01'
    GROUP  BY user_id
    ORDER  BY total_secs DESC NULLS LAST, user_id ASC
    LIMIT  20
)
SELECT a.account_id,
       a.name,
       ROUND(t.total_secs / 60.0, 1) AS minutes
FROM   top_listeners t
JOIN   accounts a ON a.account_id = t.user_id
ORDER  BY t.total_secs DESC NULLS LAST, a.account_id ASC;
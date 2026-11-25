# EX 603 · Unit 7 Performance Sprint

Database: `ex603_data` (PostgreSQL)

## Team
- Joseph D. Fargnoli
- (teammate)
- (teammate)

1) The fixed queries for Reports A and B (and C, if you did the bonus).
- Provided

2) Before and after EXPLAIN (ANALYZE, BUFFERS) output for each query, from your own database. Show the plans as evidence; do not just say “faster.” Do not copy a teammate’s output.
- Provided

3) indexes.sql: every CREATE INDEX you are keeping, with no overlapping indexes and one line of reasoning each.

4) Your schema recommendation, in your own words (four to six sentences).

5) A README with your name and your teammates’ names.

For Report A the code shows one listener's 20 most-played songs for 2025
It returns user 1's 20 most-played songs in 2025, with each song's ID, title and play count.
FROM plays p JOIN songs s ON s.song_id = p.track_id pairs each play with the song played, so the title is available.
WHERE p.user_id = 1 AND played_at >= '2025-01-01' AND played_at < '2026-01-01' keeps only user 1's plays during calendar year 2025. The half-open range includes every timestamp on December 31 without spilling into 2026.
GROUP BY s.song_id, s.title collapses the plays into one row per song, and COUNT(*) counts the plays in each group.
ORDER BY play_count DESC, s.song_id ASC puts the most-played songs first. The song_id tiebreaker makes the order deterministic when two songs have the same count.
LIMIT 20 returns only the top 20.

Ideas for improving speed

1) Composite covering index. Index plays on (user_id, played_at) and include track_id. PostgreSQL then reads only user 1's 2025 entries, from the index alone, instead of scanning the table. This is the largest single gain, and it's the step you've already taken.
2) Keep the visibility map current. Run VACUUM after large changes so the index-only scan doesn't have to check the table (Heap Fetches near 0).
3) Aggregate before joining. Count plays per track_id in plays alone, keep the top 20, and only then join songs for titles. The join covers 20 rows instead of every play.
# EX 603 · Unit 7 Performance Sprint

Database: `ex603_data` (PostgreSQL)

## Team
- Joseph D. Fargnoli

1) The fixed queries for Reports A and B (and C, if you did the bonus).
- Provided

2) Before and after EXPLAIN (ANALYZE, BUFFERS) output for each query, from your own database. Show the plans as evidence; do not just say “faster.” Do not copy a teammate’s output.
- Provided

3) indexes.sql: every CREATE INDEX you are keeping, with no overlapping indexes and one line of reasoning each.

4) Your schema recommendation, in your own words (four to six sentences).

5) A README with your name and your teammates’ names.

----------------------------------------

Schema Recommendation and Summary of changes for Report A

The original query counted user 1's 2025 plays from the plays table every time it ran. The revised script moves that counting into a materialized view, user_song_year_counts, which stores one precomputed row per user, song and year with its play count. Two indexes support the view: a unique index on (user_id, year_start, track_id), required for non-blocking refreshes, and an index matching the report's sort order, (user_id, year_start, play_count DESC, track_id). The report query now reads from the view instead of plays.

How this improves execution time

In the original, even with the covering index, PostgreSQL scanned about 10,040 index entries and grouped them into 27 songs on every run, which took most of the 4.5 ms. The rewritten query reads at most 27 precomputed rows, already in play_count DESC order from the index, so it needs no counting and no Sort node. It simply takes the first 20 rows and looks up their titles. Execution time should fall from milliseconds to hundredths of a millisecond; confirm the exact figure from your EXPLAIN output.

The trade-off is freshness: the counts are only as current as the last REFRESH MATERIALIZED VIEW CONCURRENTLY, so new plays appear after the next scheduled refresh.

----------------------------------------

Schema Recommendation and for Report B

The original query wrapped the indexed column in a function, DATE(p.played_at), so PostgreSQL could not use an index on played_at. The fix makes three changes:

SARGable filter. DATE(played_at) BETWEEN … became the half-open range played_at >= '2025-12-01' AND played_at < '2026-01-01'.
Covering index plus VACUUM. A new index on (played_at) INCLUDE (user_id, play_duration_seconds) holds every column the query reads from plays, and VACUUM ANALYZE updates the visibility map so the index-only scan can skip the table.
Aggregate before joining. Minutes are summed per user from plays alone, the top 20 are kept, and only those 20 are joined to accounts.

How this improves execution time

In your before plan, PostgreSQL ran a parallel Seq Scan over the entire plays table, about 22,000 pages and 3 million rows, computing DATE() on each row and discarding 96% of them. It also underestimated the matching rows by about 8 times, which weakens later planning choices. That took about 463 ms.

After the fix, PostgreSQL reads only December's entries from the compact index, about 123,000 entries, without touching the scattered table pages. It sums them per listener and joins just 20 account rows. Its row estimates are also accurate now. Page reads should fall from tens of thousands to a few hundred, with execution time dropping accordingly; confirm the exact figures from your after-plan's Buffers and Execution Time lines.

----------------------------------------

Schema Recommendation and for Report C

The script compares the original query (A) with a rewrite (B). The rewrite first takes user 1's 50 newest plays from the index in a MATERIALIZED CTE, then joins the 27-row songs table once rather than looking up titles one play at a time. Version C runs the rewrite with TIMING OFF so that timing overhead doesn't distort such a short query.

How this affects execution time

Most of this query's improvement came earlier, from the composite index (user_id, played_at) INCLUDE (track_id). With it, PostgreSQL reads user 1's plays backward from the index, already newest first, and stops after 50 entries. There's no Sort node and no table access, and that is why the baseline is only 0.122 ms and 25 buffers.

The rewrite targets the one remaining cost. In the baseline, 21 of the 25 buffers come from 20 separate index lookups into songs. Joining the 50 plays to songs in a single step, likely a one-page Seq Scan plus a small hash, should cut buffers to about 5. Any change in execution time will be in hundredths of a millisecond, which is close to normal run-to-run variation at this scale.

I haven't seen the output of versions B and C, so I can't say whether the rewrite actually improved the time. For your report, compare the Buffers and Execution Time lines from A and B across several runs. If B uses fewer buffers but times are about equal, the accurate conclusion is that the rewrite reduced I/O and the query was already near its fastest after indexing.
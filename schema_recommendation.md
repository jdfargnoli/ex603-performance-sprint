# Schema Recommendation

I would recommend a combination of approaches - option 3 hybrid. There will be more data written to the plays table (the code for the region of each play) plus any indexes on the new column. A separate table to hold all the regions, with code, name and parent region, plus adding a region_code field to all records in the plays table. All fairly simple, but it means we don't have to join all plays back to the listeners table to find out the region of each play. I am happy with the extra storage and processing required to maintain the index, as it should help speed up the query by allowing us to filter directly on region_code. Given that there can be a very large number of records (one per play), this could be quite substantial. On the other hand, the plays table will grow considerably, as will the associated indexes. After fixing Report A, we found that re-writing the query and creating one or more indexes may or may not lead to improved performance. We would probably want to join to the regions table at least once to get the human-readable name. So we think there are good reasons to continue using the current combination of strategies. It's possible an index can make no difference to the amount of work the database has to do. We would want to use EXPLAIN (ANALYZE, BUFFERS) to look at the execution plan and see the number of rows and pages read and written. As more data becomes available, we want to be able to hold reasonable amounts of information at the regional level.

Reasoning behind the hybrid choice

Write volume - Every play creates another row, so the extra region value and index maintenance add recurring work. The trade-off is that the value is small and avoids repeatedly looking up the listener's region.

Join cost - The report can filter directly on plays.region_code. It does not need to join every play to listeners to discover the region. A small lookup join to regions can still provide the region name.

Index size - The index grows with the number of plays, not just the number of regions. It consumes disk space and adds insert overhead, but can reduce the amount of table data PostgreSQL needs to examine.

Report A lesson - Use measured execution plans, buffer statistics, actual versus estimated row counts, and repeatable tests to identify the real bottleneck. SQL rewrite or an index does not automatically improve performance.

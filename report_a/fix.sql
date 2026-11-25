-- Report A: fix (CREATE INDEX or query rewrite)
-- Database: ex603_data


CREATE INDEX IF NOT EXISTS idx_plays_user_played
    ON plays (user_id, played_at) INCLUDE (track_id);
ANALYZE plays;

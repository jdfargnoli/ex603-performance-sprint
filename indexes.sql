-- Every index we are keeping (database: ex603_data)

-- Starting point for the sprint
CREATE INDEX IF NOT EXISTS idx_plays_played_at ON plays (played_at);
-- Report A: one listener's plays in a date range
CREATE INDEX IF NOT EXISTS idx_plays_user_played
    ON plays (user_id, played_at) INCLUDE (track_id);

-- Every index we are keeping (database: ex603_data)

-- Starting point for the sprint
CREATE INDEX IF NOT EXISTS idx_plays_played_at ON plays (played_at);

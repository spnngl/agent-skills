ALTER TABLE accounts ADD COLUMN bytes_sent INTEGER NOT NULL DEFAULT 0;

-- Either one address, or every address of a domain.
-- AUTOINCREMENT: the ids are sent to the mail provider, and must never be used again.
CREATE TABLE suppressions (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    address TEXT UNIQUE,
    domain TEXT UNIQUE,
    CHECK ((address IS NULL) <> (domain IS NULL))
) STRICT;

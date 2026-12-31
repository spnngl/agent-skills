CREATE TABLE accounts (
    id INTEGER PRIMARY KEY NOT NULL,
    name TEXT NOT NULL
) STRICT;

CREATE TABLE messages (
    id INTEGER PRIMARY KEY NOT NULL,
    account_id INTEGER NOT NULL REFERENCES accounts (id),
    recipient TEXT NOT NULL,
    state TEXT NOT NULL DEFAULT 'queued' CHECK (state IN ('queued', 'sending', 'sent')),
    created_at TEXT NOT NULL
) STRICT;
CREATE INDEX messages_account ON messages (account_id);
CREATE INDEX messages_created_at ON messages (created_at, id);
CREATE INDEX messages_queued ON messages (id) WHERE state = 'queued';

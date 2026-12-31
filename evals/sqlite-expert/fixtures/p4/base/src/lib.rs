//! The mail queue, in SQLite. The web server and each sender open their own connection.

pub mod schema;

use std::error::Error;

use diesel::connection::SimpleConnection;
use diesel::prelude::*;
use diesel_migrations::{EmbeddedMigrations, MigrationHarness, embed_migrations};
use libsqlite3_sys as _;

use schema::messages;

const MIGRATIONS: EmbeddedMigrations = embed_migrations!();

#[derive(Clone, Debug, PartialEq, Queryable, Selectable)]
pub struct Message {
    pub id: i64,
    pub recipient: String,
    pub created_at: String,
}

/// Opens a connection for one thread.
pub fn connect(path: &str) -> Result<SqliteConnection, Box<dyn Error + Send + Sync>> {
    let mut connection = SqliteConnection::establish(path)?;
    connection.batch_execute(
        "PRAGMA busy_timeout = 5000;
         PRAGMA journal_mode = WAL;
         PRAGMA foreign_keys = ON;",
    )?;
    connection.run_pending_migrations(MIGRATIONS)?;
    Ok(connection)
}

/// Queues a message.
pub fn queue(connection: &mut SqliteConnection, account: i64, recipient: &str, now: &str) -> QueryResult<i64> {
    diesel::insert_into(messages::table)
        .values((messages::account_id.eq(account), messages::recipient.eq(recipient), messages::created_at.eq(now)))
        .returning(messages::id)
        .get_result(connection)
}

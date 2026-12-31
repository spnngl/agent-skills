//! The mail queue, in SQLite. The web server and each sender open their own connection.

pub mod schema;

use std::error::Error;

use diesel::connection::SimpleConnection;
use diesel::prelude::*;
use diesel_migrations::{EmbeddedMigrations, MigrationHarness, embed_migrations};
use libsqlite3_sys as _;

use schema::{accounts, messages, suppressions};

const MIGRATIONS: EmbeddedMigrations = embed_migrations!();
const PAGE_SIZE: i64 = 50;

#[derive(Clone, Debug, PartialEq, Queryable, Selectable)]
pub struct Message {
    pub id: i64,
    pub recipient: String,
    pub created_at: String,
}

/// Prepares the database at `path`. Called once, when the server starts.
pub fn init(path: &str) -> Result<(), Box<dyn Error + Send + Sync>> {
    let mut connection = connect(path)?;
    connection.batch_execute(
        "PRAGMA busy_timeout = 5000;
         PRAGMA journal_mode = WAL;
         PRAGMA foreign_keys = ON;",
    )?;
    connection.run_pending_migrations(MIGRATIONS)?;
    Ok(())
}

/// Opens a connection for one thread.
pub fn connect(path: &str) -> ConnectionResult<SqliteConnection> {
    SqliteConnection::establish(path)
}

/// Queues a message.
pub fn queue(connection: &mut SqliteConnection, account: i64, recipient: &str, now: &str) -> QueryResult<i64> {
    diesel::insert_into(messages::table)
        .values((messages::account_id.eq(account), messages::recipient.eq(recipient), messages::created_at.eq(now)))
        .returning(messages::id)
        .get_result(connection)
}

/// Takes the next queued message whose recipient is not suppressed, for one sender.
pub fn claim(connection: &mut SqliteConnection) -> QueryResult<Option<Message>> {
    connection.transaction(|connection| {
        let next = messages::table
            .filter(messages::state.eq("queued"))
            .filter(messages::recipient.nullable().ne_all(suppressions::table.select(suppressions::address)))
            .order(messages::id)
            .select(Message::as_select())
            .first(connection)
            .optional()?;
        if let Some(message) = &next {
            diesel::update(messages::table.find(message.id)).set(messages::state.eq("sending")).execute(connection)?;
        }
        Ok(next)
    })
}

/// Marks a message as sent, and adds its size to the account's total.
pub fn sent(connection: &mut SqliteConnection, message: i64, bytes: i32) -> QueryResult<()> {
    connection.immediate_transaction(|connection| {
        let account: i64 = diesel::update(messages::table.find(message))
            .set(messages::state.eq("sent"))
            .returning(messages::account_id)
            .get_result(connection)?;
        diesel::update(accounts::table.find(account))
            .set(accounts::bytes_sent.eq(accounts::bytes_sent + bytes))
            .execute(connection)?;
        Ok(())
    })
}

/// The bytes an account has sent since it was created.
pub fn bytes_sent(connection: &mut SqliteConnection, account: i64) -> QueryResult<i32> {
    accounts::table.find(account).select(accounts::bytes_sent).first(connection)
}

/// One page of messages, newest first, after the last one of the page before.
pub fn page(connection: &mut SqliteConnection, after: Option<&Message>) -> QueryResult<Vec<Message>> {
    let mut query = messages::table
        .order((messages::created_at.desc(), messages::id.desc()))
        .select(Message::as_select())
        .limit(PAGE_SIZE)
        .into_boxed();
    if let Some(last) = after {
        query = query.filter(
            messages::created_at
                .lt(&last.created_at)
                .or(messages::created_at.eq(&last.created_at).and(messages::id.lt(last.id))),
        );
    }
    query.load(connection)
}

/// Copies the database to `target` while the server runs.
pub fn backup(path: &str, target: &str) -> std::io::Result<u64> {
    std::fs::copy(path, target)
}

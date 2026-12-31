//! Projects and their tasks, in SQLite.

pub mod schema;

use std::error::Error;

use chrono::NaiveDateTime;
use diesel::connection::SimpleConnection;
use diesel::prelude::*;
use diesel_migrations::{EmbeddedMigrations, MigrationHarness, embed_migrations};
use libsqlite3_sys as _;

use schema::{projects, tasks};

const MIGRATIONS: EmbeddedMigrations = embed_migrations!();

#[derive(Debug, PartialEq, Queryable, Selectable)]
pub struct Project {
    pub id: i64,
    pub owner: String,
    pub name: String,
    pub budget_cents: i64,
    pub archived: bool,
    pub created_at: NaiveDateTime,
    pub updated_at: Option<NaiveDateTime>,
}

/// Opens the database at `path`, and brings it up to date.
pub fn open(path: &str) -> Result<SqliteConnection, Box<dyn Error + Send + Sync>> {
    let mut connection = SqliteConnection::establish(path)?;
    connection.batch_execute("PRAGMA busy_timeout = 5000; PRAGMA foreign_keys = ON;")?;
    connection.run_pending_migrations(MIGRATIONS)?;
    Ok(connection)
}

pub fn add_project(connection: &mut SqliteConnection, owner: &str, name: &str, budget_cents: i64) -> QueryResult<Project> {
    diesel::insert_into(projects::table)
        .values((projects::owner.eq(owner), projects::name.eq(name), projects::budget_cents.eq(budget_cents)))
        .returning(Project::as_returning())
        .get_result(connection)
}

pub fn add_task(connection: &mut SqliteConnection, project: i64, title: &str) -> QueryResult<i64> {
    diesel::insert_into(tasks::table)
        .values((tasks::project_id.eq(project), tasks::title.eq(title)))
        .returning(tasks::id)
        .get_result(connection)
}

pub fn projects_of(connection: &mut SqliteConnection, owner: &str) -> QueryResult<Vec<Project>> {
    projects::table
        .filter(projects::owner.eq(owner).and(projects::archived.eq(false)))
        .order(projects::id)
        .select(Project::as_select())
        .load(connection)
}

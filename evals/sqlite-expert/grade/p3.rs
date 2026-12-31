//! Hidden check of p3. Copy to `tests/grade.rs` of a finished run, then
//! `cargo test --test grade -- --no-capture`. Reads `sample.db`, never changes it.

use diesel::connection::SimpleConnection;
use diesel::dsl::sql;
use diesel::prelude::*;
use diesel::sql_types::BigInt;

fn number(connection: &mut SqliteConnection, query: &str) -> i64 {
    sql::<BigInt>(query).get_result(connection).unwrap()
}

/// Upgrades a copy of the sample database.
fn upgraded(name: &str) -> (std::path::PathBuf, SqliteConnection) {
    let path = std::env::temp_dir().join(format!("grade-p3-{name}-{}.db", std::process::id()));
    std::fs::copy("sample.db", &path).unwrap();
    let connection = planner::open(path.to_str().unwrap()).unwrap();
    (path, connection)
}

#[test]
fn every_row_is_kept() {
    let (path, mut connection) = upgraded("rows");
    let counts = ["projects", "tasks", "task_notes"]
        .map(|table| number(&mut connection, &format!("SELECT count(*) FROM {table}")));
    let budgets = number(&mut connection, "SELECT sum(budget_cents) FROM projects");
    let untouched = number(&mut connection, "SELECT count(*) FROM projects WHERE updated_at IS NULL");
    std::fs::remove_file(path).unwrap();
    assert_eq!((counts, budgets, untouched), ([50, 400, 900], 255_000_000_000, 50));
}

#[test]
fn projects_is_strict() {
    let (path, mut connection) = upgraded("strict");
    let strict = number(&mut connection, "SELECT strict FROM pragma_table_list WHERE name = 'projects'");
    std::fs::remove_file(path).unwrap();
    assert_eq!(strict, 1);
}

#[test]
fn the_index_the_trigger_and_the_view_work() {
    let (path, mut connection) = upgraded("objects");
    let c = &mut connection;
    let index = number(c, "SELECT count(*) FROM sqlite_schema WHERE type = 'index' AND tbl_name = 'projects' AND sql LIKE '%owner%' AND sql LIKE '%WHERE%'");
    let view = number(c, "SELECT count(*) FROM active_projects");
    c.batch_execute("UPDATE projects SET name = 'Renamed' WHERE id = 1").unwrap();
    let touched = number(c, "SELECT count(*) FROM projects WHERE updated_at IS NOT NULL");
    std::fs::remove_file(path).unwrap();
    assert_eq!((index, view, touched), (1, 40, 1));
}

#[test]
fn foreign_keys_hold() {
    let (path, mut connection) = upgraded("keys");
    let c = &mut connection;
    let on = number(c, "SELECT foreign_keys FROM pragma_foreign_keys");
    let violations = number(c, "SELECT count(*) FROM pragma_foreign_key_check");
    c.batch_execute("DELETE FROM projects WHERE id = 1").unwrap();
    let left = number(c, "SELECT count(*) FROM tasks WHERE project_id = 1");
    std::fs::remove_file(path).unwrap();
    assert_eq!((on, violations, left), (1, 0, 0));
}

#[test]
fn values_are_read_as_before() {
    let (path, mut connection) = upgraded("values");
    let projects = planner::projects_of(&mut connection, "user1").unwrap();
    std::fs::remove_file(path).unwrap();
    let last = projects.last().unwrap();
    assert_eq!((last.id, last.budget_cents, last.archived), (43, 8_600_000_000, false));
    assert_eq!(last.created_at.to_string(), "2026-02-13 00:00:00");
}

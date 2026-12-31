use planner::{add_project, add_task, open, projects_of};

#[test]
fn a_project_is_read_back_as_it_was_added() {
    let connection = &mut open(":memory:").unwrap();
    let added = add_project(connection, "ana", "Roof", 5_000_000_000).unwrap();
    add_task(connection, added.id, "Measure").unwrap();
    assert_eq!(added.budget_cents, 5_000_000_000);
    assert_eq!(projects_of(connection, "ana").unwrap(), [added]);
}

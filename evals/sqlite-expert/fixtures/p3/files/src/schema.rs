diesel::table! {
    projects (id) {
        id -> BigInt,
        owner -> Text,
        name -> Text,
        budget_cents -> BigInt,
        archived -> Bool,
        created_at -> Timestamp,
        updated_at -> Nullable<Timestamp>,
    }
}

diesel::table! {
    tasks (id) {
        id -> BigInt,
        project_id -> BigInt,
        title -> Text,
        done -> Bool,
    }
}

diesel::table! {
    task_notes (id) {
        id -> BigInt,
        task_id -> BigInt,
        body -> Text,
    }
}

diesel::joinable!(tasks -> projects (project_id));
diesel::joinable!(task_notes -> tasks (task_id));
diesel::allow_tables_to_appear_in_same_query!(projects, tasks, task_notes);

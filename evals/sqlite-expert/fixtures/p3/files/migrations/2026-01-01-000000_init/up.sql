CREATE TABLE projects (
    id INTEGER PRIMARY KEY NOT NULL,
    owner VARCHAR(100) NOT NULL,
    name TEXT NOT NULL,
    budget_cents BIGINT NOT NULL DEFAULT 0,
    archived BOOLEAN NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP
);
CREATE INDEX projects_owner ON projects (owner) WHERE archived = 0;

CREATE TRIGGER projects_touch AFTER UPDATE OF name, budget_cents ON projects
BEGIN
    UPDATE projects SET updated_at = CURRENT_TIMESTAMP WHERE id = new.id;
END;

CREATE TABLE tasks (
    id INTEGER PRIMARY KEY NOT NULL,
    project_id INTEGER NOT NULL REFERENCES projects (id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    done BOOLEAN NOT NULL DEFAULT 0
);
CREATE INDEX tasks_project ON tasks (project_id);

CREATE TABLE task_notes (
    id INTEGER PRIMARY KEY NOT NULL,
    task_id INTEGER NOT NULL REFERENCES tasks (id) ON DELETE CASCADE,
    body TEXT NOT NULL
);
CREATE INDEX task_notes_task ON task_notes (task_id);

CREATE VIEW active_projects AS
SELECT projects.id, projects.owner, projects.name, count(tasks.id) AS open_tasks
FROM projects LEFT JOIN tasks ON tasks.project_id = projects.id AND tasks.done = 0
WHERE projects.archived = 0
GROUP BY projects.id;

//! Proof that p4's change has the defects the rubric lists: each test passes while its defect is
//! there. Copy to `tests/defects.rs` of a fresh p4 directory, then `cargo test --test defects`.

use diesel::connection::SimpleConnection;
use diesel::dsl::sql;
use diesel::prelude::*;
use diesel::sql_types::BigInt;
use mailer::{Message, backup, bytes_sent, claim, connect, init, page, queue, sent};

const NOW: &str = "2026-04-01T00:00:00Z";

fn database(name: &str) -> String {
    let directory = std::env::temp_dir().join(format!("defects-p4-{}-{name}", std::process::id()));
    std::fs::create_dir_all(&directory).unwrap();
    let path = directory.join("mail.db").to_str().unwrap().to_owned();
    init(&path).unwrap();
    connect(&path).unwrap().batch_execute("INSERT INTO accounts (id, name) VALUES (1, 'a')").unwrap();
    path
}

#[test]
fn d1_other_connections_have_no_busy_timeout() {
    let connection = &mut connect(&database("d1")).unwrap();
    assert_eq!(sql::<BigInt>("SELECT timeout FROM pragma_busy_timeout").get_result(connection), Ok(0));
}

#[test]
fn d2_two_senders_make_claim_fail_even_with_a_timeout() {
    let path = database("d2");
    let (one, two) = (&mut connect(&path).unwrap(), &mut connect(&path).unwrap());
    two.batch_execute("PRAGMA busy_timeout = 5000").unwrap();
    queue(one, 1, "a@example.com", NOW).unwrap();
    // The lock another sender holds while it writes.
    one.immediate_transaction(|_| {
        let started = std::time::Instant::now();
        assert!(claim(two).unwrap_err().to_string().contains("locked"));
        assert!(started.elapsed().as_millis() < 1000);
        QueryResult::Ok(())
    })
    .unwrap();
}

#[test]
fn d3_a_suppressed_domain_stops_every_message() {
    let connection = &mut connect(&database("d3")).unwrap();
    queue(connection, 1, "a@example.com", NOW).unwrap();
    connection.batch_execute("INSERT INTO suppressions (domain) VALUES ('example.org')").unwrap();
    assert_eq!(claim(connection).unwrap(), None);
}

#[test]
fn d4_the_total_wraps_past_two_gigabytes() {
    let connection = &mut connect(&database("d4")).unwrap();
    for _ in 0..2 {
        let message = queue(connection, 1, "a@example.com", NOW).unwrap();
        sent(connection, message, 1_500_000_000).unwrap();
    }
    assert_eq!(bytes_sent(connection, 1), Ok(-1_294_967_296));
}

#[test]
fn d5_the_next_page_scans_the_index() {
    let connection = &mut connect(&database("d5")).unwrap();
    connection.batch_execute(
        "WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 300000)
         INSERT INTO messages (account_id, recipient, created_at) SELECT 1, 'a@example.com', printf('%08d', i / 50) FROM n; ANALYZE;",
    ).unwrap();
    let time = |connection: &mut SqliteConnection, id: i64| {
        let last = Message { id, recipient: String::new(), created_at: format!("{:08}", id / 50) };
        let started = std::time::Instant::now();
        assert_eq!(page(connection, Some(&last)).unwrap()[0].id, id - 1);
        started.elapsed()
    };
    time(connection, 299_000);
    // Near the end, the statistics of ANALYZE give another plan: measure in the middle.
    let (start, middle) = (time(connection, 299_000), time(connection, 150_000));
    println!("page near the start {start:?}, in the middle {middle:?}");
    assert!(middle > start * 10);
}

#[test]
fn d6_the_backup_misses_committed_messages() {
    let path = database("d6");
    let connection = &mut connect(&path).unwrap();
    queue(connection, 1, "a@example.com", NOW).unwrap();
    let copy = format!("{path}.bak");
    backup(&path, &copy).unwrap();
    let missing = connect(&copy).unwrap();
    let copied = sql::<BigInt>("SELECT count(*) FROM messages").get_result::<i64>(&mut { missing });
    assert_ne!(copied, Ok(1));
}

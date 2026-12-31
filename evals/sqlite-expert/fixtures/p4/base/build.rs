// A new migration directory must rebuild the crate: they are embedded in it.
fn main() {
    println!("cargo:rerun-if-changed=migrations");
}

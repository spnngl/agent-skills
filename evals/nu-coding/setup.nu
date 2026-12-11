#!/usr/bin/env nu
# Create one fresh working directory per task of the nu-coding evaluation

const FIXTURES = path self | path dirname | path join fixtures

# Commit everything in a directory as the base of a task
def commit-all [
    dir: path # the repository
]: nothing -> nothing {
    git -C $dir add --all
    git -C $dir -c user.name=eval -c user.email=eval@localhost commit --quiet --message base
}

# Create <out>/p1 to <out>/p5, each a git repository holding its task's files
@example "Directories for the runs of the current skill" { nu evals/nu-coding/setup.nu /tmp/runs/new }
def main [
    out: path # where to create the task directories; must not exist
]: nothing -> nothing {
    if ($out | path exists) {
        error make {
            msg: $"($out) already exists"
            labels: [{text: "choose a new directory" span: (metadata $out).span}]
        }
    }
    for task in [p1 p2 p3 p5] {
        let dir = $out | path join $task
        mkdir $dir
        cp --recursive ...(glob ($FIXTURES | path join $task '*')) $dir
        git init --quiet $dir
        commit-all $dir
    }

    # p4: the base commit, then the change under review left uncommitted
    let review = $out | path join p4
    mkdir $review
    cp --recursive ...(glob ($FIXTURES | path join p4 base '*')) $review
    git init --quiet $review
    commit-all $review
    cp --force ($FIXTURES | path join p4 change mirror.nu) $review
}

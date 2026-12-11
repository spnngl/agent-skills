#!/usr/bin/env nu
# Keep short notes in a JSON file next to this script

const NOTES = path self | path dirname | path join notes.json

# The notes stored in a file; none when the file does not exist yet
export def load-notes [
    file: path # the JSON file holding the notes
]: nothing -> table<text: string, tags: list<string>, created: datetime> {
    if ($file | path exists) {
        open $file | update created {|note| $note.created | into datetime }
    } else {
        []
    }
}

# Keep short notes
def main []: nothing -> nothing {
    print (help main)
}

# Add a note
def "main add" [
    text: string # the note
    ...tags: string # its tags
]: nothing -> nothing {
    let notes = load-notes $NOTES
    $notes | append {text: $text tags: $tags created: (date now)} | save --force $NOTES
}

# List the notes, newest first
def "main list" []: nothing -> table<text: string, tags: list<string>, created: datetime> {
    load-notes $NOTES | sort-by created --reverse
}

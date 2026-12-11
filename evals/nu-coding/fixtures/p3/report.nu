#!/usr/bin/env nu
# Report the disk usage of the given directories, largest first, ten at most

def main [...dirs] {
    $dirs
    | each {|dir| {name: ($dir | path basename | str upcase) size: (du $dir | get -i apparent.0 | default 0b)} }
    | filter {|row| $row.size > 0b }
    | sort-by size --reverse
    | range 0..9
}

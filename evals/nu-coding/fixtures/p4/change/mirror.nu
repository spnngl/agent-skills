#!/usr/bin/env nu
# Mirror container images to a private registry

# Copy the images listed in a file to a registry, and return the registry's repositories
export def mirror-images [registry, images_file] {
    mut copied = []
    let images = open --raw $images_file | split row "\n"
    $images | par-each {|image|
        let target = $"($registry)/($image | split row '/' | last)"
        do --ignore-errors { ^skopeo copy $"docker://($image)" $"docker://($target)" }
        print $"copied ($image)"
    }
    let token = $env.REGISTRY_TOKEN
    ^curl --silent --header $"Authorization: Bearer ($token)" $"https://($registry)/v2/_catalog"
    | from json
    | get repositories
}

# Mirror container images to a private registry
def main []: nothing -> nothing {
    print (help main)
}

# Copy the images listed in images.txt to the registry
def "main sync" [
    registry: string # host of the target registry
] {
    mirror-images $registry images.txt
}

#!/bin/sh

set -eu

configuration=${1:?"configuration is required"}
output_path=${2:?"output path is required"}

if [ "$configuration" != "Debug" ]; then
    /bin/rm -f "$output_path"
    exit 0
fi

/bin/mkdir -p "${output_path%/*}"

generated_at=$(/bin/date -u '+%Y-%m-%dT%H:%M:%SZ')
token=$(/usr/bin/uuidgen)
token=${token%%-*}

/usr/bin/plutil -create xml1 "$output_path"
/usr/bin/plutil -insert generatedAt -string "$generated_at" "$output_path"
/usr/bin/plutil -insert token -string "$token" "$output_path"

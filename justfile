set unstable := true

build:
    #!/bin/bash

    if [ {{os()}} = "linux" ]; then
      sols=$(find . -type d -regextype sed -iregex "./20[0-9]\{2\}/[0-9]\{2\}" -exec realpath {} \; | sort -u)
    elif [ {{os()}} = "macos" ]; then
      sols=$(find . -type d -iregex "./20[0-9]\{2\}/[0-9]\{2\}" -exec realpath {} \; | sort -u)
    fi

    for d in $sols; do
      pushd $d > /dev/null;

      if [ -f "Cargo.toml" ]; then
        cargo build --release;
      fi

      popd > /dev/null;
    done

clean:
    #!/bin/bash

    if [ {{os()}} = "linux" ]; then
      sols=$(find . -type d -regextype sed -iregex "./20[0-9]\{2\}/[0-9]\{2\}" -exec realpath {} \; | sort -u)
    elif [ {{os()}} = "macos" ]; then
      sols=$(find . -type d -iregex "./20[0-9]\{2\}/[0-9]\{2\}" -exec realpath {} \; | sort -u)
    fi

    for d in $sols; do
      pushd $d > /dev/null;

      if [ -f "Cargo.toml" ]; then
        cargo clean;
      fi

      popd > /dev/null;
    done

run INPUT-DIR YEAR="20[0-9]\\{2\\}" DAY="[0-9]\\{2\\}":
    #!/bin/bash

    if [ {{os()}} = "linux" ]; then
      sols=$(find . -type d -regextype sed -iregex "./{{YEAR}}/{{DAY}}" -exec realpath {} \; | sort -u)
    elif [ {{os()}} = "macos" ]; then
      sols=$(find . -type d -iregex "./{{YEAR}}/{{DAY}}" -exec realpath {} \; | sort -u)
    fi

    if [ -z "$sols" ]; then
      echo "no solutions matched {{YEAR}}/{{DAY}}" >&2
      exit 1
    fi

    input_dir=$(realpath "{{INPUT-DIR}}")

    failed=0

    for d in $sols; do
      year=$(basename $(dirname $d));
      day=$(basename $d);
      input_file="$input_dir/$year/$day/input.txt";
      output_file="$input_dir/$year/$day/output.txt";

      pushd $d> /dev/null;

      output=""
      if [ -f "Cargo.toml" ]; then
        lines=$(cargo run --quiet --release "$input_file")
        while read line; do
          output+="$(echo $line | cut -d':' -f2 | xargs)\n";
        done <<< "$lines"
      fi

      if out_diff=$(echo -e ${output%??} | diff "$output_file" -); then
        echo $year-$day ✅;
      else
        echo "$year-$day ❌";
        echo "$out_diff";
        failed=1;
      fi

      popd > /dev/null;
    done

    exit $failed

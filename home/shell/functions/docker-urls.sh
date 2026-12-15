#!/usr/bin/env bash

# docker-urls: what running containers offer to the local network, as
# addresses another machine on the network can use. Run it on the
# machine Docker runs on, from any folder.
#
#   docker-urls
#
#   CONTAINER          INSIDE  REACH IT AT
#   ddev-www-nfpg-db   3306    neeks-5540:28002
#   ddev-www-nfpg-web  80      http://neeks-5540:26659
#
# Only ports Docker opened to the network are listed. Ports bound to
# 127.0.0.1 answer on this machine alone, so they are left out. So is
# 443: a local certificate is issued for another name, which makes
# https under this machine's name a dead end.
docker-urls() {
    if ! command -v docker >/dev/null; then
        echo "docker-urls: needs docker" >&2
        return 1
    fi

    # Docker marks a port open to the network with 0.0.0.0
    local open='^0\\.0\\.0\\.0:'

    # Tabs, so container names and port lists split cleanly
    local format='{{.Names}}\t{{.Ports}}'
    local tab
    tab=$(printf '\t')

    # One row per open port. Only port 80 gets a scheme, because
    # nothing else says what a port speaks.
    local list='
    BEGIN {
        FS = "\t"
        OFS = "\t"
    }

    {
        count = split($2, ports, ", ")

        for (i = 1; i <= count; i++) {
            if (ports[i] !~ open)
                continue

            entry = ports[i]
            sub(open, "", entry)

            split(entry, sides, "->")
            outside = sides[1]
            inside = sides[2]
            sub(/\/tcp$/, "", inside)

            if (inside == "443")
                continue

            scheme = ""

            if (inside == "80")
                scheme = "http://"

            print $1, inside, scheme host ":" outside
        }
    }
    '

    # Pads the columns by hand, so nothing beyond awk is needed
    local align='
    BEGIN {
        FS = "\t"
    }

    {
        name[NR] = $1
        inside[NR] = $2
        address[NR] = $3

        if (length($1) > wide_name)
            wide_name = length($1)

        if (length($2) > wide_inside)
            wide_inside = length($2)
    }

    END {
        for (i = 1; i <= NR; i++)
            printf "%-*s  %-*s  %s\n",
                wide_name, name[i], wide_inside, inside[i], address[i]
    }
    '

    # The name other machines on the network use to reach this one
    local host
    host=$(uname -n)

    local containers
    containers=$(docker ps --format "$format") || return 1

    local rows
    rows=$(
        printf '%s\n' "$containers" |
            awk -v host="$host" -v open="$open" "$list" |
            sort -t "$tab" -k 1,1 -k 2,2n
    )

    # Say so plainly instead of printing nothing, so a caller can tell
    # "no open ports" from "the command broke"
    if [[ -z "$rows" ]]; then
        echo "docker-urls: no container has a port open to the network" >&2
        return 1
    fi

    printf 'CONTAINER\tINSIDE\tREACH IT AT\n%s\n' "$rows" |
        awk "$align"
}

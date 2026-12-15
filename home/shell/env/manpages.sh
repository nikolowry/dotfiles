#!/usr/bin/env bash

export MANROFFOPT='-c'

# No terminal, no colors. With TERM unset, tput prints an error for
# each call, and a program reading this shell's output takes it as
# data. Bash hides the unset TERM: it sets "dumb" and exports nothing.
[ "${TERM:-dumb}" != dumb ] || return 0

LESS_TERMCAP_mb=$(
    tput bold
    tput setaf 2
)
LESS_TERMCAP_md=$(
    tput bold
    tput setaf 6
)
LESS_TERMCAP_me=$(tput sgr0)

export LESS_TERMCAP_mb
export LESS_TERMCAP_md
export LESS_TERMCAP_me

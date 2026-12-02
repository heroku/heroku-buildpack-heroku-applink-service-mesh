#!/usr/bin/env bash

set -euo pipefail

# Prints the Procfile `web` command the way heroku/procfile reads it: leading
# whitespace is dropped from the key and the command, the key is
# case-insensitive, and the last `web` wins.
procfile_web_command() {
	local procfile="$1"
	local line key command=""

	while IFS= read -r line || [[ -n "${line}" ]]; do
		line=${line%$'\r'}
		[[ "${line}" == *:* ]] || continue

		key=${line%%:*}
		key=${key#"${key%%[!$' \t']*}"}
		[[ "${key,,}" == "web" ]] || continue

		command=${line#*:}
		command=${command#"${command%%[!$' \t']*}"}
	done <"${procfile}"

	printf '%s' "${command}"
}

# Escapes a string for a TOML basic string, which can't hold control characters other than tab.
toml_escape() {
	local LC_ALL=C
	local s="$1" out="" c i

	for ((i = 0; i < ${#s}; i++)); do
		c=${s:i:1}
		case "${c}" in
			\\) out+="\\\\" ;;
			\") out+='\"' ;;
			$'\t') out+="${c}" ;;
			[[:cntrl:]])
				printf -v c '\\u%04X' "'${c}"
				out+="${c}"
				;;
			*) out+="${c}" ;;
		esac
	done

	printf '%s' "${out}"
}

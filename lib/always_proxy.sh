#!/usr/bin/env bash

set -euo pipefail

# Prints the Procfile `web` command the way heroku/procfile reads it: the key is
# trimmed and case-insensitive, leading whitespace is dropped from the command,
# and the last `web` wins.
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

# Prints the app port a `web` command sets for a mesh it starts, if it sets one:
# `--app-port <port>` on that mesh, or a leading `APP_PORT=<port>`. The mesh
# wrapping the command doesn't see either, so it needs the port passed to it.
inline_app_port() {
	local command="$1" mesh="heroku-applink-service-mesh"
	local token expect_value="false" i
	local -a tokens

	if [[ " ${command} " == *" ${mesh} "* ]]; then
		read -r -a tokens <<<"${command#*"${mesh}"}"
		for ((i = 0; i < ${#tokens[@]}; i++)); do
			token=${tokens[i]}
			if [[ "${expect_value}" == "true" ]]; then
				expect_value="false"
				continue
			fi
			case "${token}" in
				--) break ;;
				--app-port=*)
					token=${token#--app-port=}
					[[ "${token}" =~ ^[0-9]+$ ]] && printf '%s' "${token}" && return
					break
					;;
				--app-port)
					token=${tokens[i + 1]:-}
					[[ "${token}" =~ ^[0-9]+$ ]] && printf '%s' "${token}" && return
					break
					;;
				# Flags that take a value
				--port | -p | --applink-token | --applink-url | --app-id | --app-host | --mesh-health-route | --mesh-auth-bypass) expect_value="true" ;;
				-*) ;;
				*) break ;;
			esac
		done
	fi

	local assignment="[A-Za-z_][A-Za-z0-9_]*=(\"[^\"]*\"|'[^']*'|[^[:space:]\"']*)[[:space:]]+"
	local re="^(${assignment})*APP_PORT=([0-9]+)[[:space:]]+[^&;|[:space:]]"
	if [[ "${command}" =~ ${re} ]]; then
		printf '%s' "${BASH_REMATCH[3]}"
	fi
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

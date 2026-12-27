#!/bin/sh
# Claude Code with the owner's own Claude sign-in, also where its settings send
# it to another service. What is given here holds for this start alone; the
# settings file stays as it is. install.sh puts it on the PATH as zhex-claude.
unset ANTHROPIC_BASE_URL ANTHROPIC_AUTH_TOKEN ANTHROPIC_API_KEY ANTHROPIC_MODEL
exec claude --settings '{"env":{"ANTHROPIC_BASE_URL":"https://api.anthropic.com","ANTHROPIC_AUTH_TOKEN":"","ANTHROPIC_API_KEY":"","ANTHROPIC_MODEL":"","ANTHROPIC_DEFAULT_MODEL":"","ANTHROPIC_SMALL_FAST_MODEL":"","ANTHROPIC_DEFAULT_HAIKU_MODEL":"","ANTHROPIC_DEFAULT_SONNET_MODEL":"","ANTHROPIC_DEFAULT_OPUS_MODEL":""}}' "$@"

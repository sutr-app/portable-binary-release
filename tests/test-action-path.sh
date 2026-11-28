#!/usr/bin/env bash
# In a job with a `container:`, the `github.action_path` expression expands to
# the runner host's path, which does not exist inside the container; only the
# GITHUB_ACTION_PATH environment variable is mapped into it. No action may use
# the expression. Comments may mention it.
set -euo pipefail

# shellcheck source=tests/lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# uses_action_path_expression <file>: true when a non-comment part of <file>
# refers to github.action_path.
uses_action_path_expression() {
  sed -E 's/(^|[[:space:]])#.*$//' "$1" | grep -Fq 'github.action_path'
}

cd "${ROOT_DIR}"
for file in ./*/action.yml; do
  [[ -f "${file}" ]] || fail "no action.yml found"
  ! uses_action_path_expression "${file}" \
    || fail "${file} uses the github.action_path expression, which breaks container jobs"
done

# The check itself must fire, and must not trip over a comment.
# shellcheck disable=SC2016 # the expression is written out literally
printf '# not github.action_path\nrun: "${{ github.action_path }}/x.sh"\n' >"${work}/uses.yml"
uses_action_path_expression "${work}/uses.yml" || fail "the expression was not detected"
# shellcheck disable=SC2016
printf '# not github.action_path\nrun: "${GITHUB_ACTION_PATH}/x.sh"\n' >"${work}/mentions.yml"
! uses_action_path_expression "${work}/mentions.yml" || fail "a comment or the variable was reported"

finish action-path

#!/usr/bin/env bash

# Do NOT set -v or -x or your GitHub API token will be leaked!
set -e # exit with nonzero exit code if anything fails

echo "Parse memote.ini for values."
deployment=$(awk -F '=' '{if (! ($0 ~ /^;/) && $0 ~ /deployment/) print $2}' memote.ini | tr -d ' ')
location=$(awk -F '=' '{if (! ($0 ~ /^;/) && $0 ~ /location/) print $2}' memote.ini | tr -d ' ')

git config --global user.email "rune.hoeper@uni-leipzig.de"
git config --global user.name "krotlkpt/hepatocore-memote" 

if [[ "${GITHUB_EVENT_NAME}" == "pull_request" || "${GITHUB_REPOSITORY}" != "krotlkpt/hepatocore-memote" ]]; then
    echo "Untracked build."
    memote run --ignore-git
    echo "Skip deploy."
    exit 0
else
    # Fetch the deployment branch so it is available locally for storing results.
    echo "Fetching deployment branch ${deployment}"
    git fetch origin "${deployment}:${deployment}"
    echo "Tracked build."
    mkdir -p results
    memote run
    echo "Start deploy to ${deployment}..."
fi

# Generate the history report on the deployment branch.
output="index.html"
git checkout "${deployment}"
git update-ref -d "refs/remotes/origin/${HEAD_REF}"
echo "Generating updated history report '${output}'."
memote report history --filename="${output}" 

# Add, commit and push the files using the pre-configured origin remote.
git add "${output}"
git commit -m "Github actions report # ${GITHUB_SHA}" || echo "No changes to commit"
git push origin "${deployment}"

echo "Your new report will be visible at https://github.io in a moment."


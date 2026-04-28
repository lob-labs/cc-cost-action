# cc-cost-action

GitHub Action that runs [`cc-cost`](https://github.com/lob-labs/cc-cost) against
Claude Code transcript JSONL files and reports token usage, prompt-cache hit
rate, tool-call distribution, and the most expensive sessions.

The action:

- Sets up Python and downloads the latest `cc-cost` script from
  `lob-labs/cc-cost`.
- Runs `cc-cost --md` against the transcript path you supply.
- Attaches the markdown report to the GitHub Actions **run summary**
  (`$GITHUB_STEP_SUMMARY`).
- Exposes the report as the `report` workflow output (multiline) and the
  on-disk file as `report-path`.
- On `pull_request` events, posts the report as a PR comment by default.

## Quick start

```yaml
# .github/workflows/cc-cost.yml
name: Claude Code Cost Report

on:
  pull_request:
    paths:
      - "transcripts/**/*.jsonl"

permissions:
  contents: read
  pull-requests: write   # needed to post the report as a PR comment

jobs:
  cc-cost:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: lob-labs/cc-cost-action@v1
        with:
          path: transcripts/
          top: "10"
          diagnose: "true"
```

## Inputs

| Name             | Required | Default  | Description                                                                                          |
| ---------------- | -------- | -------- | ---------------------------------------------------------------------------------------------------- |
| `path`           | yes      | —        | Path to a `.jsonl` transcript or a directory containing transcripts (recursively scanned).           |
| `top`            | no       | `5`      | Show the top N most expensive sessions in the report. `0` = all sessions.                            |
| `diagnose`       | no       | `false`  | If `"true"`, include detailed cost-optimization recommendations.                                     |
| `python-version` | no       | `3.11`   | Python version passed to `actions/setup-python`.                                                     |
| `cc-cost-ref`    | no       | `main`   | Git ref of `lob-labs/cc-cost` to download. Pin to a commit SHA for reproducible builds.              |
| `comment-on-pr`  | no       | `true`   | If `"true"` and the event is `pull_request`, post the markdown report as a PR comment.               |

## Outputs

| Name          | Description                                                                                 |
| ------------- | ------------------------------------------------------------------------------------------- |
| `report`      | The full markdown cost report (multiline).                                                  |
| `report-path` | Filesystem path to the markdown report file (under `$RUNNER_TEMP`), useful for later steps. |

## Examples

### Comment on every PR that touches transcripts

See [`examples/example-workflow.yml`](./examples/example-workflow.yml).

### Use the report in a later step

```yaml
- id: cccost
  uses: lob-labs/cc-cost-action@v1
  with:
    path: transcripts/session-123.jsonl

- name: Upload report as artifact
  uses: actions/upload-artifact@v4
  with:
    name: cc-cost-report
    path: ${{ steps.cccost.outputs.report-path }}

- name: Show first 20 lines
  run: |
    head -n 20 "${{ steps.cccost.outputs.report-path }}"
```

### Analyze a single transcript checked into the repo

```yaml
- uses: actions/checkout@v4
- uses: lob-labs/cc-cost-action@v1
  with:
    path: transcripts/2026-04-28-session.jsonl
    top: "5"
    diagnose: "true"
    comment-on-pr: "false"
```

### Pin `cc-cost` to a specific commit (recommended for reproducibility)

```yaml
- uses: lob-labs/cc-cost-action@v1
  with:
    path: transcripts/
    cc-cost-ref: 1a2b3c4d5e6f7890abcdef1234567890abcdef12
```

## Permissions

To post PR comments (`comment-on-pr: "true"`, the default), the calling
workflow must declare:

```yaml
permissions:
  pull-requests: write
```

The action uses the workflow's `GITHUB_TOKEN` automatically; no extra secrets
are required.

If your workflow only triggers on `push` or `workflow_dispatch`, the
PR-comment step is silently skipped — the report is still attached to the run
summary and exposed as outputs.

## How it works

The action is a [composite
action](https://docs.github.com/en/actions/creating-actions/creating-a-composite-action)
that runs five steps:

1. `actions/setup-python@v5` — installs Python.
2. `curl` the `cc_cost.py` script from `lob-labs/cc-cost` at `cc-cost-ref`.
3. Run `cc-cost --md --top <top> [--diagnose] <path>`, capturing stdout to a
   markdown file.
4. Append that file to `$GITHUB_STEP_SUMMARY` and emit it as a workflow
   output.
5. On `pull_request` events, run `gh pr comment` with `--body-file` pointing
   at the report.

## License

MIT

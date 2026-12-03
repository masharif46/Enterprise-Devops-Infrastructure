# Evidence

- `reported-local/`: sanitized, explicitly attributed transcription of the owner's December 3, 2026 local results.
- `raw/`: ignored by Git; scripts write actual timestamped reports, local screenshots and downloaded CI artifacts here. May contain sensitive details. Never publish the entire directory.
- `published/`: create this directory and add only individually inspected, sanitized files from actual runs. Do not commit fabricated evidence or assume a mock is a real deployment.

Follow [evidence workflow](../docs/evidence-workflow.md) and update [case study](../docs/case-study.md), [results](../docs/test-results.md) and [checklist](../docs/evidence-checklist.md).

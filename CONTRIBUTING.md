# Contributing

Fixes and improvements are welcome.

## Good contributions

- A command that no longer works, with the error and your CLI version.
- A clearer explanation or a better diagram.
- A missing cleanup step or cost warning.
- A new interview question with a strong answer.

## Rules

1. Run every command you add. Say where (CLI version, region, date).
2. Never include account IDs, access keys or real email addresses. Use placeholders such as `<account-id>`.
3. Every resource a lab creates must appear in that day's cleanup section.
4. Prefer roles, OIDC and short-lived credentials. Do not teach access keys.
5. Run `terraform fmt` on Terraform and `python3 -m py_compile` on Python before opening a pull request.

## Pull requests

Keep one change per pull request. Explain what you tested.

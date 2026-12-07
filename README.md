# Labour Economics 2026

## Quarto extensions

The site depends on the Quarto extensions listed in `quarto-extensions.txt` (pinned versions). They are not committed; install them once before rendering locally:

```bash
grep -v '^#' quarto-extensions.txt | xargs -n1 quarto add --no-prompt
```

To upgrade, change the tag in `quarto-extensions.txt` and run the command again.

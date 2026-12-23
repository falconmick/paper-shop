## API and PostgreSQL checks

For automated checks, use `bash scripts/api.sh test`. It probes the database
and removes its disposable Compose project on exit. Append a command to run
it against the live stack with `API_URL` and `DATABASE_URL` set.

If you start a persistent stack with `bash scripts/api.sh start`, run
`bash scripts/api.sh stop` before finishing unless the user wants it left
running. Leave stacks that were already running alone.

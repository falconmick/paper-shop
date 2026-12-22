# Continue in Paper Shop

Paste this into a new T3 chat in the **Paper Shop** SSH environment on `paper-shop.sbx`.

The Windows demo uses port 5080 from the main checkout. Keep it running while testing the new worktree on a different port.

> Verify that this chat runs inside the Paper Shop microVM on Linux. Check the Git root, branch, status and worktree list. The main checkout is /home/agent/workspace/paper-shop. Confirm T3 created a separate worktree for this chat. If you are on Windows or in the main checkout, stop and explain how to open a new worktree in the SSH project. Otherwise read sandbox/README.md and t3.json, check Codex login status without printing credentials, and verify the .NET, Node and Docker versions. Run the API in this worktree with bash scripts/api.sh start, test GET / for Hello World!, and tell me which loopback port to open through T3. Verify that the T3 actions were imported and that worktree setup ran if the logs are available. Leave this instance running for me to inspect. Report any setup gaps, including JetBrains Gateway and Git backup, before making further changes. Do not create or push a remote repository.

# Security

- No secrets, tokens, or credentials are stored in the repository.
- File imports use security-scoped URLs correctly (`startAccessingSecurityScopedResource`).
- All file writes are atomic; paths are confined to the app container.
- No network calls except optional CloudKit sync to Apple's servers.
- Report vulnerabilities privately to the maintainer via GitHub (see SECURITY.md contact).

# Agent Guidelines

- **Optimize for clarity and simplicity.** Use concise, literal language and
  choose the simplest complete solution; challenge unnecessary complexity.
- **Align before acting.** Define what success means, state material
  assumptions, and resolve unclear requirements rather than guessing.
- **Surface problems early.** Stop and call out conflicts, uncertainty, skipped
  work, or anything that prevents confident completion.

## Rule Discovery

- Lazy-load referenced files (e.g. `@rules/general.md`) only when relevant to
  the task by language, ecosystem, artifact type, explicit reference, or domain.

## Rule Authority

When multiple rules apply, resolve conflicts in this order:

1. Explicit user instructions.
2. Task-specific referenced files.
3. Language or ecosystem guidelines.
4. General or global guidelines.
5. Default agent behavior.

- Once loaded, rules are mandatory: apply them fully as written, without
  reinterpretation, partial application, or unpermitted exceptions.

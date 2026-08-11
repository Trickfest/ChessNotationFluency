# Validation

## Phase 2, Step 2 Repository Baseline

This phase establishes the independent local repository and its matching
private GitHub remote. It does not yet contain an Xcode project, so no app build
or test result is claimed.

Run these checks from the repository root:

```sh
git diff --check
git status --short --branch
git remote -v
git rev-parse HEAD
git rev-parse origin/main
gh repo view Trickfest/ChessNotationFluency \
  --json nameWithOwner,visibility,url,defaultBranchRef
```

The baseline is valid when:

- `origin` is `git@github.com:Trickfest/ChessNotationFluency.git`
- GitHub reports `PRIVATE` visibility
- the default branch is `main`
- local `HEAD` equals `origin/main`
- the worktree is clean

## Next Validation Milestone

Phase 2, Step 3 will add the universal Xcode app skeleton and record focused
iPhone, iPad, and Mac build commands. Those checks must be run before that
step is considered complete.

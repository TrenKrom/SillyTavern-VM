# About this repo

I made this Git repo using a standard `git init` command, but since I wanted it to track files in my home directory, I had to make a few changes:

1. I used `git config core.worktree "${HOME}"` to make my home directory the explicitly configured home directory

2. Before staging or committing any file, I added a wildcard `*` to `.git/info/exclude`, this makes it so nothing in my home directory is tracked unless I use `git add` with the `-f` flag, without this, all files in my home directory would be treated as unstaged changes, but I only want to track changes to files I explicitly added

3. Since my home directory is my worktree, a readme would have to be at the root of my home directory, which I did not want, so, while working from within the repo directory, I run `git --work-tree=. add README.md` to stage the readme and track it at the root level, without it being directly in my home directory

4. I am effectively managing two worktrees, one is my home directory, now the default worktree that tracks changes to files I've added via `git add -f`, and the other is the directory created by `git init` but only when passing it to `--work-tree` as an argument, and it only contains assorted files such as `README.md`, `--work-tree` must therefore be used when staging changes to these few files, commits do not need this flag once all desired changes are staged though

5. If there is another, more convenient way to manage this, I am open to suggestions, but for now, this is my workflow

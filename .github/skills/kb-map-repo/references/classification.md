# File classification

Every file lands in exactly one group. The script applies these rules in this order; this list is for mapping by hand and for explaining the result to the user.

## 1. Excluded — not documented, counted in the manifest

| Reason | What it covers |
|---|---|
| dependency / build output | anything under `node_modules`, `bower_components`, `vendor`, `dist`, `build`, `target`, `out`, `bin`, `obj`, `coverage`, `__pycache__`, `.gradle`, `.mvn`, `.next`, `.nuxt`, `.angular`, `.terraform`, `.venv`, `venv`, `.cache`, `.idea`, `.vscode`, `.git` |
| lockfile / tool wrapper | `package-lock.json`, `yarn.lock`, `pnpm-lock.yaml`, `composer.lock`, `Gemfile.lock`, `poetry.lock`, `Pipfile.lock`, `Cargo.lock`, `go.sum`, `.terraform.lock.hcl`, `gradlew`, `gradlew.bat`, `mvnw`, `mvnw.cmd` |
| minified / generated | `*.min.js`, `*.min.css`, `*.map`, `*.generated.*`, `*.g.cs`, `*.pb.go`, `*_pb2.py`, `*.snap` |
| repo-specific | patterns in `<area>/<repo>/_kb/EXCLUDES.txt`, one extended regular expression per line matched against the repo-relative path; `#` starts a comment |

Untracked and git-ignored files are never listed, which keeps local secrets such as `.env` out of the knowledge base.

## 2. Code file — one document each

- **Programming languages**, by extension: Java, Kotlin, Groovy, Scala, C#, VB, F#, Go, Rust, Python, Ruby, PHP, Perl, Swift, Objective-C, C, C++, Dart, Elixir, Erlang, Clojure, Lua, R, JavaScript (`js`, `jsx`, `mjs`, `cjs`), TypeScript (`ts`, `tsx`), Vue, Svelte.
- **Templates:** `html`, `htm`, `jsp`, `cshtml`, `razor`, `ftl`, `hbs`, `mustache`, `ejs`, `pug`, `twig`.
- **SQL:** `sql`, `psql`, `plsql`.
- **Infrastructure as code:** `tf`, `tfvars`, `hcl`; any `Dockerfile*`, `Jenkinsfile*`, `Makefile`, `docker-compose*.yml`, `compose.yml`, `.gitlab-ci.yml`, `azure-pipelines*.yml`, `bitbucket-pipelines.yml`; YAML/JSON under `.github/workflows`, `.circleci`, `k8s`, `kubernetes`, `helm`, `charts`, `manifests`, `kustomize`, `ansible`, `playbooks`.
- **Scripts:** `sh`, `bash`, `zsh`, `ps1`, `psm1`, `bat`, `cmd`.
- **Interface definitions:** `proto`, `graphql`, `gql`.
- **In an `infrastructure` repo, every YAML, JSON and template file** — there, that is the code.

## 3. Non-code file — described in its directory's `_directory.md`

Everything else: application settings (`yml`, `yaml`, `json`, `properties`, `xml`, `toml`, `ini`, `.env.example`), build files (`pom.xml`, `build.gradle`, `package.json`, `tsconfig.json`, `*.csproj`), stylesheets (`css`, `scss`, `less`), prose (`md`, `txt`), and all images, fonts, archives and other binaries.

The stub marks each as `text` (the documenter reads it) or `asset` (binary: the documenter records what it is and what references it, without opening it).

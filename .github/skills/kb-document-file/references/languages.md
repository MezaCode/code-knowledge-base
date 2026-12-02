# Language and format guide

Read only the section for the file you are documenting. Code files get their own document; application config, build files and stylesheets are described as entries inside their directory's `_directory.md`, and their sections below say what to capture in that entry (where a section says "Units", read it as the groups to cover in the entry). If the language is not listed, use **Any other programming language** and apply the same ideas.

Contents: Java / Kotlin (Spring) · TypeScript / JavaScript · Angular · React / Vue · HTML templates · CSS / SCSS · Python · C# / .NET · Go · SQL and migrations · Terraform / HCL · Kubernetes / Helm / Docker Compose · CI/CD pipelines · Dockerfile · Application config · Build files · Shell scripts · Markdown / docs · Any other programming language

Each section gives: **Units** (what gets a `###` entry and what the section is called), **Entry points** (set `entry_point: true` and fill `exposes`), **Look for** (relationships that are easy to miss).

---

## Java / Kotlin (Spring and similar)

- **Units — `## Methods`:** every method and constructor with logic. Group trivial getters/setters under `### accessors`. Lombok-generated members (`@Data`, `@Builder`) are noted on the Defines line, not listed.
- **Entry points:** `@RestController`/`@Controller` mappings → `exposes: "GET /full/path/{id}"` (combine class-level and method-level paths); `@KafkaListener`, `@RabbitListener`, `@JmsListener`, `@SqsListener` → `subscribes`; `@Scheduled` → `exposes: "cron …"`; `main`, `CommandLineRunner`, `@EventListener`.
- **Look for:**
  - Injection (`@Autowired`, constructor params, `@RequiredArgsConstructor` + final fields) → `## Depends on`. Injected interface: link the interface, `(inferred)` for the implementation.
  - Spring Data repositories: derived query methods are units even with no body; `@Query` text reveals tables → `data`.
  - `@Entity` + `@Table(name=…)` → `data`; without `@Table`, the table name is an inference.
  - `RestTemplate`, `WebClient`, `@FeignClient` → `calls_http`. A Feign interface is an outbound contract; record each method's path.
  - `KafkaTemplate.send`, `ApplicationEventPublisher.publishEvent` → `publishes`.
  - `@Value("${…}")`, `@ConfigurationProperties(prefix=…)` → `config`.
  - `@Transactional`, `@PreAuthorize`, `@Cacheable`, validation annotations change behaviour: mention them in the unit summary.
  - Inherited behaviour: note the superclass/interfaces on the Defines line and link them.

## TypeScript / JavaScript

- **Units — `## Methods`** (call it `## Functions` when the file has no classes): exported and internal functions, class methods, significant arrow functions assigned to names. Inline callbacks belong to the unit that contains them.
- **Entry points:** Express/Nest/Fastify/Koa route handlers → `exposes`; queue/topic consumers → `subscribes`; scripts run by `package.json`; serverless handlers.
- **Look for:** `import`/`require` paths resolve relative to this file — compute the target path, try `.ts`, `.tsx`, `.js`, `/index.ts`. Path aliases (`@app/…`) cannot be resolved from here: leave under Unresolved with the alias text. `fetch`, `axios`, generated API clients → `calls_http`. `process.env.X` → `config`. Re-exports in barrel files are links.
- Types and interfaces: document under `## Fields` when the file is mostly types.

## Angular

Everything in TypeScript / JavaScript, plus:
- **Entry points:** route definitions (`Routes` arrays, `loadChildren`, `loadComponent`) → `exposes: "route /path"`; a component is an entry point when it is routed.
- **Look for:** `@Component` `templateUrl`/`styleUrls` → `## Depends on` links to the `.html`/`.scss` documents. Constructor or `inject()` dependencies → services. `HttpClient` calls → `calls_http` with the path as written (note the base-URL constant). `@Input`/`@Output` are part of the component's contract: list them. NgRx/store: actions dispatched and selectors used. Guards, interceptors and resolvers affect every request or route — say so in the summary.

## React / Vue

TypeScript / JavaScript, plus: components are units; note props, emitted events, hooks/composables used, context or store read and written, child components rendered (links), router definitions → `exposes: "route …"`, data fetching → `calls_http`.

## HTML templates

- **Units — `## Sections`:** the major blocks of the template.
- **Look for:** child components used (custom tags → link their component document if resolvable), bound handlers (`(click)="save()"` → link the method in the component document), bound properties, forms and their controls, pipes/directives, router links.

## CSS / SCSS

- **Units — `## Sections`:** groups of rules by purpose; do not list every selector.
- **Look for:** `@import`/`@use` → links; variables and mixins defined or consumed; anything that overrides a shared theme.

## Python

- **Units — `## Methods`** (`## Functions` for module-level code): functions, methods, and meaningful module-level execution (`if __name__ == "__main__"`).
- **Entry points:** Flask/FastAPI/Django routes and views → `exposes`; Celery tasks; CLI commands (`click`, `argparse`); Lambda handlers.
- **Look for:** `from x import y` → resolve dotted path to file path; `requests`/`httpx` → `calls_http`; ORM models (`__tablename__`, Django `Meta.db_table`) → `data`; `os.environ` → `config`; decorators that change behaviour.

## C# / .NET

As Java: controllers and minimal-API maps → `exposes`; constructor injection → Depends on; EF `DbSet<T>`/`[Table]` → `data`; `HttpClient`/Refit → `calls_http`; `IOptions<T>`/`Configuration["…"]` → `config`; MediatR handlers are entry points for their request type.

## Go

Functions and methods (note the receiver type in the heading: `### Server.Handle`); `http.HandleFunc`/router registrations → `exposes`; interfaces satisfied implicitly → `(inferred)`; `os.Getenv` → `config`; `database/sql` query strings → `data`.

## SQL and migrations

- **Units — `## Statements`:** each DDL/DML statement or logical group; procedures, functions, triggers and views each get their own entry with parameters and what they read/write.
- **Frontmatter:** `role: migration` or `schema`; `data` lists every table touched with `(read)`, `(write)` or `(ddl)`.
- **Look for:** foreign keys (table-to-table relationships), indexes and constraints added or dropped, destructive changes (drop/rename column — call these out in the summary), ordering/version of the migration from its file name, triggers that cause hidden writes.

## Terraform / HCL

- **Units — `## Resources`:** each `resource`, `data`, `module`, `variable`, `output`, `locals` block (group simple variables/outputs into one entry each).
- **Entry points:** root modules; `output` values consumed elsewhere → `exposes: "output name"`.
- **Look for:** references between resources (`aws_x.y.id`) → same-file links; `module` `source` paths → links to that module's files when local; variables with no default (must be supplied by a caller); names of queues, topics, buckets, databases, DNS records and secrets → `data`/`publishes`/`config` so application repos can be matched to the infrastructure they run on; IAM policies (who may do what to which resource).

## Kubernetes / Helm / Docker Compose

- **Units — `## Resources`:** each object (Deployment, Service, Ingress, ConfigMap, Secret reference, CronJob) or compose service.
- **Look for:** image names (which repo's build this deploys), env vars and the ConfigMap/Secret keys behind them → `config` (keys only, never values), ports and ingress hosts/paths → `exposes`, service-to-service DNS names → `calls_http`, CronJob schedules, resource limits, Helm `{{ .Values.x }}` references → link the values file.

## CI/CD pipelines (GitHub Actions, GitLab CI, Jenkinsfile, Azure Pipelines)

- **Units — `## Jobs`:** each job or stage, with its steps summarised.
- **Entry points:** always; `exposes` lists triggers (`"on push main"`, `"schedule 0 3 * * *"`).
- **Look for:** scripts invoked (links), reusable workflows/templates, secrets and variables consumed → `config`, deploy targets and environments, artefacts produced, job ordering (`needs`).

## Dockerfile

- **Units — `## Sections`:** each build stage.
- **Look for:** base images, files copied in (links to scripts/config), exposed ports, entrypoint/cmd (what actually runs), build args and env → `config`.

## Application config (YAML, JSON, .properties, XML, .env.example)

- **Units — `## Keys`:** group keys by top-level section; do not list every leaf. One entry per group saying what it controls.
- **Frontmatter:** `role: config`; `config` lists the key groups defined.
- **Look for:** URLs/hosts of other services → `calls_http`; datasource settings → `data`; topic/queue names → `publishes`/`subscribes`; profile- or environment-specific overrides; feature flags; Spring XML bean definitions (class references → links). **Never copy values that look like secrets**; write "value present" instead.

## Build files (pom.xml, build.gradle, package.json, tsconfig, *.csproj)

- **Units — `## Sections`:** dependencies (notable ones and internal/shared libraries only), scripts/tasks, plugins, module list.
- **Look for:** dependencies on other internal repos or shared libraries (this is a cross-repository edge — name the artefact exactly), path aliases (tsconfig `paths` — record them, they let the link stage resolve alias imports), scripts that are entry points.

## Shell scripts

- **Units — `## Functions`:** shell functions, plus one `### main` entry for top-level flow.
- **Look for:** other scripts or binaries invoked (links when local), env vars required → `config`, hosts/URLs contacted, destructive commands, exit codes relied on by callers.

## Markdown / docs

`role: doc`. Summary plus a `## Sections` outline. Link source files the document describes when the path is written out. Note if it appears out of date relative to obvious facts in the repo; do not judge beyond that.

## Any other programming language

- **Units:** every callable (function, method, procedure, macro with logic) → `## Methods`.
- **Entry points:** whatever a framework, scheduler, network listener or operator can invoke directly.
- **Look for:** how this file names other files (imports, includes, requires) and resolve those to paths; network calls; storage access; messaging; configuration reads; anything resolved at runtime (reflection, plugin lookup, string-built names) → `(inferred)` or Unresolved.

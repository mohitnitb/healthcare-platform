# Spring Boot Annotations — Personal Notes
# Use command+shift+V to see in MacOS

---

## `@SpringBootApplication`

### What is it?

It's a **meta-annotation** — one annotation that bundles three:

```
@SpringBootApplication
   ├── @SpringBootConfiguration   (a specialization of @Configuration)
   ├── @EnableAutoConfiguration
   └── @ComponentScan
```

---

### Why each piece?

**1. `@Configuration`**
Tells Spring "this class can declare beans (with `@Bean`)". Without this, Spring wouldn't know to read your config.

**2. `@EnableAutoConfiguration`** — *the magic*
Spring looks at your classpath and **automatically configures sensible defaults**:

- See `spring-boot-starter-web` on classpath? → Auto-configure Tomcat, DispatcherServlet, Jackson.
- See `spring-boot-starter-data-jpa` + a JDBC driver? → Auto-configure DataSource, EntityManager, TransactionManager.

This is why you don't write 200 lines of XML like Spring devs did in 2010.

**3. `@ComponentScan`**
Tells Spring: *"scan this package and all sub-packages for `@Component`, `@Service`, `@Repository`, `@Controller`."*

That's why your packages (`controller/`, `service/`, etc.) all live **under** `com.cerner.messagecenter.messageservice`. If you put a class outside that package, Spring won't find it.

---

### Is it compulsory?

**No.** You could write the three annotations separately:

```java
@SpringBootConfiguration
@EnableAutoConfiguration
@ComponentScan
public class MessageServiceApplication { ... }
```

Or even skip `@EnableAutoConfiguration` entirely if you want to wire everything by hand (almost nobody does this).

---

### What do enterprises do?

- **99% use `@SpringBootApplication` as-is** — it's the idiomatic default.

- **Rare exception #1** — when they want to *exclude* specific auto-configs:

  ```java
  @SpringBootApplication(exclude = {DataSourceAutoConfiguration.class})
  ```

  Used when, say, a service has no DB but pulls in a starter that tries to auto-configure one.

- **Rare exception #2** — multi-module projects where the main class lives in one package but they want to scan others:

  ```java
  @SpringBootApplication
  @ComponentScan(basePackages = {"com.cerner.shared", "com.cerner.messagecenter"})
  ```

---

### Common interview follow-ups (memorize these)

1. **"What does `@SpringBootApplication` do?"**
   → It combines `@Configuration` + `@EnableAutoConfiguration` + `@ComponentScan`.

2. **"How does Spring Boot know what to auto-configure?"**
   → It reads `META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports` from every JAR on the classpath; each entry is a `@Configuration` class guarded by `@Conditional*` annotations.

3. **"Can I disable auto-configuration?"**
   → Yes — via the `exclude` attribute or the `spring.autoconfigure.exclude` property.

4. **"Where should the main class be located?"**
   → At the root package, so component scanning picks up everything below it.

---


## Day-to-day enterprise Docker — what an engineer actually does

Real-world routine for a backend engineer at a typical enterprise:

|Activity|What they do|
|---|---|
|**Morning startup**|`docker compose up -d` to spin up all infra (DB, Kafka, Redis, mock services) defined in `docker-compose.yml`. One command, whole stack up.|
|**Coding**|App runs natively (IntelliJ/Maven) for fast reload, debugger attached. Connects to the containerized infra.|
|**Trying a new tool**|`docker run -d redis:7` to test something for 5 minutes, then `docker rm -f` it. No install pollution.|
|**Reproducing a prod bug**|Pull the prod image (e.g. `docker pull our-registry/payments-service:v2.4.1`) and run it locally to reproduce exact behavior.|
|**Writing a `Dockerfile`**|When their service is ready to ship — they write one Dockerfile that packages the app. CI/CD builds the image and pushes to a registry.|
|**CI/CD pipeline**|Jenkins/GitHub Actions builds the image, runs tests inside a container, pushes to registry, deploys to Kubernetes.|
|**Production**|Kubernetes pulls the image and runs many replicas. Engineers rarely SSH into containers — they look at logs in Datadog/Splunk/Grafana Loki.|
|**Debugging prod issue**|`kubectl exec -it <pod> -- bash` to get a shell inside a running prod container. Or pull the image locally for safer poking.|

### Common enterprise Docker artifacts you'll meet

- `Dockerfile` — recipe to build an image (we'll write one for your app eventually as a learning exercise)
- `docker-compose.yml` — define multi-container local environments
- `.dockerignore` — like `.gitignore` but for Docker builds
- **Container registry** — Docker Hub, AWS ECR, Google Artifact Registry, Azure Container Registry — where built images are stored
- **Multi-stage builds** — build with full JDK image, run with slim JRE → smaller production images

----------------------

DATABASE CONNECTIONS

Open the file: `src/main/resources/application.yaml`

It currently has only this (3 lines):

```
spring:  application:    name: message-service
```

You'll **replace the entire contents** with the version below (keeping that `application.name` line inside the new structure).

---

## The complete code to write

```
spring:  application:    name: message-service
  datasource:    url: jdbc:postgresql://localhost:5432/message_service    username: msguser    password: msgpass    driver-class-name: org.postgresql.Driver
  jpa:    hibernate:      ddl-auto: update    show-sql: true    properties:      hibernate:        format_sql: true        dialect: org.hibernate.dialect.PostgreSQLDialect
server:  port: 8080
logging:  level:    org.hibernate.SQL: DEBUG    org.hibernate.orm.jdbc.bind: TRACE
```

---

## Line-by-line — what each line does and WHY

### Block 1: `spring.application`

```
spring:  application:    name: message-service
```

- **`spring:`** — top-level namespace. Every Spring Boot property lives under this.
- **`application.name`** — the service's logical name. Used in logs, metrics, and service discovery. If you later add Eureka or Kubernetes, they find your service by this name.

---

### Block 2: `spring.datasource` (how to connect to Postgres)

```
  datasource:    url: jdbc:postgresql://localhost:5432/message_service    username: msguser    password: msgpass    driver-class-name: org.postgresql.Driver
```

- **`url`** — JDBC connection string. Breakdown:
    - `jdbc:` — protocol prefix (tells Java it's a JDBC connection)
    - `postgresql://` — tells Java which driver to use
    - `localhost:5432` — where the DB lives (your Docker container)
    - `/message_service` — the database name inside Postgres
- **`username`** / **`password`** — the credentials you set in the Docker command (`POSTGRES_USER`, `POSTGRES_PASSWORD`)
- **`driver-class-name`** — the Java class that knows how to speak Postgres protocol. Spring Boot can auto-detect this from the URL, so it's technically optional, but writing it explicitly is clearer and is what enterprises do.

> **Enterprise reality:** Nobody hardcodes passwords like this in real code. In prod, you'd write `password: ${DB_PASSWORD}` and set `DB_PASSWORD` as an environment variable (injected from Kubernetes Secrets, AWS Secrets Manager, or HashiCorp Vault). We'll practice that pattern in Step 8 (external config).

---

### Block 3: `spring.jpa` (how Hibernate behaves)

```
  jpa:    hibernate:      ddl-auto: update    show-sql: true    properties:      hibernate:        format_sql: true        dialect: org.hibernate.dialect.PostgreSQLDialect
```

- **`hibernate.ddl-auto: update`** — schema management strategy:
    - On startup, Hibernate compares your `@Entity` classes to the DB schema
    - Creates missing tables/columns; never drops anything
    - **Perfect for dev.** In prod enterprises use `none` or `validate` + Flyway/Liquibase migrations.
- **`show-sql: true`** — prints every SQL statement Hibernate executes to the console. Hugely useful for learning — you'll _see_ what your Java code translates to.
- **`properties.hibernate.format_sql: true`** — pretty-prints the SQL (line breaks, indentation) instead of one long ugly line. Just makes logs readable.
- **`properties.hibernate.dialect`** — tells Hibernate which SQL flavor to use. PostgreSQL, MySQL, Oracle, SQL Server all have slightly different SQL. Spring Boot auto-detects this from the URL too, so it's technically optional — but interviewers often ask about it, so worth knowing.

> **Why the nested `properties.hibernate.*`?** Some Hibernate properties are exposed directly by Spring Boot (like `show-sql`), others you have to pass through raw under `properties.hibernate.*`. It's a historical quirk.

---

### Block 4: `server`

```
server:  port: 8080
```

- **`server.port`** — the HTTP port your app listens on. 8080 is Spring Boot's default, so this line is **optional**. But writing it explicitly makes the config self-documenting. In prod, enterprises usually use `${PORT:8080}` (read from env var, fallback to 8080).

---

### Block 5: `logging`

```
logging:  level:    org.hibernate.SQL: DEBUG    org.hibernate.orm.jdbc.bind: TRACE
```

- **`logging.level.<package>`** — sets log verbosity per Java package. Levels go: `ERROR` (least verbose) → `WARN` → `INFO` (default) → `DEBUG` → `TRACE` (most verbose).
- **`org.hibernate.SQL: DEBUG`** — shows the SQL statements (similar to `show-sql`, but from the logging system instead of stdout).
- **`org.hibernate.orm.jdbc.bind: TRACE`** — shows the actual **parameter values** being bound to `?` placeholders. Without this, you see `INSERT ... VALUES (?, ?, ?)` — with it, you see the real values. Great for debugging.

> **Enterprise reality:** In prod you'd set root level to `INFO` or `WARN`. `DEBUG`/`TRACE` on Hibernate is strictly a dev/debugging setting — it's too noisy and can leak sensitive data (like passwords bound as query params) in prod logs.

---

## YAML syntax rules (don't get burned)

1. **Indentation = 2 spaces.** No tabs, never.
2. **Consistent indentation** — all siblings at the same level must have the same indentation.
3. **Key + colon + space + value** — `key: value`, not `key:value`.
4. **Blank lines between blocks are allowed** and improve readability (notice the blank line between `application`, `datasource`, `jpa`).

**Common mistake I see beginners make:**

```
spring:datasource:     ← WRONG: datasource must be indented under spring  url: ...
```

Correct:

```
spring:  datasource:   ← indented 2 spaces under spring    url: ...    ← indented 2 more spaces under datasource
```

--------------------------------------------------------------


FLYWAY AND LIQUIBASE

## Flyway in 60 seconds

### What it is

A **database migration tool**. You write SQL files like `V1__create_messages_table.sql`, `V2__add_priority_column.sql`, etc. Flyway runs them in order, tracks which ones have been applied, and never re-runs applied ones.

### Why enterprises use it (replaces `ddl-auto`)

|Problem with `ddl-auto: update`|How Flyway solves it|
|---|---|
|Schema depends on current state of Java code — hard to roll back|Every change is a versioned SQL file in git — full history|
|Different envs drift (dev has old columns, prod doesn't)|Same SQL runs everywhere → identical schemas|
|Can't do complex migrations (data backfills, renames)|You can write any SQL you want|
|No audit trail of "who added what column when"|`flyway_schema_history` table tracks every migration|

**Interview line:** _"`ddl-auto: update` for throwaway dev databases; Flyway or Liquibase for any shared or production environment."_

### How it wires up

1. Add `flyway-core` + `flyway-database-postgresql` to `pom.xml`
2. Change `spring.jpa.hibernate.ddl-auto` from `update` → `validate` (so Hibernate only _checks_ the schema matches entities; Flyway _manages_ it)
3. Drop SQL files in `src/main/resources/db/migration/`:
    - `V1__create_messages_table.sql` (the `CREATE TABLE` statement from your logs — just copy it)
    - Future changes → `V2__...sql`, `V3__...sql`
4. On app boot, Flyway runs any un-applied migrations, then starts the app

### Flyway vs Liquibase (asked in interviews)

||Flyway|Liquibase|
|---|---|---|
|Migration format|Plain SQL (or Java)|XML/YAML/JSON/SQL|
|Learning curve|Very easy|Steeper|
|Popularity|More popular (simpler)|Common in large legacy orgs|
|Rollback|Paid (Flyway Teams)|Free, built-in|

**Most Spring Boot shops use Flyway** because SQL is simpler and devs already know it.

--------------------------

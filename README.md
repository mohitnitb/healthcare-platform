# healthcare-platform

A monorepo used as a hands-on lab for learning enterprise Spring Boot, microservices, and DevOps patterns.

## Vision

A small healthcare-themed platform built service-by-service. Each service is a standalone Spring Boot app under `services/`, with its own database, Flyway migrations, and API. Over time this will grow into a multi-service system with shared infrastructure (Docker, Kubernetes, observability, messaging).

## Services

| Service | Port | Status | Description |
|---|---|---|---|
| `message-service` | 8081 | In progress | Stores and serves patient/provider messages (lab results, refills, referrals). |

## Tech stack

- Java 17, Spring Boot 3.3.5
- PostgreSQL 16 (Docker)
- Flyway for schema migrations
- Maven (wrapper included per service)
- JUnit 5, Mockito (planned)
- Docker, Kubernetes, Grafana/Prometheus, Kafka (planned — practice side-quests)

## Repository layout

```
healthcare-platform/
├── NOTES.md                 # Personal Spring Boot annotations reference
├── services/
│   └── message-service/     # First service
└── README.md
```

## Running a service locally

Each service has its own Maven wrapper and `application.yaml`. From the repo root:

```bash
# Start Postgres (once, from Docker)
docker run -d --name msg-postgres \
  -e POSTGRES_DB=message_service \
  -e POSTGRES_USER=msguser \
  -e POSTGRES_PASSWORD=msgpass \
  -p 5432:5432 postgres:16

# Run message-service
cd services/message-service
./mvnw spring-boot:run
```

Then hit `http://localhost:8081` (endpoints coming as the practice plan progresses).

## Learning plan

See `/Users/mohit/.claude/plans/can-you-tell-me-declarative-hearth.md` for the 19-step annotation-by-annotation roadmap. Current step: **Step 1 complete** (app boots, Flyway migration applied). Next: **Step 2 — Repository layer**.

## Notes

`NOTES.md` at the repo root is a personal, interview-prep-style reference for Spring Boot annotations, maintained by hand as each concept is practiced.

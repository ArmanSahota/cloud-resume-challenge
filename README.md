# AWS Cloud Resume Challenge

**Arman Sahota | Serverless cloud engineering, infrastructure as code, and DevOps**

[Live portfolio](https://armansahota.com) · [CI/CD runs](https://github.com/ArmanSahota/cloud-resume-challenge/actions) · [Architecture source](docs/portfolio.drawio)

[![Cloud Resume CI/CD](https://github.com/ArmanSahota/cloud-resume-challenge/actions/workflows/ci-cd.yml/badge.svg?branch=main)](https://github.com/ArmanSahota/cloud-resume-challenge/actions/workflows/ci-cd.yml)

A production-hosted, serverless portfolio built as an extended version of the Cloud Resume Challenge. Rather than simply displaying a résumé and a visitor counter, this project implements live page-view statistics, active WebSocket connections, event-driven updates, automated deployments, observability, and a custom HTTPS domain. I built the application on AWS, imported the existing infrastructure into Terraform, and established a repeatable deployment workflow using GitHub Actions.

## At a glance

| Area | Implementation |
| --- | --- |
| Frontend | HTML, CSS, JavaScript, downloadable PDF résumé, interactive project diagrams |
| Content delivery | Private Amazon S3 bucket, Amazon CloudFront, Origin Access Control (OAC) |
| Networking and TLS | Route 53, ACM public certificate, IPv4 and IPv6, HTTPS |
| Backend | API Gateway WebSockets and four Python 3.13 Lambda functions |
| Data | Two DynamoDB tables, transactional updates, DynamoDB Streams, connection TTL |
| Infrastructure | Terraform 1.10+ (below 2.0), AWS provider 6.x, encrypted remote S3 state and locking |
| CI/CD | GitHub Actions, OIDC federation, scoped AWS deployment role |
| Testing | 15 backend unit tests using pytest and Moto; deployed-file verification |
| Operations | 10 CloudWatch alarms, SNS notifications, 14-day Lambda log retention, AWS Budget |

## 1. Architecture

The application has two independent request paths: **static content delivery** and **real-time application messages**. CloudFront does not proxy the WebSocket API in this implementation. The browser loads the website through HTTPS and then opens a separate secure WebSocket connection to API Gateway.

![High-level architecture of the Cloud Resume Challenge](frontend/diagrams/resume.svg)

The following diagram includes the custom domain, certificate, and separate deployment/control-plane components.

```mermaid
flowchart LR
    User["Visitor browser"]
    DNS["Route 53<br/>A and AAAA aliases"]
    ACM["ACM certificate<br/>us-east-1"]
    CF["CloudFront<br/>HTTPS and cache"]
    S3["Private S3<br/>website files"]
    GW["API Gateway<br/>WebSocket prod stage"]
    Connect["Connect Lambda"]
    Visitor["Visitor Lambda"]
    Disconnect["Disconnect Lambda"]
    Views[("DynamoDB<br/>visitor total")]
    Connections[("DynamoDB<br/>connections and TTL")]
    Streams["DynamoDB Streams"]
    Broadcast["Broadcast Lambda"]
    GH["GitHub Actions<br/>OIDC to AWS STS"]
    TF["Terraform"]
    State[("Private S3<br/>remote state and lock")]
    CW["CloudWatch alarms"]
    SNS["SNS notifications"]

    User -. "DNS lookup" .-> DNS
    DNS -. "resolves hostname" .-> CF
    ACM -. "TLS certificate" .-> CF
    User -->|"HTTPS"| CF
    CF -->|"signed origin requests"| S3
    User <-->|"WSS messages"| GW
    GW --> Connect
    GW --> Visitor
    GW --> Disconnect
    Connect --> Connections
    Disconnect --> Connections
    Visitor --> Connections
    Visitor --> Views
    Views --> Streams
    Connections --> Streams
    Streams --> Broadcast
    Broadcast -->|"reads current totals"| Views
    Broadcast -->|"scans ready connections and cleans up"| Connections
    Broadcast -->|"PostToConnection"| GW
    GH -. "sync files" .-> S3
    GH -. "invalidate cache" .-> CF
    GH -. "update all four function packages" .-> Visitor
    TF <-->|"state and lock"| State
    TF -. "manages resource configuration" .-> CF
    TF -. "manages resource configuration" .-> GW
    Broadcast -. "metrics and logs" .-> CW
    CW --> SNS
```

Most regional application resources reside in **us-west-2 (Oregon)**. CloudFront is a global service, while its ACM certificate resides in **us-east-1 (Northern Virginia)**. Route 53 provides the public DNS records.

### 1.1 Static website request

1. A visitor enters `https://armansahota.com` (or `https://www.armansahota.com`).
2. Route 53 resolves the domain through A or AAAA alias records pointing to the CloudFront distribution.
3. The browser establishes an HTTPS connection to CloudFront using the ACM certificate. HTTP requests are redirected to HTTPS.
4. CloudFront returns cached objects when available. On a cache miss, it signs an origin request with OAC and retrieves the requested file from the private S3 bucket.
5. The browser renders the portfolio and starts the real-time client.

The S3 bucket has public access blocked. The bucket policy permits CloudFront's service principal to read objects only for the configured distribution. Using the S3 regional origin rather than a publicly exposed S3 website endpoint keeps the origin private.

### 1.2 Real-time request lifecycle

The frontend connects to the secure API Gateway WebSocket endpoint. API Gateway selects custom routes based on the JSON message's `action` property.

| Route | Lambda | Actual behavior |
| --- | --- | --- |
| `$connect` | `cloud-resume-connect` | Stores the connection ID, sets an expiration time, and marks the connection as not yet ready. |
| `visit` | `cloud-resume-visitor` | Atomically records a first visit for that connection, marks it ready, and returns the total count. |
| `getCount` | `cloud-resume-visitor` | Marks an existing unexpired connection ready and returns the current total without incrementing it. |
| `$disconnect` | `cloud-resume-disconnect` | Deletes the connection record when API Gateway delivers the disconnect event. |
| `$default` | `cloud-resume-visitor` | Rejects unsupported actions. |
| DynamoDB stream events | `cloud-resume-broadcast` | Reads the current totals and sends a snapshot to all ready, unexpired connections. |

```mermaid
sequenceDiagram
    participant B as Browser
    participant G as API Gateway
    participant C as Connect Lambda
    participant D as DynamoDB
    participant V as Visitor Lambda
    participant S as Streams
    participant F as Broadcast Lambda

    B->>G: Establish WSS connection
    G->>C: $connect
    C->>D: Put connection, ready=false, expiresAt
    C-->>G: 200 Connected
    G-->>B: WebSocket opens
    alt First visit in this browser tab session
        B->>G: {"action":"visit"}
        G->>V: Invoke visitor
        V->>D: Transaction: counted=true, ready=true, ADD count 1
        V-->>G: Current total
        G-->>B: visitorCount response
    else Refresh or reconnect
        B->>G: {"action":"getCount"}
        G->>V: Invoke visitor
        V->>D: Mark connection ready and read count
        V-->>G: Current total
        G-->>B: visitorCount response
    end
    D-->>S: Record changes
    S->>F: Invoke broadcast with event batch
    F->>D: Read total and scan ready, unexpired connections
    F->>G: PostToConnection for each active connection
    G-->>B: Updated total, active count, timestamp
```

#### Why the readiness flag matters

A new connection is initially recorded with `ready=false`. The browser's first `visit` or `getCount` message marks it ready. This helps avoid attempting to broadcast to a connection before the WebSocket handshake has completed.

#### Why the two counters are different

The **total views** counter is a cumulative count of accepted visits. The **live count** is a snapshot of ready, unexpired WebSocket connections. It is not a count of unique people or authenticated users.

On a normal refresh or reconnect, the browser reads its existing `sessionStorage` flag and sends `getCount` instead of `visit`. The backend also protects against a repeated `visit` message on the same connection through a conditional DynamoDB transaction. An independent tab or origin can establish a new session. This is intentionally lightweight analytics, not a fraud-resistant identity system.

## 2. Data model and consistency

Both tables use on-demand DynamoDB billing (`PAY_PER_REQUEST`). There is no continuously running database instance or provisioned throughput to maintain for this small application.

| Table | Partition key | Data |
| --- | --- | --- |
| `cloud-resume-visitors` | `id` (string) | Singleton item with `id=resume` and cumulative numeric `count`. |
| `cloud-resume-connections` | `connectionId` (string) | `ready`, `expiresAt` (Unix seconds), and optional `counted` flags. |

### 2.1 Transactional page-view updates

The Visitor Lambda calls `TransactWriteItems` to combine two updates:

- Conditionally update the connection: it must exist, be unexpired, and not have been counted already.
- Atomically increment the singleton visitor total using DynamoDB's `ADD` operation.

Both updates succeed together or fail together. This prevents duplicate retries for the same connection from incrementing the count twice and avoids a non-atomic read-modify-write counter.

### 2.2 Event-driven broadcasts

Streams are enabled on both tables: the visitor table uses `NEW_IMAGE`, and the connections table uses `NEW_AND_OLD_IMAGES`. Lambda event source mappings deliver table changes to the Broadcast Lambda. For a batch containing an insert, modification, or removal, it:

1. Reads the cumulative visitor total with a strongly consistent read.
2. Scans the connections table, following pagination and filtering for `ready=true` and an unexpired `expiresAt`.
3. Assembles a snapshot containing both counts and a millisecond timestamp.
4. Calls the API Gateway Management API to deliver that snapshot to every eligible connection.
5. Deletes stale connection records when API Gateway reports a `GoneException`.

The handler broadcasts once per relevant event batch rather than once for each record in that batch. Stream delivery can be retried, so the handler broadcasts freshly read state rather than adding increments based on each stream event. Duplicate snapshots are possible.

An example full broadcast payload:

```json
{
  "type": "visitorCount",
  "count": 120,
  "activeConnections": 3,
  "timestamp": 1798045200000
}
```

The browser validates numeric fields, prevents the cumulative total from decreasing, ignores older active-count timestamps, and automatically reconnects using exponential backoff (capped at 30 seconds, plus jitter). The visit route's direct response contains the total but not the active-connection snapshot; the broadcast supplies the latter.

### 2.3 Connection cleanup and failure handling

The Disconnect Lambda removes connections during a normal close. The backend also applies a 7,200-second connection TTL and removes connections rejected as gone during broadcasts. DynamoDB TTL deletion is asynchronous, so the Broadcast Lambda filters expired items immediately when it scans rather than waiting for physical deletion. An abnormal disconnect or a silent connection can temporarily leave the displayed active count stale until the next relevant event.

## 3. Infrastructure as code

I initially assembled and tested AWS resources manually to understand their relationships. I then translated the live configuration into Terraform, used import blocks to bring existing resources under management, and reviewed plans to avoid introducing duplicate resources or destructive replacements.

New resources, including ACM and the DNS records, were subsequently created through Terraform. Domain registration was performed through Route 53's registrar, and the automatically created hosted zone was imported into Terraform.

### Infrastructure components

| File | Scope |
| --- | --- |
| `infrastructure/providers.tf`, `versions.tf` | AWS providers, region selection, account safety check, Terraform/provider constraints |
| `infrastructure/backend.tf` | Encrypted S3 remote backend with native state locking |
| `infrastructure/s3.tf` | Website storage, ownership controls, versioning, encryption, public access block, OAC bucket policy |
| `infrastructure/cloudfront.tf` | Distribution, cache behavior, origin access, TLS and custom aliases |
| `infrastructure/route53.tf`, `acm.tf` | Hosted zone, DNS records, certificate and DNS validation |
| `infrastructure/dynamodb.tf` | Tables, stream settings, TTL and deletion safeguards |
| `infrastructure/iam.tf`, `lambda.tf` | Execution roles, permissions and Lambda configuration |
| `infrastructure/apigateway.tf` | WebSocket API, routes, integrations, stage and invocation permissions |
| `infrastructure/monitoring.tf`, `budget.tf` | Logs, metrics, SNS and cost alerts |
| `infrastructure/github_oidc.tf` | GitHub federated identity and deployment role |
| `infrastructure/imports.tf` | Mapping originally provisioned resources to Terraform addresses |

Event source mappings connect the two streams to the Broadcast Lambda.

### 3.1 State and dependency management

The state backend is a dedicated S3 bucket, separate from the public-facing portfolio content. The state object is encrypted at rest and the backend uses `use_lockfile = true` to coordinate Terraform operations. State is excluded from Git. The AWS provider configuration restricts operations to the intended AWS account.

Terraform references resource attributes rather than duplicating IDs where practical. For example, the certificate validation resource completes before CloudFront consumes the certificate ARN; the Route 53 aliases reference the existing distribution's domain name and hosted zone ID.

Important safeguards include `prevent_destroy` for critical data/storage, CloudFront, and the hosted zone. These safeguards block planned destruction while the lifecycle rules remain in the configuration; they are not substitutes for backups or restrictive AWS access permissions.

### 3.2 Custom domain and HTTPS

- Route 53 manages the public hosted zone and A/AAAA aliases for the apex and `www`.
- ACM requests a public certificate covering both hostnames in `us-east-1`, using a second aliased AWS provider.
- Terraform creates DNS validation CNAME records from ACM's validation options and waits for an issued certificate.
- CloudFront consumes the validated certificate, uses SNI, and enforces the `TLSv1.2_2021` security policy.
- The validation records are retained for managed certificate renewal.

The original distribution is updated in place rather than replaced. The application continues to use the API Gateway's separate WSS endpoint.

### 3.3 Application code vs. infrastructure

Terraform manages the resource configuration: runtime, memory, timeout, environment variables, IAM, routing, DNS, storage and monitoring. GitHub Actions owns normal application releases to Lambda and S3.

The Lambda resources explicitly ignore changes to `code_sha256` so Terraform does not attempt to undo normal code updates merely because the initially packaged artifact has a different hash. This is a deliberate ownership boundary, not a claim that Terraform detects all code drift. Deployed code is checked independently by the verification script.

## 4. CI/CD workflow

The GitHub Actions workflow in [`.github/workflows/ci-cd.yml`](.github/workflows/ci-cd.yml) automates the application release.

```mermaid
flowchart TD
    Change["Push or pull request to main"]
    Test["Checkout, Python 3.13, dependencies<br/>15 backend unit tests"]
    Pass{"Tests passed?"}
    Gate{"Main branch<br/>and not a PR?"}
    NoDeploy["Stop: validation only"]
    Fail["Fail workflow<br/>no deploy jobs"]
    Package["Package four independent Lambda ZIPs"]
    Auth["Authenticate with AWS through OIDC"]
    Back["Update all Lambda functions<br/>wait for successful updates"]
    Auth2["Frontend job obtains its own OIDC credentials"]
    Sync["Sync frontend files to private S3"]
    Inv["Create CloudFront invalidation<br/>wait for completion"]
    Live["New release available worldwide"]
    Change --> Test --> Pass
    Pass -->|No| Fail
    Pass -->|Yes| Gate
    Gate -->|No| NoDeploy
    Gate -->|Yes| Package --> Auth --> Back --> Auth2 --> Sync --> Inv --> Live
```

### Stage 1: Continuous integration

On a pull request or main-branch push, the workflow checks out the repository, sets up Python 3.13, installs `requirements-dev.txt`, and runs the backend test suite. Pull requests run tests but do not deploy to production.

### Stage 2: Backend deployment

After tests pass on main:

1. Package each Lambda handler in its own ZIP archive.
2. Obtain temporary AWS credentials using GitHub's OpenID Connect (OIDC) identity token.
3. Run `aws lambda update-function-code` for connect, disconnect, visitor and broadcast.
4. Wait for each function update to succeed.

### Stage 3: Frontend deployment

Only after the backend deployment succeeds:

1. The frontend job authenticates to AWS through OIDC.
2. `aws s3 sync` uploads changed frontend files to the website bucket, including the HTML, CSS, JavaScript, architecture diagrams and résumé.
3. The job creates a CloudFront invalidation for `/*` and waits for it to complete.

The main workflow also supports manual dispatch. Workflow concurrency groups serialize runs for the same Git ref, with in-progress runs not cancelled. The pipeline does not run `terraform apply`; infrastructure changes are reviewed and applied separately.

### Why OIDC instead of access keys?

GitHub Actions requests a signed OIDC token and AWS STS validates it against the configured IAM trust policy. The role trusts the specific repository and main-branch subject with the `sts.amazonaws.com` audience. GitHub receives temporary credentials rather than storing a long-lived AWS access key or secret in repository settings.

The deployment role is scoped to listing/uploading files in the website bucket, updating the four Lambda functions and invalidating the specific distribution. It does not need full administrator access or the Lambda execution roles' DynamoDB permissions. Workflow actions are pinned to commit SHAs, and repository checkout does not persist GitHub credentials.

## 5. Security and operational design

| Control | Reason |
| --- | --- |
| S3 Block Public Access and OAC | Users access the portfolio through CloudFront, not directly through an exposed origin. |
| HTTPS and private origin signing | Protect viewer traffic and authenticate CloudFront origin requests. |
| Separate Lambda execution roles | Limit each component to the tables, streams or API operations it requires. |
| Route-scoped Lambda invocation policies | Authorize API Gateway to invoke the intended functions and routes. |
| OIDC-scoped deployment role | Reduce long-lived credential exposure and isolate deployment permissions. |
| State encryption and locking | Protect the shared infrastructure mapping and coordinate concurrent operations. |
| S3 website versioning | Retain previous object versions for recovery from accidental overwrites. |
| WebSocket throttling | Apply a stage-level rate target of 5 requests/sec and burst limit of 10, reducing abusive or excessive requests. |

The website and WebSocket API are intentionally public. Throttling is a protective control, not a hard spending cap or a full bot-defense system. No claim is made that the API authenticates individual visitors. Secrets, Terraform state, plan files, and personal variable overrides must not be committed. The portfolio résumé is a public document.

### Monitoring and incident response

CloudWatch logs for all four Lambda functions are retained for 14 days. Ten metric alarms publish to an SNS alert topic:

| Alarm group | Metric and threshold |
| --- | --- |
| API Gateway | ExecutionError and ClientError: at least 3 errors in one five-minute period |
| Lambda | Errors: at least 1 for each of the four functions in a five-minute period |
| DynamoDB | ReadThrottleEvents and WriteThrottleEvents: at least 1 for each table in a five-minute period |

For troubleshooting, start with the alarm timestamp, investigate the relevant Lambda log group and API Gateway metrics, trace the event path, and verify the corresponding DynamoDB state. For live-count discrepancies, check connection readiness, expiration, disconnect processing and stale-connection cleanup.

An account cost budget is configured at **$5/month**, with actual-spend email alerts above 85% and 100%, and a forecasted-spend alert above 100%. The budget excludes credits and refunds in its cost filter. Alerts notify; they do not cap or block spending. The annual domain registration is a separate cost, along with DNS hosting and metered AWS usage.

## 6. Repository layout

```text
cloud-resume-challenge/
├── .github/workflows/
│   └── ci-cd.yml
├── backend/
│   ├── functions/
│   │   ├── connect/lambda_function.py
│   │   ├── disconnect/lambda_function.py
│   │   ├── visitor/lambda_function.py
│   │   └── broadcast/lambda_function.py
│   └── tests/
├── frontend/
│   ├── index.html
│   ├── style.css
│   ├── script.js
│   ├── ui.js
│   ├── explore.js
│   ├── diagrams/
│   └── Arman-Sahota.pdf
├── infrastructure/
├── docs/
│   ├── portfolio.drawio
│   ├── Arman_Sahota_Resume.tex
│   └── REVIEW.md
├── tools/
│   └── verify_deploy.py
├── requirements-dev.txt
├── .gitignore
└── README.md
```

## 7. Local development and verification

### Run the backend unit tests

Prerequisites: Git and Python 3.13.

```powershell
git clone https://github.com/ArmanSahota/cloud-resume-challenge.git
cd cloud-resume-challenge
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements-dev.txt
python -m pytest backend/tests/ -v
```

The suite uses Moto to emulate DynamoDB and exercises **15 tests** without requiring live AWS credentials:

| Test file | Coverage |
| --- | --- |
| `test_connect.py` (2) | Connection registration and expiration |
| `test_disconnect.py` (2) | Connection deletion and missing connections |
| `test_visitor.py` (6) | First visit, duplicate visit, multiple connections, count retrieval, invalid routes and missing connection |
| `test_broadcast.py` (5) | Statistics, filtering, stale connections, empty stream events and disconnection broadcasts |

Unit tests validate application logic, not real network propagation, deployed IAM permissions, or browser behavior.

### Preview the frontend

From the repository root:

```powershell
python -m http.server 8000 --directory frontend --bind 127.0.0.1
```

Open `http://127.0.0.1:8000`. Local previews intentionally leave the real WebSocket counters disconnected. The architecture simulation runs locally and does not create production visits.

### Verify an existing production deployment

The owner can compare committed files against the CloudFront-hosted frontend and downloaded Lambda handler packages.

```powershell
# Run after updating your local branch to the deployed commit
python tools/verify_deploy.py --frontend-only
python tools/verify_deploy.py --profile cloud-resume
```

The first command checks the frontend without AWS credentials. The second also checks all four Lambda handler files using the named AWS CLI profile. Use `--ref <commit-sha>` to check a particular fetched commit. The verifier reads files and AWS function metadata; it makes no infrastructure changes. It currently targets the original CloudFront hostname, which serves the same distribution. Set its `SITE` constant to `https://armansahota.com` to verify the custom hostname directly.

### Verify Terraform configuration (owner workflow)

Prerequisites: compatible Terraform and AWS CLI, access to the existing remote state backend, and local Lambda ZIP artifacts referenced by `lambda.tf`. These production files contain account-specific resource names, import IDs and backend settings. **Do not apply them unchanged in another AWS account.**

```powershell
# From the repository root, package local artifacts if needed
foreach ($fn in @("connect", "disconnect", "visitor", "broadcast")) {
  Compress-Archive -Path "backend/functions/$fn/lambda_function.py" `
    -DestinationPath "infrastructure/$fn.zip" -Force
}

$env:AWS_PROFILE = "cloud-resume"
aws sts get-caller-identity --profile cloud-resume

cd infrastructure
terraform init
terraform fmt -check
terraform validate
terraform plan
```

Provide `budget_alert_email` using a local ignored variable file or a private environment variable if Terraform prompts for it. Review the plan carefully before any apply. An independently recreated environment would first need a new state bucket, unique resource names, its own certificates/domain, a corresponding deployment trust policy, and removal or replacement of production-specific import blocks.

A clean plan is evidence that the managed configuration matches AWS; it does not prove application code is unchanged because code deployment is owned by CI/CD.

### End-to-end smoke test

After a successful release, use the live portfolio at [armansahota.com](https://armansahota.com):

- Open a new browser session; confirm the WebSocket connects and statistics arrive.
- Refresh the same tab; confirm the total views do not increment again under normal conditions.
- Open a separate browser session; confirm the total and active count update.
- Close that session; confirm the live count decreases while the total remains cumulative.
- Run the local architecture simulation from the portfolio and confirm it produces no real visits.
- Download the résumé and test the certification and project links.
- Verify both apex and `www` HTTPS URLs, and confirm that a normal HTTP request redirects to HTTPS.

Allow time for stream batching and disconnect delivery, account for other active visitors, and avoid rapid repeated refreshes that can trip the API throttle.

For a release rollback, revert the application commit and let CI/CD redeploy it. S3 versioning can also help restore previous files. The current sync command does not delete removed files, so a rollback or removed public asset may need explicit cleanup. Infrastructure rollbacks require a separately reviewed Terraform plan.

## 8. Design decisions and trade-offs

| Decision | Rationale |
| --- | --- |
| Serverless instead of a permanently running EC2 instance | Demand is intermittent; managed compute and storage avoid managing an idle server. |
| CloudFront over direct S3 access | Global caching, TLS, custom domain and a private origin. |
| WebSockets instead of HTTP polling | A persistent connection lets the backend push live updates to all connected clients. |
| DynamoDB Streams instead of broadcasting inside connection handlers | Separates state changes from delivery, letting the broadcaster react asynchronously. |
| Separate connection and visitor tables | Cumulative views and short-lived connection IDs have different lifecycles and access patterns. |
| DynamoDB transactions | Avoid duplicate increments from concurrent or repeated messages on a connection. |
| Terraform and GitHub Actions | Reproducible infrastructure configuration and repeatable application releases with separate ownership. |

### Current limitations and future work

- **Fan-out cost:** each broadcast scans the connections table and sends one message per active connection. With *n* active connections, delivery is O(n) per broadcast; if connection churn also grows with *n*, aggregate work can approach O(n²). This is suitable for a small portfolio, but not a claim of large-scale load-test results.
- **Scaling plan:** coalesce stream events into time-based snapshots or adaptive batches, consider a materialized active count and more efficient queries, and use measured latency and throughput to choose limits. The trade-off is reduced instant accuracy in exchange for less duplicate work and more predictable cost.
- **Analytics quality:** total views are approximate browser-tab sessions, not unique individual visitors. The client sets its session flag after sending, not after a confirmed backend write; interrupted delivery may undercount a view. Multi-tab use, a new browser origin, and automated clients can inflate counts.
- **Reliability:** missed disconnects, delayed TTL deletion, concurrent stream batches and non-atomic cross-table reads make active counts eventually consistent. Stronger delivery semantics, dead-letter handling, dedicated integration/load tests and periodic reconciliation are opportunities for improvement.
- **Deployment:** updates to four Lambdas are sequential rather than an atomic versioned release. Lambda aliases/canary deployments and a staging environment would provide safer rollouts. API route changes require an appropriate deployment to the production stage, not merely editing a route configuration.
- **Security and recovery:** consider additional abuse controls for the public WebSocket endpoint, AWS cost anomaly and spend controls, and DynamoDB point-in-time recovery (currently disabled). Preserve the remote state bucket independently and verify its versioning and recovery procedures.

## 9. What I learned

This project taught me to reason about more than a website's ability to load. I learned how the frontend, event-driven backend, database consistency, DNS, certificate issuance, IAM authorization, Terraform dependencies, CI/CD, and monitoring fit together. I also learned to separate observed application behavior from infrastructure state, to validate changes before deploying, and to recognize when a simple architecture becomes a scaling bottleneck.

The goal was not just to complete a resume challenge. It was to build, operate, secure, troubleshoot, and explain a working cloud system end to end.

---

**Built by Arman Sahota** — [Portfolio](https://armansahota.com) · [GitHub](https://github.com/ArmanSahota) · [LinkedIn](https://www.linkedin.com/in/armansinghsahota/)

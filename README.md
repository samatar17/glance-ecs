# Glance on AWS ECS Fargate | DevOps Final Project

[![ECS CI/CD](https://github.com/samatar17/glance-ecs/actions/workflows/ci-cd.yaml/badge.svg)](https://github.com/samatar17/glance-ecs/actions/workflows/ci-cd.yaml)

**CoderCo DevOps Academy — The ECS Project (Original)**

I deployed Glance, an open-source dashboard, to AWS ECS Fargate using Docker, modular Terraform and GitHub Actions. I started with a manual AWS deployment to understand the individual services, then moved to infrastructure as code and automated delivery with security checks, temporary AWS credentials and post-deployment verification.

- **Deployment status:** Successfully deployed, verified and decommissioned.
- **Previous application URL:** `https://tm.samatar.co.uk`
- **Health endpoint:** `/health` — successfully verified before teardown.
- **Region:** `eu-north-1` (Stockholm)
- **Verified deployment:** 28 November 2026
- **Infrastructure cleanup:** 3 December 2026
- **CI/CD evidence:** [GitHub Actions workflow runs](https://github.com/samatar17/glance-ecs/actions/workflows/ci-cd.yaml)

The application was successfully deployed and verified over HTTPS. All 42 Terraform-managed resources were subsequently destroyed to avoid ongoing infrastructure costs. The remote-state bucket, source code, documentation and deployment evidence have been retained for assessment and future redeployment.
## Architecture

![Glance ECS architecture: GitHub Actions, OIDC, Terraform, ECR, S3, VPC, public ALB, private ECS Fargate, DNS, logging and encryption](architecture.svg)

[View the full-size SVG architecture diagram](architecture.svg).

The design separates public traffic, private application tasks and the deployment pipeline. GitHub Actions builds and tests the container, scans the image and infrastructure, assumes an AWS IAM role through OIDC, pushes the image to ECR and updates ECS through Terraform. The public Application Load Balancer terminates TLS and forwards application requests to Fargate tasks in private subnets.

## What I Built

| Area | Implementation |
| --- | --- |
| Application | Glance dashboard with an HTTP `/health` endpoint returning `{"status":"ok"}` |
| Containerisation | Multi-stage Dockerfile, `.dockerignore`, non-root runtime and container health testing |
| Registry | Amazon ECR with immutable commit-SHA image tags and AES256 encryption |
| Compute | Amazon ECS Fargate, cluster `glance-ecs-cluster`, service `glance-ecs-service` |
| Network | VPC, two Availability Zones, two public and two private subnets, internet gateway and one NAT gateway |
| Load balancing | Internet-facing ALB, HTTP-to-HTTPS redirect and target health checks on port 8080 |
| Domain and TLS | Route 53 DNS delegation, AWS Certificate Manager certificate and HTTPS listener |
| Infrastructure as code | Terraform modules for VPC, security, IAM, ECR, ALB, DNS and ECS |
| Remote state | Separate encrypted, versioned S3 bucket with native S3 lockfile |
| CI/CD | GitHub Actions build, test, scan, publish, plan, safe apply and deployment verification |
| Authentication | GitHub OIDC and scoped IAM deployment permissions |
| Observability | CloudWatch Logs, ECS Container Insights, KMS log encryption and S3 ALB access logging |

## Implementation Journey

### 1. Local application and Docker

I prepared the Glance application, verified its health endpoint and containerised it using Docker. I used a multi-stage build and a non-root runtime, and excluded unnecessary build files using `.dockerignore`. The container serves HTTP on port 8080.

The health endpoint provided a consistent test for local development, continuous integration, the load balancer and the live deployment.

### 2. Manual AWS deployment (ClickOps)

I initially configured the AWS infrastructure manually to understand ECR, ECS task definitions, Fargate services, the load balancer, DNS and certificate validation. I verified the application through the custom domain, HTTPS, target health and CloudWatch logs before moving to automation.

### 3. Terraform infrastructure as code

I created reusable Terraform modules to describe the infrastructure and connected them in the root module. I formatted and validated the configuration, inspected deployment plans and applied the infrastructure. I subsequently hardened the design with private ECS networking, restricted security-group rules, encrypted application logs, access logging and monitoring.

I preserved the existing ECR repository and security groups when a Terraform plan proposed unnecessary replacements. Only the ECS task definition needed to be replaced for the application update.

### 4. Remote state and IAM

Initially Terraform state was stored locally. I backed up the state, created an S3 backend with public access blocked and versioning enabled, then migrated the existing state. I verified the remote state contained the previously managed resources rather than creating an empty deployment.

I configured GitHub OIDC authentication and scoped the deployment role to the permissions needed for ECR publishing, Terraform state access, infrastructure inspection and ECS application updates. The role is not intended to perform unrestricted infrastructure creation or destruction.

### 5. Security testing and automated delivery

I configured GitHub Actions to build and test the Docker image, scan it with Trivy, validate Terraform and scan infrastructure with Checkov. The tested image is passed to the publishing job and tagged with the Git commit SHA. The deployment job uses Terraform remote state and a safety gate to permit only the expected ECS task-definition replacement and service update.

### 6. Final verification

After resolving AWS permission issues, the full CI/CD pipeline completed successfully. It waited for ECS service stability, checked the deployed image tag and tested the live HTTPS health endpoint. I also verified the load balancer target was healthy in a private subnet and opened the live Glance dashboard in the browser.

## AWS Networking

| Availability Zone | Public subnet | Private application subnet |
| --- | --- | --- |
| `eu-north-1a` | `10.0.0.0/24` | `10.0.10.0/24` |
| `eu-north-1b` | `10.0.1.0/24` | `10.0.11.0/24` |

The VPC uses `10.0.0.0/16`. The public ALB accepts HTTP on port 80 for redirection and HTTPS on port 443. The ALB forwards HTTP traffic and `/health` checks to ECS on port 8080. ECS accepts application traffic from the ALB security group and tasks have no public IP. A single NAT gateway provides outbound connectivity for the private tasks, including image pulls and application requests. A single NAT gateway is a learning-environment cost trade-off, not a fully redundant production NAT design.

## CI/CD Workflow

The main workflow is [`.github/workflows/ci-cd.yaml`](.github/workflows/ci-cd.yaml). The separate [OIDC test workflow](.github/workflows/oidc-test.yaml) was used to verify AWS authentication.

| Job | Operations |
| --- | --- |
| Build and Security Checks | Docker build, `/health` test, Trivy image scan, Terraform format/init/validate and Checkov scan |
| Publish Image to Amazon ECR | Retrieve the tested image, authenticate via OIDC, tag with commit SHA and push to ECR |
| Deploy to AWS ECS | Authenticate, initialise remote state, plan, enforce the deployment safety gate, apply, wait for ECS stability, verify the image and test live HTTPS health |

On the verified run, all three jobs succeeded. The final successful attempt displayed a total duration of **3 minutes 25 seconds**. Earlier failed attempts were retained in the workflow history as evidence of troubleshooting.

The Terraform deployment safety gate intentionally stops application releases if unrelated infrastructure changes are proposed. Foundational infrastructure changes should be reviewed and applied separately with appropriate permissions.

## Security and Monitoring

- OIDC uses temporary AWS credentials instead of storing long-lived access keys in GitHub.
- ECS tasks run privately and the application is reachable through the HTTPS load balancer.
- The application container runs with a read-only root filesystem in the deployed task definition.
- ECR uses immutable tags and encryption at rest.
- S3 remote state is encrypted and versioned with public access blocked and state locking enabled.
- CloudWatch application logs use a customer-managed KMS key and 365-day retention; ECS Container Insights is enabled.
- ALB access logs are stored in a separate S3 bucket with SSE-S3 encryption, public access restrictions, versioning and lifecycle rules.
- Trivy and Checkov are integrated into the delivery pipeline.

### Security exceptions and trade-offs

Checkov reported **86 passed, 0 failed and 11 skipped** at an intermediate hardening checkpoint. A later ECR exception was added to preserve the existing AES256-encrypted repository and its images. The final CI workflow passed, but the earlier numeric result is not presented as a final scan count. Skipped checks are exceptions, not remediated controls.

Examples include deferring WAF and selected additional logging, replication and DNS controls for this learning environment, retaining port 80 for HTTPS redirection, and using SSE-S3 for ALB access logging. The exact check IDs and rationales are maintained in the Terraform configuration. These exceptions would need review against the requirements of a production environment and the academy's assessment criteria.

## Project Evidence

The following selected screenshots document the build, deployment and verification milestones. The original screenshots are kept separately; the named evidence files below are the reviewed copies for the public portfolio.

<!-- EVIDENCE_START -->

### Docker build and local health test

![Docker build and local health test](screenshots/verified/docker-health.png)

### Initial AWS deployment

![Initial AWS ECS deployment](screenshots/verified/aws-manual-deployment.png)

### Terraform infrastructure deployment

![Successful Terraform deployment](screenshots/verified/terraform-apply.png)

### Security scanning

![Checkov scan showing passed, failed and skipped checks](screenshots/verified/checkov.png)

### GitHub OIDC authentication

![Successful AWS OIDC authentication test](screenshots/verified/oidc.png)

### Terraform remote state

![Terraform remote backend initialisation](screenshots/verified/terraform-state.png)

### Automated ECR publishing

![Successful image publishing to Amazon ECR](screenshots/verified/ecr-publish.png)

### Complete CI/CD pipeline

![All three GitHub Actions jobs passed](screenshots/verified/cicd.png)

### Automated deployment and health verification

![Successful Terraform deployment and automated verification steps](screenshots/verified/automated-deployment.png)

### Healthy private ECS target and HTTPS health endpoint

![Healthy ALB target and successful application health response](screenshots/verified/target-health.png)

### Live Glance application

![Glance dashboard running over HTTPS](screenshots/verified/live-glance.png)
### Terraform infrastructure destruction

![Successfully destroyed 42 Terraform resources](screenshots/verified/terraform-destroy.png)

### Empty Terraform state

![Empty Terraform state after destruction](screenshots/verified/terraform-state-empty.png)

### AWS cleanup verification

![AWS resource cleanup verified](screenshots/verified/aws-cleanup-verified.png)
<!-- EVIDENCE_END -->

## Running the Application Locally

From the repository root with Docker running:

```bash
docker build -t glance-ecs:local .
docker run --rm -p 8080:8080 glance-ecs:local
```

In a separate terminal:

```bash
curl http://localhost:8080/health
```

On Windows PowerShell, use `curl.exe` instead of `curl` if needed.

Expected response:

```json
{"status":"ok"}
```

## Infrastructure and Deployment Instructions

Prerequisites: Docker, Git, Terraform (1.10 or later for S3 lockfile support), AWS CLI, an authorised AWS account and an appropriately delegated domain. The committed backend configuration refers to the project's existing S3 bucket; anyone reproducing the project in a different account must configure their own secure backend, domain and IAM roles before initialising Terraform. Do not reuse the original account's state or credentials.

To check the configuration locally without connecting to the live backend:

```bash
terraform -chdir=infra fmt -check -recursive
terraform -chdir=infra init -backend=false
terraform -chdir=infra validate
```

For the existing AWS environment, initialise the configured backend and review a plan using the SHA of an image already published in ECR:

```bash
terraform -chdir=infra init
terraform -chdir=infra plan -var="image_tag=<published-image-sha>"
```

The existing GitHub Actions workflow automates application updates on pushes to the main branch using the `AWS_ROLE_ARN` repository variable. Foundational AWS infrastructure, the remote backend and the IAM role must already exist for this restricted deployment workflow to operate.

Verify the running application:

```bash
curl --fail --show-error https://tm.samatar.co.uk/health
```

## Challenges and How I Resolved Them

| Challenge | Resolution |
| --- | --- |
| DNS delegation and HTTPS validation | Checked nameserver delegation, certificate validation records and the HTTPS listener. |
| CI container health checks | Corrected the container port mapping and added retries and diagnostic logs. |
| Terraform security findings | Hardened networking, logging, encryption and security rules; documented selected exceptions instead of claiming they were fixed. |
| Local Terraform state | Backed up and migrated existing state to an encrypted, versioned S3 backend; verified that existing resources remained tracked. |
| Unexpected resource replacements | Inspected Terraform plan output and retained existing ECR encryption and security-group descriptions to avoid unnecessary replacements. |
| HTTP 503 during rolling deployment | Inspected ECS service events, container logs, security groups, subnet CIDRs and target health. The replacement private task became healthy as the old task drained. |
| Automated deployment blocked by S3 permissions | Confirmed the logging bucket still existed, identified missing read permissions and granted bucket-scoped inspection access. The deployment safety gate remained enabled. |

## What I Learned

This project helped me understand how AWS networking, IAM, containerisation, infrastructure as code and CI/CD work together in a complete cloud deployment. I learned to troubleshoot from actual logs and deployment plans, distinguish a successful infrastructure apply from a healthy application, protect existing resources from unintended replacement and verify that a release really deployed the expected image.

My biggest takeaway was that reliable automation is not just about making the pipeline green. It also requires controlled permissions, security checks, predictable infrastructure changes and verification after deployment.

## Cost Management and Cleanup

Following successful deployment and verification, the application infrastructure was decommissioned on 3 December 2026 to avoid ongoing AWS costs.

The following cleanup steps were completed:

- Disabled automatic deployment in GitHub Actions.
- Disabled ALB deletion protection and access logging.
- Removed 866 S3 access-log objects and 10 ECR image entries.
- Successfully destroyed all 42 Terraform-managed resources.
- Confirmed that the Terraform state was empty.
- Verified zero remaining ECS clusters, load balancers, active or deleting NAT gateways and Elastic IP addresses in eu-north-1.

The S3 remote-state bucket was retained for future redeployment and may incur minimal storage charges.

All source code, Terraform configurations, CI/CD workflows, architecture diagrams and deployment evidence have been preserved for assessment and future reference.
## Attribution and Licence

Glance is an open-source application developed by the Glance community. My contribution in this repository is the DevOps work: containerisation, AWS infrastructure, security hardening, automated delivery, troubleshooting and documentation.

- Upstream application: [glanceapp/glance](https://github.com/glanceapp/glance)
- Original licence: [AGPL-3.0](LICENSE)
- Upstream application documentation remains in the `docs/` directory.

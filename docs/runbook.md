# Operations runbook

## Service facts

- Service: GreenGrid Energy Solar Operations Portal
- Demo URL: `http://<Terraform public_ip>/`
- Health: `/health`; expected HTTP 200 and `{"status":"healthy",...}`
- Facilities/summary/version: `/api/facilities`, `/api/summary`, `/version`
- Metrics: `/metrics` (Prometheus text format: requests, 5xx errors, average response time)
- Logs: structured JSON to container stdout/stderr; inspect with `docker logs greengrid-portal`
- Cloud dashboard: Terraform output `cloudwatch_dashboard`; alarms cover application health failure, EC2 status checks, and CPU >=80% for 10 minutes.
- Recovery target for the training demo: restore a healthy portal within 10 minutes (exercise target, not a production commitment).

## Normal deployment and verification

Use the `Deploy demo` GitHub Actions workflow from `main`; tests run before the release image is uploaded/deployed. Confirm the deployment health-check step passes, then inspect `/version` and the dashboard. Keep the prior GitHub Actions run/image artifact until acceptance and evidence capture.

## Incident INC-001 simulation (controlled, own demo only)

1. Tell the trainer/demo audience that you are beginning a controlled failure. Record start time and obtain any required approval.
2. In GitHub Actions, run **Deploy demo** with `release_ref` set to the demo revision and `simulate_failure=true`; this deploys the same tested image with its health endpoint deliberately returning 503 while keeping the VM intact. For a local test, run `APP_FAIL=true npm start`. Ensure rollback is ready before starting.
3. Verify `/health` returns HTTP 503, record request ID, timestamp, and logs/metrics. The host's one-minute systemd probe publishes `HealthCheckFailed=1`; allow for the probe and CloudWatch alarm period, then verify the application-health alarm and any confirmed SNS notification. Record actual alarm evidence.
4. Complete `incident-ticket-template.md`. Identify the tested release/configuration as the cause only if the logs and deployment evidence confirm it.
5. Obtain trainer/peer approval before recovery. Run the GitHub workflow again with `release_ref` set to the previously known-good commit and `simulate_failure=false`, or use SSM to restart a prior container tag recorded in the run logs. Verify the alarm returns to OK after healthy metrics resume. Avoid changing or terminating unrelated infrastructure.
6. Verify `/health` returns 200, `/version` is the restored release, dashboard data is present, and the health check remains successful. Record recovery time and update the incident/RCA.
7. Notify stakeholders using the update template below.

### Stakeholder update

> GreenGrid demo portal experienced an availability issue beginning at `<time>`. The impact was limited to the training demonstration and synthetic facility data. We are investigating using health-check, deployment, and application-log evidence. Recovery action: `<approved action>`. Current status: `<recovered/monitoring>`. Next update: `<time>`.

## Rollback

Preferred rollback is redeployment of the last successful GitHub Actions commit through the reviewed `Deploy demo` workflow. If pipeline access is unavailable, use the approved SSM Run Command path and a verified previous artifact from the private S3 `releases/` prefix. Confirm the previous artifact exists before the failure exercise. Do not rollback by applying an unreviewed Terraform plan.

## Service-level objective for the exercise

- **SLI:** successful `/health` probes divided by all scheduled `/health` probes during a 30-day window.
- **SLO:** 99.0% successful health probes per 30-day window for a training demonstration.
- **Error budget:** 1.0% of probes may fail (about 7.2 hours per 30 days for a continuously probed service). The short-lived single-instance demo cannot credibly demonstrate a 30-day SLO; treat this as a design exercise and do not claim measured compliance.

## Stop and cleanup

After screenshots/logs/evidence are safely saved, follow [deployment cleanup](deployment.md#6-cleanup). Check the account/region/project tags first; never destroy another team's resources.

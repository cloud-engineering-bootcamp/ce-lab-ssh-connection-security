# Security Configuration Matrix

## Instance Details

| Property | Value |
|---|---|
| Instance ID | i-02af174750dfb96af |
| Instance Type | t3.micro |
| Public IP | 52.28.68.211 |
| Private IP | 172.31.38.83 |
| Region | eu-central-1 (Frankfurt) |
| Availability Zone | eu-central-1b |
| AMI | Amazon Linux 2023 |
| Key Pair | bootcamp-week2-key (ed25519) |

---

## Security Group: week2-web-server-sg

**ID:** sg-0b5612f88646bc81c
**VPC:** vpc-0eeea26d366acd499

### Inbound Rules

| Protocol | Port | Source | Purpose | Risk Level |
|----------|------|--------|---------|------------|
| TCP | 22 | 91.11.66.74/32 | SSH admin access | 🟢 Low (restricted to single IP) |
| TCP | 80 | 0.0.0.0/0 | Public web traffic | 🟢 Low (expected for web server) |

### Outbound Rules

| Protocol | Port | Destination | Purpose | Risk Level |
|----------|------|-------------|---------|------------|
| All | All | 0.0.0.0/0 | Unrestricted egress | 🟡 Medium (acceptable for dev) |

---

## SSH Daemon Configuration (on instance)

| Setting | Value | Status |
|---|---|---|
| `PasswordAuthentication` | `no` | ✅ Secure |
| `PermitEmptyPasswords` | `no` | ✅ Secure |
| `PermitRootLogin` | `prohibit-password` (default) | ✅ Acceptable |
| `PubkeyAuthentication` | `yes` (default) | ✅ Enabled |
| `AuthorizedKeysCommand` | AWS EC2 Instance Connect | ✅ AWS-managed |

---

## Security Assessment

- ✅ SSH restricted to a specific IP (`/32` — single host)
- ✅ No unnecessary ports open (3306, 443, 8080 all blocked)
- ✅ HTTP enabled intentionally for web server purpose
- ✅ Password authentication disabled on the instance
- ✅ Key-based authentication enforced
- ✅ Private key permissions set to `400` locally
- ✅ No IAM role attached (least privilege — instance needs no AWS API access)
- ⚠️ Outbound traffic unrestricted — acceptable for development, restrict in production
- ⚠️ No VPC Flow Logs enabled — no visibility into rejected traffic
- ⚠️ No CloudWatch alerts configured for SSH login attempts

---

## Connectivity Test Results

| Protocol | Port | Result | Notes |
|---|---|---|---|
| TCP | 22 | ✅ Allowed | SSH alias works |
| TCP | 80 | ✅ Allowed | HTTP `200 OK` confirmed |
| ICMP | — | ❌ Blocked | Ping times out — by design |
| TCP | 3306 | ❌ Blocked | No MySQL rule — correct |
| TCP | 443 | ❌ Blocked | HTTPS not configured |

---

## Recommendations

1. **Add monitoring alerts for SSH attempts** — Configure CloudWatch to alert on repeated failed SSH logins.
2. **Consider using AWS Session Manager instead of SSH** — Eliminates the need to expose port 22 entirely; access is managed via IAM policies.
3. **Enable VPC Flow Logs** — Provides visibility into all accepted and rejected traffic at the VPC level, useful for security auditing.
4. **Restrict outbound traffic in production** — Define explicit egress rules rather than allowing all outbound connections.
5. **Rotate key pairs regularly** — Especially for long-running instances or shared environments.
6. **Enable CloudTrail** — Audit all API calls made against this AWS account for compliance and incident response.

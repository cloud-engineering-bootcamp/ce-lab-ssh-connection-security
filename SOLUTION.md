# AWS EC2 SSH Security & File Transfer Lab – Week 2 (Extended)

**Name:** Eric Rodrigues Borba
**Date:** April 27, 2026
**Repository:** `ce-lab-ssh-connection-security`

---

## Lab Description

This lab extended the Week 2 EC2 deployment by hardening SSH access, configuring a local SSH config file for alias-based connections, performing bidirectional file transfers using SCP, auditing the SSH daemon configuration on the EC2 instance, and documenting a complete security matrix. The goal was to build practical skills around secure remote access, key management, and cloud security hygiene.

---

## Part 1 – SSH Configuration Process

### SSH Config File (`~/.ssh/config`)

A local SSH config file was created to allow connecting to the EC2 instance using a simple alias (`bootcamp-web`) instead of specifying the full key path, username, and IP every time.

```
Host bootcamp-web
    HostName 52.28.68.211
    User ec2-user
    IdentityFile ~/.ssh/bootcamp-week2-key.pem
    ServerAliveInterval 60
    ServerAliveCountMax 3
    TCPKeepAlive yes
    Compression yes
```

**Explanation of each directive:**

| Directive | Value | Purpose |
|---|---|---|
| `Host` | `bootcamp-web` | Alias used in the terminal (`ssh bootcamp-web`) |
| `HostName` | `52.28.68.211` | Public IP of the EC2 instance |
| `User` | `ec2-user` | Default user for Amazon Linux |
| `IdentityFile` | `~/.ssh/bootcamp-week2-key.pem` | Path to the private key |
| `ServerAliveInterval` | `60` | Sends keepalive every 60 seconds to prevent disconnection |
| `ServerAliveCountMax` | `3` | Drops connection after 3 missed keepalives |
| `TCPKeepAlive` | `yes` | Enables TCP-level keepalive packets |
| `Compression` | `yes` | Compresses data in transit (useful on slow connections) |

### Connection Script (`connect-bootcamp.sh`)

A shell script was created to add a coloured status message when connecting:

```bash
#!/bin/bash
# Quick connection script for bootcamp instance

GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}Connecting to bootcamp instance...${NC}"
ssh bootcamp-web
```

The script was made executable and added to PATH:

```bash
chmod +x ~/connect-bootcamp.sh
echo 'export PATH="$HOME:$PATH"' >> ~/.zshrc
source ~/.zshrc
```

After sourcing `.zshrc`, running `connect-bootcamp.sh` from anywhere successfully connected to the instance.

---

## Part 2 – Security Group Testing Results

All connectivity tests were run from the local machine against the EC2 instance's public IP (`52.28.68.211`).

### Test Results Summary

| Test | Command | Result | Explanation |
|---|---|---|---|
| SSH (port 22) | `ssh bootcamp-web` | ✅ Success | Port 22 open for my IP only |
| HTTP (port 80) | `curl -I http://52.28.68.211` | ✅ `200 OK` | Port 80 open to all |
| ICMP (ping) | `ping 52.28.68.211` | ❌ 100% packet loss | ICMP not permitted in security group |
| MySQL (port 3306) | `nc -zv 52.28.68.211 3306` | ❌ Operation timed out | Port 3306 not open – correct by design |
| HTTPS (port 443) | Added and removed rule for testing | ✅ / ❌ | Verified rule add/remove worked correctly |

### HTTPS Rule Testing

An HTTPS (port 443) inbound rule was temporarily added to the security group to verify that rule changes take effect immediately without restarting the instance. The rule was subsequently removed, confirming that security group changes are applied in real time.

---

## Part 3 – SCP File Transfer Examples

### Uploading a File to the Instance

```bash
echo 'Hello from my computer!' > test-file.txt
scp test-file.txt bootcamp-web:~/
```

Verification:

```bash
ssh bootcamp-web "cat ~/test-file.txt"
# Output: Hello from my computer!
```

### Downloading a File from the Instance

```bash
scp bootcamp-web:~/instance-info.txt downloaded-info.txt
cat downloaded-info.txt
```

The downloaded file contained system information including OS version, memory, disk usage, and network interfaces, confirming the transfer was successful.

### Uploading a Directory Recursively

```bash
mkdir my-website
echo "<h1>My Site</h1>" > my-website/index.html
echo "body { background: lightblue; }" > my-website/style.css
scp -r my-website bootcamp-web:~/
```

Verification:

```bash
ssh bootcamp-web "ls -la ~/my-website/"
# Shows index.html and style.css with correct permissions
```

---

## Part 4 – SSH Daemon Configuration Audit

The SSH daemon (`sshd`) configuration on the EC2 instance was audited to verify security settings.

### Commands Run

```bash
# Back up the config before auditing
sudo cp /etc/ssh/sshd_config /etc/ssh/sshd_config.backup

# View active (non-commented) settings
sudo cat /etc/ssh/sshd_config | grep -v "^#" | grep -v "^$"

# Check specific security settings
sudo grep "^PasswordAuthentication" /etc/ssh/sshd_config
sudo grep "^PermitRootLogin" /etc/ssh/sshd_config
sudo grep "^PubkeyAuthentication" /etc/ssh/sshd_config
```

### Findings

| Setting | Value | Assessment |
|---|---|---|
| `PasswordAuthentication` | `no` | ✅ Secure – key-only login enforced |
| `PermitEmptyPasswords` | `no` | ✅ Secure |
| `PermitRootLogin` | Not explicitly set (defaults to `prohibit-password`) | ✅ Acceptable |
| `PubkeyAuthentication` | Not explicitly set (defaults to `yes`) | ✅ Enabled by default |
| `AuthorizedKeysCommand` | AWS EC2 Instance Connect | ✅ AWS-managed key injection |

**Note:** `grep` on `/etc/ssh/sshd_config` directly returned "Permission denied" even for `ec2-user`. `sudo` is required to read the file – this is expected behaviour on Amazon Linux 2023.

---

## Part 5 – Security Matrix

See `security-matrix.md` for the full security configuration matrix.

### Summary

- ✅ SSH restricted to a single IP (`91.11.66.74/32`)
- ✅ HTTP open to public for web server purpose
- ✅ Password authentication disabled on the instance
- ✅ No unnecessary ports open
- ✅ Outbound unrestricted (acceptable for development)
- ⚠️ Consider restricting outbound traffic in production
- ⚠️ No IAM role attached to the instance

---

## Part 6 – Challenges and Solutions

### Challenge 1 – `connect-bootcamp.sh` not found after adding to PATH

**Problem:** After running `echo 'export PATH="$HOME:$PATH"' >> ~/.zshrc`, the command `connect-bootcamp.sh` still returned `zsh: command not found`.

**Cause:** The `.zshrc` file was updated but the current shell session had not loaded the new PATH. The change only takes effect in new terminal sessions or after explicitly sourcing the file.

**Solution:**
```bash
source ~/.zshrc
```

After sourcing, `connect-bootcamp.sh` was found and executed successfully.

---

### Challenge 2 – `echo` command with double quotes opened `dquote>` prompt

**Problem:** Running `echo "Hello from my computer!" > test-file.txt` caused the shell to show a `dquote>` prompt and hang, waiting for a closing quote.

**Cause:** The exclamation mark (`!`) inside double quotes is interpreted as a history expansion character in `zsh`. The shell treated the `!` as the start of a history event, breaking the string.

**Solution:** Use single quotes instead:
```bash
echo 'Hello from my computer!' > test-file.txt
```

---

### Challenge 3 – `mkdir my-web-site` typo

**Problem:** The directory was created as `my-web-site` (with hyphens) but the subsequent command tried to write to `my-website` (no hyphen), resulting in `zsh: no such file or directory`.

**Solution:** Created the correctly named directory:
```bash
mkdir my-website
```

---

### Challenge 4 – `grep` on sshd_config requires `sudo`

**Problem:** Running `grep "^PasswordAuthentication" /etc/ssh/sshd_config` returned `Permission denied`.

**Cause:** The SSH daemon config is root-owned and not world-readable on Amazon Linux 2023 — intentional security hardening.

**Solution:** Prefix all reads of the file with `sudo`:
```bash
sudo grep "^PasswordAuthentication" /etc/ssh/sshd_config
```

---

## SSH Security Checklist

### On Your Local Machine

- [x] Private key permissions set to `400`
- [x] Private keys NOT in cloud-synced folders
- [x] Private keys NOT committed to Git
- [x] Different keys for different environments (`my-first-key`, `my-second-key`, `my-third-key`)
- [x] SSH config file created at `~/.ssh/config`
- [x] Known hosts file being maintained automatically

**Verification commands:**

```bash
# Check key permissions
ls -l ~/.ssh/*.pem
# Expected: -r--------

# Check for .pem files accidentally staged in Git
git status
# .pem files should NOT appear here
```

### On the EC2 Instance

- [x] `PasswordAuthentication` → `no`
- [x] `PermitEmptyPasswords` → `no`
- [x] `PubkeyAuthentication` → `yes` (default)
- [x] `PermitRootLogin` → `prohibit-password` (default)
- [x] Security group limits SSH to specific IP (`/32`)
- [ ] `fail2ban` not installed (optional – not required for this lab)

**Verification commands on instance:**

```bash
# Check all SSH daemon security settings at once
sudo sshd -T | grep -i "passwordauthentication\|permitrootlogin\|pubkeyauthentication"

# Check security group from within the instance
aws ec2 describe-security-groups \
    --group-ids $(ec2-metadata --security-groups | cut -d ' ' -f 2)
```

---

## Screenshots

### 06 – SSH Config Working
![Terminal output showing a successful SSH connection to the EC2 instance using the bootcamp-web alias defined in ~/.ssh/config, confirming the config file and key are correctly configured.](screenshots/06-ssh-config-working.png)

*Terminal output showing a successful SSH connection using the `bootcamp-web` alias.*

---

### 07a – Adding HTTPS Rule
![AWS EC2 console showing the Edit Inbound Rules page with a new HTTPS rule (TCP port 443, source 0.0.0.0/0) being added to week2-web-server-sg.](screenshots/07a-security-group-adding-https.png)

*AWS console showing the HTTPS inbound rule being added to `week2-web-server-sg`.*

---

### 07b – Removing HTTPS Rule
![AWS EC2 console showing the Edit Inbound Rules page after the HTTPS rule has been deleted, reverting the security group back to SSH and HTTP only.](screenshots/07b-security-group-removing-https.png)

*AWS console showing the security group reverted to its original two-rule configuration.*

---

### 08 – SCP File Transfer
![Terminal output demonstrating bidirectional SCP file transfers: uploading test-file.txt, downloading instance-info.txt, and recursively uploading the my-website directory.](screenshots/08-scp-file-transfer.png)

*Terminal output showing SCP uploads, downloads, and recursive directory transfer.*

---

## Validation Checklist

- [x] Can connect using SSH config alias (`ssh bootcamp-web`)
- [x] Can connect using connection script (`connect-bootcamp.sh`)
- [x] All security tests performed and documented
- [x] File transfers tested in both directions (upload and download)
- [x] Directory transferred recursively with `scp -r`
- [x] SSH daemon security settings verified on instance
- [x] Security group audit completed via AWS CLI
- [x] HTTPS rule added and removed successfully
- [x] Troubleshooting guide created
- [x] All screenshots clear and properly named
- [x] Repository well-organised with required files
- [x] Instance stopped/terminated after lab to avoid charges

---

## Time Tracking

| Task | Time (approx.) |
|---|---|
| SSH config file setup | 5 min |
| Connection script creation | 5 min |
| Security group testing | 10 min |
| SCP file transfers | 10 min |
| SSH daemon audit | 10 min |
| Security matrix documentation | 10 min |
| Troubleshooting guide | 10 min |
| Screenshots and documentation | 15 min |
| **Total** | **~75 min** |

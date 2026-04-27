# SSH Connection Troubleshooting Guide

## Decision Tree

1. **Can you ping the instance?**
   - ❌ No → Check if instance is running in the AWS console; verify the public IP is correct. Note: ping may always fail if ICMP is not allowed in the security group — this is normal and does not mean SSH will fail.
   - ✅ Yes → Continue

2. **Does `nc -zv IP 22` connect?**
   - ❌ No → The security group is blocking port 22. Go to EC2 → Security Groups → Inbound Rules and verify there is a TCP rule for port 22 with your current IP as the source (`YOUR_IP/32`). Your IP may have changed.
   - ✅ Yes → Continue

3. **What error do you get when SSH'ing?**
   - `Permission denied (publickey)` → Check the key file path and the username. For Amazon Linux, the user is `ec2-user`, not `ubuntu` or `root`.
   - `Connection refused` → SSH service (`sshd`) is not running on the instance. Connect via the AWS console (EC2 Instance Connect or Session Manager) and run `sudo systemctl start sshd`.
   - `Connection timed out` → Security group is blocking the connection or the instance is stopped. Check inbound rules and instance state.
   - `Host key verification failed` → The instance was recreated or its IP was reassigned. Remove the stale key with `ssh-keygen -R IP` and reconnect.
   - `WARNING: UNPROTECTED PRIVATE KEY FILE` → Key permissions are too open. Fix with `chmod 400 ~/.ssh/bootcamp-week2-key.pem`.

---

## Quick Checks

```bash
# 1. Verify key permissions
ls -l ~/.ssh/bootcamp-week2-key.pem
# Should show: -r--------  (400)

# 2. Verify correct key and user (bypasses SSH config — good for isolating issues)
ssh -i ~/.ssh/bootcamp-week2-key.pem ec2-user@52.28.68.211

# 3. Check security group rules via AWS CLI
aws ec2 describe-security-groups --group-ids sg-0b5612f88646bc81c

# 4. Test port 22 connectivity before attempting SSH
nc -zv 52.28.68.211 22

# 5. SSH with verbose output (shows exactly where the handshake fails)
ssh -vvv bootcamp-web 2>&1 | tee ssh-debug.log

# 6. Remove a stale host key if the instance was recreated
ssh-keygen -R 52.28.68.211

# 7. Check your current public IP (to verify it matches the security group rule)
curl ifconfig.me
```

---

## Common Scenarios

### Scenario A – Worked yesterday, fails today

Most likely cause: your public IP changed (common with home/office ISPs).

```bash
# Check your current IP
curl ifconfig.me

# Update the security group rule in AWS console:
# EC2 → Security Groups → week2-web-server-sg → Edit inbound rules
# Update the SSH source to YOUR_NEW_IP/32
```

### Scenario B – `ssh bootcamp-web` works but `connect-bootcamp.sh` is not found

```bash
# Reload your shell config
source ~/.zshrc

# Or run the script with an explicit path
~/connect-bootcamp.sh
```

### Scenario C – SCP fails but SSH works

```bash
# SCP uses the same auth as SSH — if SSH works, check the remote path
scp test.txt bootcamp-web:~/          # uploads to home directory
scp test.txt bootcamp-web:/tmp/       # uploads to /tmp

# If permission denied on remote path, check ownership
ssh bootcamp-web "ls -la ~/"
```

### Scenario D – Connected but session drops frequently

The `ServerAliveInterval` and `ServerAliveCountMax` settings in `~/.ssh/config` handle this. Verify they are set:

```
ServerAliveInterval 60
ServerAliveCountMax 3
TCPKeepAlive yes
```

---

## Error Reference Table

| Error Message | Root Cause | Fix |
|---|---|---|
| `Permission denied (publickey)` | Wrong key or wrong user | Check `IdentityFile` and `User` in SSH config |
| `Connection refused` | `sshd` not running | Start SSH service on instance |
| `Connection timed out` | Port 22 blocked or instance stopped | Fix security group or start instance |
| `Host key verification failed` | Instance IP reused after recreation | `ssh-keygen -R IP` |
| `UNPROTECTED PRIVATE KEY FILE` | Key permissions too open | `chmod 400 ~/.ssh/key.pem` |
| `No such identity` | Key file path is wrong | Verify path in `~/.ssh/config` |
| `ssh: connect to host port 22: Network is unreachable` | No network / VPN issue | Check local network and DNS |
| `dquote>` prompt when echoing | `!` in double quotes triggers history expansion | Use single quotes: `echo 'text!'` |

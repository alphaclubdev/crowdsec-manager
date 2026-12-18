# CrowdSec Manager – Roadmap

This file tracks planned improvements, future features, and development tasks for CrowdSec Manager.

## Current Status

- [x] Initial CrowdSec Manager CLI implementation
- [x] Interactive English menu
- [x] CrowdSec service monitoring
- [x] Firewall Bouncer status monitoring
- [x] SSH protection status
- [x] List active banned IPs
- [x] Manually ban and unban IP addresses
- [x] View security alerts
- [x] Update CrowdSec Hub index
- [x] Restart CrowdSec and Firewall Bouncer
- [x] View CrowdSec logs
- [x] Installation and uninstallation scripts
- [x] Bilingual documentation (English and Persian)

## Planned Features

### 1. Security Reports & Threat Analysis

- [ ] Add a Security Reports section to the main menu.
- [ ] Display detailed information about detected attacks.
- [ ] Show attacker IP addresses.
- [ ] Display country and ASN information.
- [ ] Identify attack scenarios (SSH Brute Force, HTTP Scan, etc.).
- [ ] Extract targeted usernames when available.
- [ ] Display failed login attempt statistics.
- [ ] Show first seen and last seen timestamps.
- [ ] Display current ban status and expiration time.
- [ ] Provide detailed alert inspection using CrowdSec data.
- [ ] Improve report formatting for readability.

### 2. User Experience

- [ ] Improve error handling and input validation.
- [ ] Add clearer status messages and command feedback.
- [ ] Improve terminal output formatting.
- [ ] Display application version and update information.

### 3. Reliability & Compatibility

- [ ] Improve installation and upgrade handling.
- [ ] Test compatibility with Ubuntu 22.04 and 24.04.
- [ ] Improve handling of missing dependencies and unavailable services.
- [ ] Review security and reliability of shell commands.

### 4. Documentation

- [ ] Keep English and Persian documentation synchronized.
- [ ] Document all menu options and commands.
- [ ] Add troubleshooting instructions.
- [ ] Document supported environments and requirements.

## Future Considerations

- [ ] Optional GeoIP and ASN lookup integration.
- [ ] Export security reports to text or JSON.
- [ ] Configurable report filters and time ranges.

---

**Note:** Features will be implemented based on priority, stability, and practical user needs. No feature is considered completed until it has been tested.

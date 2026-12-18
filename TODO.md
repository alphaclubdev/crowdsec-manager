# CrowdSec Manager – Roadmap

This file tracks planned features, improvements, and development priorities for CrowdSec Manager.

## Current Status

- [x] Interactive English CLI menu
- [x] CrowdSec service status monitoring
- [x] Firewall Bouncer status monitoring
- [x] SSH protection status monitoring
- [x] List active banned IPs
- [x] Manually ban and unban IP addresses
- [x] View security alerts
- [x] Update CrowdSec Hub index
- [x] Restart CrowdSec service
- [x] Restart Firewall Bouncer
- [x] View CrowdSec logs
- [x] Installation script
- [x] Uninstallation script
- [x] English and Persian documentation

---

## Next Development Update

### 1. Security Reports & Threat Analysis

- [ ] Add a Security Reports section to the main menu.
- [ ] Display attacker IP addresses.
- [ ] Display country and ASN information.
- [ ] Identify attack scenarios (SSH Brute Force, HTTP Scan, etc.).
- [ ] Extract targeted usernames when available.
- [ ] Display failed login attempt statistics.
- [ ] Show first seen and last seen timestamps.
- [ ] Display current ban status and expiration time.
- [ ] Support detailed inspection of individual security alerts.
- [ ] Present security information in a clear, structured format.

### 2. Detailed Alert Inspection

- [ ] Integrate `cscli alerts inspect`.
- [ ] Allow users to inspect alerts by ID.
- [ ] Extract and display relevant alert metadata.
- [ ] Display attacker IPs and associated attack scenarios.
- [ ] Extract targeted usernames and event details when available.
- [ ] Display event timestamps and relevant information.
- [ ] Handle invalid or unavailable Alert IDs.
- [ ] Improve terminal output formatting.

---

## Future Improvements

### 3. User Experience

- [ ] Improve error handling and input validation.
- [ ] Add clearer status messages and command feedback.
- [ ] Improve terminal output formatting.
- [ ] Display application version and update information.

### 4. Reliability & Compatibility

- [ ] Improve installation and upgrade handling.
- [ ] Test compatibility with Ubuntu 22.04 and 24.04.
- [ ] Improve handling of missing dependencies and unavailable services.
- [ ] Review shell command security and reliability.

### 5. Documentation

- [ ] Keep English and Persian documentation synchronized.
- [ ] Document all menu options and commands.
- [ ] Add troubleshooting instructions.
- [ ] Document supported environments and requirements.

### 6. Optional Features

- [ ] Optional GeoIP and ASN lookup integration.
- [ ] Export security reports to TXT or JSON.
- [ ] Add configurable report filters and time ranges.

---

## Development Notes

- Development priorities may change based on testing and user feedback.
- Features must be tested before being marked as completed.
- Stability and security take priority over adding new features.
- The project currently focuses on managing and monitoring a single CrowdSec server.
- Multi-server management is outside the current project scope.

> **Version 1.1.0.** See [CHANGELOG.md](CHANGELOG.md) for what changed.

## Overview
**Adobe_Fixer** is a PowerShell utility designed to manage the **Appx Trusted Apps policy** on Windows systems. This policy allows trusted applications, including certain Creative Cloud components, to run without additional security prompts. The script provides an easy-to-use menu to enable, disable, toggle, or undo the policy, and it automatically requests administrative privileges if needed.

> **Important:** You must have **Adobe Creative Cloud installed** on your system for this script to work properly.  

---

## Features
- Checks if the script is running as Administrator and prompts for elevation if not.
- Displays a dynamic ASCII banner and, from the moment it opens, the live state of `AllowAllTrustedApps` alongside the state it had at launch.
- Menu-driven interface for managing the Appx Trusted Apps policy:
  - Enable policy
  - Disable policy
  - Toggle policy
  - Undo (restore initial state)
  - Restart script as Administrator
  - Exit (option 0)
- Logs all actions to a timestamped log file in the script's working directory.
- Preserves the initial state so you can safely revert any changes.

---

## Usage
1. Ensure **Adobe Creative Cloud** is installed on your Windows machine.
2. Right-click the script and select **Run with PowerShell**, or execute it from a PowerShell window.
3. The script will prompt for administrative privileges if needed.
4. Use the on-screen menu to manage the Appx Trusted Apps policy as desired.
5. Logs will be saved in the same directory with the format:  
   `AppxTrustedApps_YYYY-MM-DD_HH-MM-SS.log`

---

## Notes
- The script works on Windows 10 and Windows 11.
- The ASCII banner is dynamically centered based on your console width.
- Designed to be safe and reversible: you can always restore the initial policy state using the "Undo" option.

---

## Disclaimer
Use this script responsibly. Modifying system policies may affect security behavior. Always ensure you understand the changes being applied and have proper administrative rights.

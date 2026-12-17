# Roblox Studio Setup

**A Codex skill for Linux cloud desktops** · Wine · Roblox Studio MCP

Launch or reconnect Roblox Studio, open an experience by name, and verify that Codex can read the project in Edit mode. Setup leaves your game unchanged.

> [!IMPORTANT]
> **Use Quick Sign In with the code in your local browser.** Roblox calls this **Quick Login**.
>
> Skip the QR code. Do not use the regular username and password form in cloud Studio.

## 1. Start Studio

With the [skill](SKILL.md) installed, ask Codex to open your experience. Replace the example name with yours.

> Use the Roblox Studio setup skill to open “Moonlight Harbor” and verify the MCP connection.

Wait for Codex to show you the cloud desktop. If Studio is already signed in to the right account, skip to [step 3](#3-return-to-codex).

## 2. Sign in with the code

Keep the cloud desktop visible while you open [Roblox](https://www.roblox.com/) in a browser **on your own computer**. Use a browser where you're already signed in to the Roblox account that has access to the experience.

| Where | What to do |
| :--- | :--- |
| **Cloud desktop · Studio** | Choose **Log In with Another Device**. Find the six-character code and leave it on screen. Ignore the QR code. |
| **Your computer · Browser** | On Roblox, open **Settings → Quick Login**. Type the code from Studio and select **Enter**. |
| **Your computer · Browser** | Review the device and session details. Select **Grant Full Account Access** only if you recognize the cloud session you just started and trust that desktop. |
| **Cloud desktop · Studio** | Wait for Studio Home to appear and check that it shows the correct account. |

> [!WARNING]
> Only enter a code you requested yourself and can see in your own Studio window. Never send the code in chat or use a code someone sends you.

**Code expired?** Codes last five minutes. Request a fresh code in Studio and repeat the browser steps. If Quick Login is missing, pause setup and check [Roblox’s Quick Login guide](https://en.help.roblox.com/hc/en-us/articles/360056582012-Quick-Login).

## 3. Return to Codex

Reply **`ready`** if you already named your experience. Otherwise, send the experience name. If several games share that name, include the creator or place ID.

Codex checks the open place, confirms Edit mode, and tests whether it can read the project through Studio MCP. It reports whether you're connected to Team Create or working with a local copy. **Changes to a local copy won't sync back to the live project.**

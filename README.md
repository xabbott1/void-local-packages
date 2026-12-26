# void-local-packages

Personal `xbps-src` package templates for Void Linux.

## Available Packages

* **ente-auth** (`4.4.27`) — Ente Auth two-factor authenticator (repacked from the upstream `.deb`; x86_64 only, uses KWallet's `ksecretd` for secure storage).
* **localsend** (`1.19.1`) — Open-source AirDrop alternative for sharing files over the local network (repacked from the upstream `.deb`; x86_64 only).
* **joplin** (`3.7.27`) — Privacy-focused note taking and to-do application (repacked from the official AppImage; x86_64 only).
* **luciole** (`1.3.0`) — Native Wayland file manager with previews, tabs and split views.
* **noctalia** (`5.8.0`) — Sleek and minimal desktop shell for Wayland (compiled from source with Meson).
* **noctalia-greeter** (`1.7.3`) — Minimal login greeter for `greetd` matching the Noctalia look (Meson build; runs as the `_greeter` user).
* **opencode-desktop** (`2.6.7`) — Native desktop client for the OpenCode coding agent (repacked from the upstream `.deb`; x86_64 and aarch64, glibc only, needs a Vulkan ICD).
* **peazip** (`11.5.0`) — File archiver utility and GUI for 7z, RAR, TAR, and ZIP (configured to use Void's native `7zip`, `zstd`, and `brotli` packages).
* **photocraft** (`0.24.6`) — Open-source photo editor written from scratch in pure Rust (x86_64 only).
* **tmog** (`1.1.1`) — Native system monitor and task manager (prebuilt Qt 6 binary; x86_64 only, proprietary free edition, personal use only).
* **upscayl** (`2.15.0`) — Free and open-source AI image upscaler (prebuilt Electron bundle; x86_64 only, needs a Vulkan ICD for GPU acceleration).
* **vesktop** (`1.7.3`) — Custom Discord desktop client (repacked from the upstream `.deb`; x86_64 verified, aarch64 templated).
* **vm-curator** (`1.5.0`) — TUI application to manage a QEMU VM library (compiled from source; depends on `qemu-system-amd64`, `qemu-img`, and `bash`).
* **YACReader** (`10.6.0`) — Comic reader and library manager (CMake/Qt6 build with libarchive and Poppler PDF backends; overrides the older template in `void-packages`).
* **zapfast** (`0.22.2`) — Fast native WhatsApp client written in Rust and egui (prebuilt binary; x86_64 only).

## Checking for Updates

Run `./check-updates.sh` to compare each template version against the latest upstream GitHub release (reuses `gh`'s token, or set `GITHUB_TOKEN`, to avoid the anonymous API rate limit; pass `--notify` to also send a desktop notification). `--cache` runs the check and stores the results; `--cached` prints them instantly, which is what the `xbps-install` shell hook uses.

## How to Build & Install

1. Clone this repository and `void-packages`:
   ```bash
   git clone https://github.com
   git clone --depth 1 https://github.com
   ```

2. Bootstrap `void-packages` (if not already set up):
   ```bash
   cd void-packages
   ./xbps-src binary-bootstrap
   ```

3. Copy the desired package template into `void-packages/srcpkgs/`, build, and install with `xi` (from `xtools`):
   ```bash
   cp -r ../void-local-packages/srcpkgs/<pkgname> srcpkgs/
   ./xbps-src pkg <pkgname>
   xi <pkgname>
   ```

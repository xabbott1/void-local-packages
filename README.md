# void-local-packages

Personal `xbps-src` package templates for Void Linux.

## Available Packages

* **noctalia** (`5.6.0`) — Sleek and minimal desktop shell for Wayland (compiled from source with Meson).
* **peazip** (`11.4.0`) — File archiver utility and GUI for 7z, RAR, TAR, and ZIP (configured to use Void's native `7zip`, `zstd`, and `brotli` packages).
* **photocraft** (`0.23.1`) — Open-source photo editor written from scratch in pure Rust (verified building on x86_64; aarch64 untested).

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

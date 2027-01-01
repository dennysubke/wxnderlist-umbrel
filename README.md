# Wxnderlist for Umbrel

An independent build of [Wxnderlist](https://github.com/myobie/wxnderlist) for [Denny’s Umbrel App Store](https://github.com/dennysubke/dennys-umbrel-app-store). Wxnderlist is in beta. The upstream commit is in [UPSTREAM](UPSTREAM).

## First launch

Open the app from Umbrel over HTTPS. On the first visit, enter your name, email and the app password shown by Umbrel. This creates one administrator and signs you in. For subsequent visits use that email and the same app password. This works without an email provider. Keep the password private and keep Require Umbrel login enabled.

Use Settings → People to add members. They can use one-time links. An existing session can also pair another device from Settings → Account. Native clients need to trust the Umbrel certificate and reach the service at its configured address.

## How it works

The build uses the upstream server and all-in-one Dockerfiles. The server and PostgreSQL 17 run under separate users. Keep the whole `/data` mount, including files, database, backups and the session signing key. Stop the app before a filesystem copy. For a live backup, the upstream `/app/backup` utility saves a consistent export under `/data/backups`. Keep a separate protected copy off the device.

The overlay adds a Phoenix controller, page, migration and the website’s rounded font. Setup uses the upstream browser pipeline with CSRF protection, the sign-in rate limiter and the app-specific Umbrel password. A database transaction serializes first use. A persistent identifier restricts this login to the original owner while they remain an administrator. A pre-existing database with no binding cannot be claimed. Other accounts use the normal Wxnderlist login. No credentials or example lists are built into the image.

## Build and verification

The workflow checks out a pinned revision, applies `prepare.py` and runs native builds on Linux AMD64 and ARM64. Each runner opens a temporary installation with Chromium, checks rejected sign-ins and disabled registration, creates a list and a task, restarts the server and signs in again. The combined version is published only when both architectures pass. Image versions identify the packaging date. Use the manifest digest from the store for a reproducible installation.

[Upstream self-hosting guide](https://github.com/myobie/wxnderlist/blob/main/docs/self-hosting.md) · [MIT license](LICENSE) · [Packaging issues](https://github.com/dennysubke/dennys-umbrel-app-store/issues)

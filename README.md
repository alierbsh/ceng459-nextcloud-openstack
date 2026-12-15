# Nextcloud on OpenStack Swift

CENG 459 Cloud Technologies term project (Assignments with Additional Points, item 6): **integrating Nextcloud into an OpenStack environment.**

Nextcloud stores every user file as an object in **OpenStack Swift** (primary object storage) and reaches Swift through its own **Keystone** project and service user. The whole environment is built with one command on an Apple Silicon Mac.

## Team

| Name | Role |
| --- | --- |
| Muhammet Ali ERBAŞ | Infrastructure: DevStack, Keystone, Swift, Horizon |
| Zeki Arda Tiftik | Integration and testing: Nextcloud, Swift primary storage, tests, demo |

## How it works

```
Mac (Apple Silicon)
└── Lima VM: Ubuntu 24.04 arm64
    ├── DevStack: Keystone (/identity, port 80), Swift proxy (8080), Horizon (/dashboard), MySQL
    └── Docker: Nextcloud 35 (port 8888)

upload ──▶ Nextcloud ──token request──▶ Keystone v3 (project "nextcloud", role "member")
                     └──PUT urn:oid:<file id>──▶ Swift proxy ──▶ container "nextcloud"
```

1. A user uploads a file in the browser or over WebDAV; Nextcloud records it in its database and gives it a file ID.
2. Nextcloud authenticates to Keystone v3 as the `nextcloud` user and receives a token plus the Swift endpoint.
3. Nextcloud stores the file in Swift as the object `urn:oid:<file id>` in the `nextcloud` container.
4. The Swift proxy validates the token with Keystone and writes the object.
5. The object is visible in Horizon under Object Store › Containers.

## Quick start

Requirements: macOS on Apple Silicon, 16 GB RAM, about 50 GB of free disk, and [Lima](https://lima-vm.io) (`brew install lima`).

```bash
bash kur.sh
```

The script creates the VM, installs DevStack, starts Nextcloud on Swift, and runs the verification test. It took about 6.5 minutes on an M4 MacBook Pro. Output is written to `logs/`, and steps that are already done are skipped on a re-run.

| Service | Address | Lab credentials |
| --- | --- | --- |
| Nextcloud | http://localhost:8888 | `admin` / `ostim2026` |
| Horizon (admin) | http://localhost/dashboard | `admin` / `ostim2026` |
| Horizon (Nextcloud's project) | http://localhost/dashboard/project/containers/ | `nextcloud` / `nextcloud2026` |

These passwords exist only inside the local lab VM. Stop or remove it with `limactl stop devstack` or `limactl delete devstack`.

## Repository layout

| File | Runs on | Purpose |
| --- | --- | --- |
| `kur.sh` | Mac | Creates the Lima VM, runs the two VM scripts, saves logs |
| `config/local.conf` | VM | DevStack config: only MySQL, Keystone, Horizon and the four Swift services |
| `vm/devstack.sh` | VM | Clones DevStack, fills in the VM IP, runs `stack.sh` |
| `vm/nextcloud.sh` | VM | Creates the Keystone project and user, starts Nextcloud with `OBJECTSTORE_SWIFT_*`, verifies the upload lands in Swift |

## Verification

At the end of every install, `vm/nextcloud.sh` uploads a test file through Nextcloud's WebDAV API and lists the Swift container as the `nextcloud` user. On our run the container held 66 objects (65.9 MB): Nextcloud's default files plus the test file.

## Known limitations

- Swift keeps a single replica on a single node (proof of concept).
- Nextcloud uses SQLite; production would use MariaDB or PostgreSQL.
- Horizon's default landing page needs Nova, which is not deployed; open Object Store › Containers directly.

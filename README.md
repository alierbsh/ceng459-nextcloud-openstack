<p align="center">
  <img src="docs/images/banner.png" alt="Nextcloud on OpenStack Swift. Every uploaded file becomes an object in the cloud." width="100%">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/OpenStack-DevStack_2027.1-2559B8?style=flat-square&labelColor=14213D" alt="OpenStack: DevStack 2027.1">
  <img src="https://img.shields.io/badge/Nextcloud-35-2559B8?style=flat-square&labelColor=14213D" alt="Nextcloud 35">
  <img src="https://img.shields.io/badge/Ubuntu-24.04_arm64-2559B8?style=flat-square&labelColor=14213D" alt="Ubuntu 24.04 arm64">
  <img src="https://img.shields.io/badge/Host-Apple_Silicon-2559B8?style=flat-square&labelColor=14213D" alt="Host: Apple Silicon Mac">
  <img src="https://img.shields.io/badge/Setup-6.5_minutes-1F7A4D?style=flat-square&labelColor=14213D" alt="Setup time: 6.5 minutes">
</p>

Nextcloud normally keeps files on its own disk. In this project it keeps every file as an object in **OpenStack Swift**, and **Keystone** checks every access. One command builds the whole system on a Mac.

<sub>CENG 459 Cloud Technologies term project · Additional points, item 6: integrate Nextcloud into an OpenStack environment</sub>

## How an upload travels

<p align="center">
  <img src="docs/images/upload-flow.gif" alt="Animation: a file goes from the user to Nextcloud, Nextcloud gets a token from Keystone, the file and the token go to Swift, Swift checks the token and stores an object, and the object shows up in Horizon" width="100%">
</p>

1. The user uploads a file. Nextcloud gives it a number, the file ID.
2. Nextcloud logs in to Keystone with its own user and gets a token.
3. Nextcloud sends the file to Swift together with the token.
4. Swift checks the token with Keystone and stores the file as `urn:oid:<file ID>`.
5. The object is visible in Horizon, the OpenStack dashboard.

## See it for real

We uploaded our report to Nextcloud. Its file ID is **93**.

<p align="center">
  <img src="docs/images/nextcloud.png" alt="Nextcloud file list with the uploaded report, 170 KB, highlighted" width="100%">
</p>

In OpenStack, the same file is the object **`urn:oid:93`**, with the same size.

<p align="center">
  <img src="docs/images/horizon.png" alt="Horizon showing the object urn:oid:93, 170.28 KB, in the nextcloud container" width="100%">
</p>

## Architecture

<p align="center">
  <img src="docs/images/architecture.png" alt="Architecture: on a Mac, a Lima virtual machine runs Nextcloud in Docker next to the OpenStack services Keystone, Swift and Horizon" width="100%">
</p>

Nextcloud does not use the OpenStack admin account. It has its own Keystone project and a user with only the `member` role, so it can reach its own container and nothing else.

## Quick start

You need a Mac with Apple Silicon, 16 GB of RAM, about 50 GB of free disk and [Lima](https://lima-vm.io) (`brew install lima`).

```bash
git clone https://github.com/alierbsh/ceng459-nextcloud-openstack.git
cd ceng459-nextcloud-openstack
bash kur.sh
```

The script creates the virtual machine, installs OpenStack, starts Nextcloud on Swift and tests an upload. Run it again at any time: it skips the steps that are already done. When it works, it ends like this (the messages are in Turkish):

<p align="center">
  <img src="docs/images/terminal.png" alt="Terminal output: the test file is uploaded, the nextcloud container holds 66 objects, and the last line says NEXTCLOUD_OK" width="560">
</p>

| Page | Address | Lab login |
| --- | --- | --- |
| Nextcloud | http://localhost:8888 | `admin` / `ostim2026` |
| Horizon, Nextcloud's project | http://localhost/dashboard/project/containers/container/nextcloud | `nextcloud` / `nextcloud2026` |
| Horizon, admin | http://localhost/dashboard | `admin` / `ostim2026` |

These passwords only exist inside the local lab machine. Stop it with `limactl stop devstack`, or remove it with `limactl delete devstack`.

## Try it yourself

1. Upload a file in Nextcloud and open it.
2. Read the number in the address bar, for example `/files/files/93`.
3. Open the container in Horizon and search for `oid:93`. The same file is there.

## What is in the repo

| File | Runs on | What it does |
| --- | --- | --- |
| [`kur.sh`](kur.sh) | Mac | Creates the virtual machine, runs the two scripts below and saves the logs |
| [`config/local.conf`](config/local.conf) | VM | Tells DevStack to install only MySQL, Keystone, Horizon and Swift |
| [`vm/devstack.sh`](vm/devstack.sh) | VM | Downloads DevStack and installs OpenStack |
| [`vm/nextcloud.sh`](vm/nextcloud.sh) | VM | Creates the Keystone project and user, starts Nextcloud on Swift, tests an upload |

## Good to know

- This is a proof of concept on one machine. Swift keeps one copy of each object; a real cluster would keep three.
- Nextcloud keeps file names in its own database, so a backup needs both the database and the Swift container.
- Horizon's first page says "Unauthorized" because Nova is not installed. Open the Containers page directly.

## Team

| Name | Role |
| --- | --- |
| Muhammet Ali ERBAŞ | Infrastructure: DevStack, Keystone, Swift, Horizon |
| Zeki Arda Tiftik | Integration and testing: Nextcloud, Swift primary storage, tests, demo |

# Connect Rubie Data

This repository contains the code and documentation for moving data out of the National Breast Screening System (NBSS) and into the new breast screening service, Rubie.

NBSS runs as a separate InterSystems Caché/IRIS instance at each of the c. 77 Breast Screening Offices (BSOs). To migrate them we:

1. **Extract** a backup of each BSO's NBSS instance and upload it to NHS England Azure Storage
2. **Restore** each backup into a clean InterSystems IRIS database, and write it's data to Azure Databricks
3. **Analyse and transform** the restored data, producing outputs for Rubie to consume

> [!NOTE]
> This work is in progress. Some sections below are incomplete and will be filled in as each stage is built. Each stage links to a more detailed README.

## Table of contents

- [Connect Rubie Data](#connect-rubie-data)
  - [Table of contents](#table-of-contents)
  - [Overview](#overview)
  - [1. Extraction](#1-extraction)
  - [2. IRIS restore](#2-iris-restore)
  - [3. Databricks analysis and outputs for Rubie](#3-databricks-analysis-and-outputs-for-rubie)
  - [Infrastructure](#infrastructure)
  - [Repository layout](#repository-layout)
  - [Developer setup](#developer-setup)
  - [Testing](#testing)
  - [Dependency management with uv](#dependency-management-with-uv)
    - [Sub-projects](#sub-projects)
    - [Adding a new project](#adding-a-new-project)
    - [Running commands within a sub-project](#running-commands-within-a-sub-project)
  - [Contributing](#contributing)
  - [Contacts](#contacts)
  - [Licence](#licence)

## Overview

```mermaid
flowchart LR
  subgraph BSO["BSO machine (x c. 77)"]
    A[NBSS backup files] --> B[Backup zip]
  end

  subgraph Azure["NHS England Azure"]
    C[(Upload storage)]
    D[IRIS restore]
    E[Databricks]
    F[Rubie]
  end

  B -- upload --> C
  C --> D
  D -- extract tables --> E
  E -- outputs --> F
```

| Stage | What happens | Status | Details |
| ----- | ------------ | ------ | ------- |
| 1. Extraction | Zip the latest NBSS backup and supporting files on the BSO machine and upload them to Azure Storage | In use | [extraction/README.md](extraction/README.md) |
| 2. IRIS restore | Download and verify the zip, then restore the backup onto a clean InterSystems IRIS instance | In development | [iris_restore/README.md](nbss/playcd/poc_backup_restore_pipeline/iris_restore/README.md) (proof of concept) |
| 3. Databricks | Load the restored data into Databricks, profile and map it across BSOs, and produce outputs for Rubie | In development | To be confirmed |

## 1. Extraction

Run by staff at each BSO on the machine that hosts NBSS. PowerShell scripts:

- install the pinned versions of Azure CLI and AzCopy
- zip the most recent `BACKUP*.DAT` files with the NBSS `Attachments`, `Letters`, `Labels` and `Reports` folders, plus a `manifest.csv`
- upload the zip to a create-only blob container using the user's Microsoft Entra account

See [extraction/README.md](extraction/README.md) for the step-by-step guide.

## 2. IRIS restore

Each uploaded backup is restored onto a clean InterSystems IRIS instance so the NBSS tables can be queried. The approach is based on the proof of concept in [nbss/playcd/poc_backup_restore_pipeline/iris_restore](nbss/playcd/poc_backup_restore_pipeline/iris_restore/README.md), which runs IRIS in Docker against a restored `IRIS.DAT`.

To be confirmed:

- where the restore runs and how it is triggered for each uploaded zip
- how the zip and manifest are verified before restore
- how restore integrity is checked

## 3. Databricks analysis and outputs for Rubie

Data from each restored IRIS instance is loaded into Azure Databricks, where we:

- build an inventory of NBSS tables, views and code dictionaries
- understand how the data differs across BSOs and over time
- produce outputs in the form Rubie needs

To be confirmed:

- how data is loaded from IRIS into Databricks
- pipeline structure and deployment
- output format and how Rubie consumes it

## Infrastructure

Azure infrastructure is defined in [infrastructure](infrastructure/README.md):

- **Bicep** bootstraps the Terraform state storage and private networking
- **Terraform** creates the upload storage accounts and containers, networking, RBAC and Microsoft Defender settings

Environment settings for `dev` and `prod` are in [infrastructure/environments](infrastructure/environments). See [infrastructure/README.md](infrastructure/README.md) for the bootstrap and deployment process.

## Repository layout

```text
extraction/                         ← stage 1: scripts run on BSO machines
nbss/                               ← Python sub-project for NBSS work
  playcd/                           ← proofs of concept and exploratory work
    poc_backup_restore_pipeline/    ← end-to-end backup and restore PoC, including iris_restore (stage 2)
    poc_restore_encrypted_backup/   ← restoring encrypted backups
infrastructure/                     ← Bicep bootstrap and Terraform for Azure resources
tests/                              ← tests for the upload process
scripts/                            ← make targets, Git hooks, linters and reports
docs/                               ← contributing guide, developer and user guides
```

## Developer setup

Prerequisites:

| Tool | Notes |
| ---- | ----- |
| [asdf](https://asdf-vm.com/) | Installs the versions pinned in [.tool-versions](.tool-versions) |
| [GNU make](https://www.gnu.org/software/make/) 3.82 or later | The macOS default is too old. Run `brew install make` and follow the Homebrew output to update your `$PATH` |
| [uv](https://docs.astral.sh/uv/) | Python dependency management |
| [Azure CLI](https://learn.microsoft.com/en-us/cli/azure/install-azure-cli) | Infrastructure and storage access |
| [Docker](https://docs.docker.com/get-docker/) | Running IRIS locally for restore work |

Then:

```shell
git clone git@github.com:NHSDigital/dtos-breast-connect-rubie-data.git
cd dtos-breast-connect-rubie-data
make config
```

VS Code users: install the workspace-recommended extensions via the Command Palette → `@recommended` → **Install Workspace Recommended Extensions**.

## Testing

```shell
# Run tests
make test

# Run pre-commit hooks (secrets scan, linting, formatting)
make githooks-run
```

## Dependency management with uv

This repo uses [uv](https://docs.astral.sh/uv/) for Python dependency management. Each sub-project is a **standalone uv project** with its own virtual environment and lockfile, keeping dependencies fully isolated from one another.

### Sub-projects

| Directory | Package | Purpose |
| --------- | ------- | ------- |
| `nbss` | `nbss` | NBSS restore, inventory and Databricks migration code |

Each sub-project contains its own `pyproject.toml` and `uv.lock`, so dependency changes in one sub-project have no effect on the others.

### Adding a new project

Use [uv init](https://docs.astral.sh/uv/reference/cli/#uv-init) to create a new, isolated sub-project for a given directory:

```shell
uv init <directory>
```

### Running commands within a sub-project

All `uv` commands are scoped to the directory they are run from. Change into the relevant sub-project first:

```shell
uv sync --directory nbss # state the name of project to run
```

## Contributing

See [docs/CONTRIBUTING.md](docs/CONTRIBUTING.md) for branch naming, commit message conventions, PR workflow and coding standards.

## Contacts

Slack: **screening-breast-nbss-extraction**

## Licence

Unless stated otherwise, the codebase is released under the MIT License. This covers both the codebase and any sample code in the documentation.

Any HTML or Markdown documentation is [© Crown Copyright](https://www.nationalarchives.gov.uk/information-management/re-using-public-sector-information/uk-government-licensing-framework/crown-copyright/) and available under the terms of the [Open Government Licence v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/).

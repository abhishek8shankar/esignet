# esignet

Helm chart for installing esignet module.

## TL;DR

```console
$ helm repo add mosip https://mosip.github.io
$ helm install my-release mosip/esignet
```

## Introduction

esignet is part of the esignet modules, but has a separate Helm chart so as to install and manage it in a completely independent namespace.

## Prerequisites

- Kubernetes 1.12+
- Helm 3.1.0
- PV provisioner support in the underlying infrastructure
- ReadWriteMany volumes for deployment scaling

## Overview
Refer [Commons](https://docs.mosip.io/1.2.0/modules/commons).

## Initialize keycloak for esignet
* To initialize keycloak for esignet, run below script.
  ```sh
  ./keycloak-init.sh
  ```

## Install 
```
./install.sh
```

## Database commands (eSignet 2.1.0 and later)
Set `dbMigration.enabled=true` and `dbMigration.command` to `run`, `migrate` or `upgrade`. It is disabled by default because the 2.0.0 image does not have these commands.

* `migrate` and `upgrade` run in a Helm hook job before any new pod starts.
  * Exit code 0: the release continues, and the service starts with `run`.
  * Any other exit code: the job runs `rollback`, and the release fails without changing the running deployment. Read the job's log with `kubectl logs job/<release>-db-<command>`.
* `run` applies pending scripts and starts the service in one process. If it fails, the pod does not become ready. **There is no automatic rollback for `run`**: its exit code does not tell a failed script from a later crash, such as Redis being down, and pods restart by themselves, so a rollback could undo a healthy database.
* Set `image.tag` to an image that has the commands. With an older image the job starts the service and runs until `dbMigration.activeDeadlineSeconds`.

## Uninstall
```
./delete.sh
```

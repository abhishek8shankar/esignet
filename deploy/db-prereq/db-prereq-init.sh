#!/bin/bash
# Creates the eSignet database, user and permissions. For eSignet 2.1.0 and later, where the
# service creates and upgrades its own tables. Safe to run again on an existing database.
## Usage: ./db-prereq-init.sh [kubeconfig]
## Optional env variables:
##   SU_SECRET_SOURCE   <namespace>/<name> of the DB superuser secret to copy into the esignet
##                      namespace (default postgres/postgres-postgresql). Set it to "" if the
##                      secret is already there.
##   DB_PREREQ_CHART    chart to install (default ../../helm/esignet-db-prereq)

if [ $# -ge 1 ] ; then
  export KUBECONFIG=$1
fi

function db_prereq_init() {
  NS=esignet
  RELEASE=esignet-db-prereq
  APP_SECRET=db-common-secrets
  APP_SECRET_KEY=db-dbuser-password
  SU_SECRET_SOURCE=${SU_SECRET_SOURCE-postgres/postgres-postgresql}
  DB_PREREQ_CHART=${DB_PREREQ_CHART:-../../helm/esignet-db-prereq}

  while true; do
    read -p "Is db-prereq/values.yaml updated with the DB type, host and names? (y/n): " ans
    if [ "$ans" = "Y" ] || [ "$ans" = "y" ]; then
      break
    elif [ "$ans" = "N" ] || [ "$ans" = "n" ]; then
      exit 1
    else
      echo "Please provide a correct option (y or n)"
    fi
  done

  echo Create $NS namespace
  kubectl create ns $NS || true

  if [ -n "$SU_SECRET_SOURCE" ]; then
    su_secret_ns=${SU_SECRET_SOURCE%%/*}
    su_secret_name=${SU_SECRET_SOURCE#*/}
    # Check first: the copy script deletes the target before it reads the source
    kubectl -n "$su_secret_ns" get secret "$su_secret_name" > /dev/null
    if [ "$su_secret_ns" != "$NS" ]; then
      ../copy_cm_func.sh secret "$su_secret_name" "$su_secret_ns" $NS
    fi
  fi

  # The password must stay the same for an existing DB user, so a secret is never replaced
  if kubectl -n $NS get secret $APP_SECRET > /dev/null 2>&1; then
    echo "Using the existing secret $APP_SECRET"
  elif kubectl -n postgres get secret $APP_SECRET > /dev/null 2>&1; then
    echo "Copying the secret $APP_SECRET from the postgres namespace"
    ../copy_cm_func.sh secret $APP_SECRET postgres $NS
  else
    echo "Generating a password for the DB user in the secret $APP_SECRET"
    db_password=$(openssl rand -hex 16)
    kubectl -n $NS create secret generic $APP_SECRET --from-literal=$APP_SECRET_KEY="$db_password"
  fi

  if [ -d "$DB_PREREQ_CHART" ]; then
    helm repo add bitnami https://charts.bitnami.com/bitnami
    helm dependency update "$DB_PREREQ_CHART"
  fi

  echo Preparing the eSignet database
  if ! helm -n $NS upgrade --install $RELEASE "$DB_PREREQ_CHART" -f values.yaml --wait --wait-for-jobs --timeout 12m; then
    echo "DB preparation failed. Job log:"
    kubectl -n $NS logs -l app.kubernetes.io/instance=$RELEASE --tail=50 || true
    exit 1
  fi
  echo The eSignet database is ready
  return 0
}

# set commands for error handling.
set -e
set -o errexit   ## set -e : exit the script if any statement returns a non-true return value
set -o nounset   ## set -u : exit the script if you try to use an uninitialised variable
set -o errtrace  # trace ERR through 'time command' and other functions
set -o pipefail  # trace ERR through pipes
db_prereq_init   # calling function

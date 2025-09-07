### ArgoCD Core Concepts
# https://argo-cd.readthedocs.io/en/stable/

### Resources:
# https://github.com/argoproj/argocd-example-apps.git

# Application:
    Source: k8s manifests
    Destination: k8s cluster and namespaces

# Application source - tools:
    - directory of yaml files
    - Helm
        - git repo
        - helm repo
    - Kustomize
    - Jsonnet

# Project
    - Collection of applications (logical group of applications)
    - allow only specific sources "trusted git repos"
    - allow apps to be deployed in specific cluster and namespaces
    - allow specific resources to be deployed ( deployments, deamonsets,  Statefulsets .. etc).

# Desired state vs Actual state (sync)
    - described in git
    - desired = actual (sync)

# Refresh (Compare)
    - compare the latest code in Git with the actual state in the cluster
    - argoCD automatically refreshes every 3 minutes



### ArgCD Architecture Overview

# Components
    - ArgoCD Server (API (cli/gRPC/REST) + Web Server)
    - ArgoCD Repo Server (clone git repos and generate k8s manifests)
    - ArgoCD Application Controller

# Additional components
    - Redis (for caching)
    - Dex (for authentication)
    - ArgoCD Application Set Controller (for deploying applications in multiple clusters)


# helm vs kustomize



### Setting-Up ArgoCD

# Installation options
    - Non HA
        a. cluster-admin privileges: https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
        b. namespace level privileges: https://github.com/argoproj/argo-cd/raw/stable/manifests/namespace-install.yaml
    - HA
        a. cluster-admin privileges: https://github.com/argoproj/argo-cd/raw/stable/manifests/ha/install.yaml
        b. namespace level privileges: https://github.com/argoproj/argo-cd/raw/stable/manifests/ha/namespace-install.yaml
    - Core
        https://github.com/argoproj/argo-cd/raw/stable/manifests/core-install.yaml

    - Run it in insecure mode(http>https):
        kubectl -n argoccd patch configmap argocd-cmd-params-cm --type merge -p '{"data":{"server.insecure":"true"}}'

    Manifests Installation options
        - yaml manifest
        - helm chart
            https://github.com/argoproj/argo-helm/tree/main/charts/argo-cd
        - kustomize
    

# Demo Non-HA Setup
kubectl create ns argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# Set context
kubectl config set-context --current --namespace=argocd

# Get all
kubectl get all -n argocd
sleep 20
# Get password
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d; echo
sleep 10
# Port-forward
kubectl port-forward svc/argocd-server -n argocd 8080:443



## Installing ArgoCD CLI
VERSION=$(curl -L -s https://raw.githubusercontent.com/argoproj/argo-cd/stable/VERSION)
curl -sSL -o argocd-linux-amd64 https://github.com/argoproj/argo-cd/releases/download/v$VERSION/argocd-linux-amd64
sudo install -m 555 argocd-linux-amd64 /home/iulian/gdrive/work_stuff/development/bash/bin/argocd
rm argocd-linux-amd64

# ArgoCD CLI commands
argocd login localhost:8080 --insecure
argocd cluster list
argocd app create app-2 --repo https://github.com/iulian0585/argocd-example-apps.git --revision master\
        --path guestbook --dest-server https://kubernetes.default.svc --dest-namespace app2 \
        --sync-option CreateNamespace=true
clear
argocd app get app-2
argocd app sync app-2
argocd app list
### Applications

# Defining Applications
    - Application is a Kubernetes resource object representing a deployed application instance in an environment
        - Source: refence to the desired state in Git (repository, revision, path)
        - Destination: cluster and namespace
    - Applications can be defined in multiple ways:
        - YAML manifests (recommended)
        - Web UI
        - Cli



### Projects

# Defining Projects
    - Project is a logical grouping of applications

# Access Restrictions
    - Access restrictions can be defined for projects:
        - Allow only specific sources "trusted git repos"
        - Allow apps to be deployed in specific clusters and namespaces
        - Allow specific resources to be deployed (deployments, daemonsets, statefulsets, etc.)

# Project Roles Feature
    - Enables you to create a role with a set of policies "permissions" to grant access to a project's applications

# Creating a Project Options
    - Declaratively
    - Web UI
    - CLI

# Project Roles
    - Project roles are used to grant access to a project's applications
    - Project roles can be created using the ArgoCD CLI or the Web UI
    - Project roles can be assigned to users or groups
    - Project roles can be used to grant access to a project's applications

# Creating a token
    - project roles are not useful without generating a JWT
    - generated tokens are not stored in ArgoCD
    # Create a token using the CLI
        argocd proj role create-token PROJECT ROLE-NAME

# Using the token in the CLI
    - pass the token to the CLI using the --auth-token flag
    - or the ARGOCD_AUTH_TOKEN environment variable

    argocd login localhost:8080 --insecure --username admin --password <password>
    argocd login localhost:8080 --insecure --auth-token <token>
    argocd proj list --auth-token <token>



### Repositories

# Private Git Repos
    - Private Git repositories can be defined in multiple ways:
        - Using a username and password
        - Using a personal access token
        - Using an SSH key
        - GitHub/ GitHub Enterprise: GitHub App credentials
    - private repos credentials are stored in normal k8s secrets
    - you can register repos using the declarative approach:
        - ArgoCD CLI
        - Web UI



### Sync Policies and Options

# Automated Sync
    - ArgoCD automatically refreshes every 3 minutes
    - automated sync will only be performed if the application is out of sync

# Automated pruning
     - this feature is disabled by default (for safety reasons)
     - ArgoCD can automatically delete resources that are not defined in the Git repository
     - manually this can be eanabled in the UI or using the CLI

# Automated Self-healing
    - ArgoCD can automatically reapply resources that have been modified outside of the Git repository

# Sync Options
    - No prune - Specific resource:
        - resources that are not defined in the Git repository will not be deleted
        - application level
        - resource level
    - Disable kubectl validation:
        - disable kubectl validation during sync (kubectl apply --validate=false)
        - application level
        - resource level
    - Selective sync:
        - sync only out-of-sync resources, when you have thousands of resources(reduce preassure on API server)
        - application level only
    - Prune Last: ArgoCD can control the sequence of creation/prunning resources, aka waves
        - application level
        - resource level
    - Replace resources:
        - by default ArgoCD use "kubectl apply" to deploy resources changes
        - in some cases you need "replace/recreate" the resources, ArgoCD can do this by using replace=true
        - application level
        - resource level
    - Fail on Shared Resources:
        - by default ArgoCD will apply the resources even if it was available in multiple applications
        - FailOnSharedResource=true, sync will fail if the resource in this application is found in other applications
        - application level only



### Tracking Strategies

# Tracking Strategies
    - ArgoCD can track the changes in the Git repository using different strategies:
        - Git:
            - Revision: track changes using the Git revision (commit hash)
            - Head: track changes using the latest commit in the Git repository
            - Branch: track changes using a specific branch in the Git repository
            - Tag: track changes using a specific tag in the Git repository
        - Helm repos tracking: heml always use semantic versioning
            - secific version: 1.2.3
            - range: 1.2.* or >=1.2.0 <1.3.0
            - latest: * or >=0.0.0



### Diffing Customization

# Diffing Customization
    - can be configured at application level or at a system level
    - ArgoCD allows you to optionally ignore diffrences of problematic resources resources/manifests
    - Examples when you might need diffing customization:
        - a helm chart is using a template function such as randAlphaNum,
            which generates a random value every time the template is invoked
        - there is a bug in the manifest, where it contains extra/unknown fields from the actual K8s spec
        - a controller or mutating webhook is modifying the resource after it was submited to K8s at runtime,
            in a mammer which contradicts the desired state in Git

# Ignoring differences Options
    - Ignore differences:
        - json patches (json pointers)
        - JQ path expressions
        - ignroe diffrences from fields onew by spcific managers defind in metadata.managedFields



### Sync Phases and Resouces Hooks

# Sync Phases
    - ArgoCD can execute hooks at different phases of the sync process
    - Sync phases:
        - PreSync: executed before the sync process
        - Sync: executed during the sync process
        - PostSync: executed after the sync process
    - Hooks can be defined at the application level or at the resource level
    - hooks does not run during selective sync

# Resource Hooks
    - Resource hooks can be defined at the application level or at the resource level
    - types of hooks:
        - PreSync: executed prior to the app manifests
        - Sync: executed afeter all PreSync hooks are completed and healthy
        - PostSync: executed after all Sync hooks are completed and healthy
        - Skip: ArgoCD will skip synking the manifest
        - SyncFail: executed when the sync process fails

# Hook Deletion Policies:
    - Hook deletion policies can be defined at the application level or at the resource level
    - types of deletion policies:
        - BeforeHookCreation: any existing hook resources will be deleted before the new one is created(default policy)
        - HookSucceeded: the hook resource is deleted after the hook succeeded
        - HookFailed: the hook resource is deleted after the hook failed

# Sync Waves
    - is a way to order how ArgoCD applies the manifests
    - all manifests have a wave of zero by default
    - you can set these by using the argocd.argoproj.io/sync-wave annotation
    - default delay between waves are 2 seconds

# When ArgoCD stars a sync, resources get placed in the following order:
    - the phase
    - the wave they are in (lowest first)
    - by kind:
        - namespace
        - network policy
        - resource quota
        - limit range
        - ...
    - by name


### Remote Kubernetes Clusters

# Remote Clusters
    - ArgoCD can sync applications to remote clusters
    - can be added declaratively using the ArgoCD CLI or the Web UI

# Cluster Authentication
    - ArgoCD can authenticate to remote clusters using:
        - basic authentication
        - bearer token
        - IAM auth config (cloud k8s clusters)

# Create service account
kubectl create serviceaccount argocd-manager -n kube-system

# Create cluster role binding for permissions
kubectl create clusterrolebinding argocd-manager-role \
  --clusterrole=cluster-admin \
  --serviceaccount=kube-system:argocd-manager

# Create the token secret
kubectl apply -f - <<EOF
apiVersion: v1
kind: Secret
metadata:
  name: argocd-manager-token
  namespace: kube-system
  annotations:
    kubernetes.io/service-account.name: argocd-manager
type: kubernetes.io/service-account-token
EOF

# Get the API server endpoint
kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}'

# Get the CA certificate (base64 encoded)
kubectl config view --raw -o jsonpath='{.clusters[0].cluster.certificate-authority-data}'


# Get the bearer token (if using service account)
kubectl -n kube-system get secret argocd-manager-token -o jsonpath='{.data.token}' | base64 --decode



### ApplicationSet

# ApplicationSet
    - its a controller and CRD that privides:
        - automating the application generations
        - more flexibility when managing ArgoCD applications across a large number of clusters
        - ability to make self-service usage on multitenant clusters

# Use cases:
    - use a single K8s manifest to deploy in to multiple clusters
    - use a singe K8s manifest to deploy in to multiple applications from one or multiple repositories
    - mutitenancy: allow developers to deploy applications in their own namespaces

# How it works:
    - applicationSet controller only responsible of creating, updating and deleting applications in ArgoCD namespaces
    - applicationSet does not modify k8s resources, its Application controller that does that

# ApplicationSet Generators
    - Types of generators:
        - list
        - cluster
        - git
        - matrix
        - merge
        - scm
        - pull request
        - cluster decision resource



### Recommendations and Best Practices

# How to structure Git Repos:
    - separating config repo from application core repo is highly recommended, why:
        - cleaner git history
        - applications might consist of services that are distributed in multiple git repos, but are deployed as a single unit
        - sepparation of access, maintainers of source code maybe not be the same as the maintainers of  app manifests (config)
        - smaller overhead on ArgoCD repo-controller, cloning config repos without the source code.

# Types of environments:
    - Static environments: dev, staging, prod
    - On-demand environments:
        - Option-1 : use Application Set Pull Request Generator, it will hangle creating ArgoCD applications for each PR
                    applications will be deleted when PR is closed
        - Option-2: single branch for on-demand environments, and a folder per env and each folder will contain the related manifests
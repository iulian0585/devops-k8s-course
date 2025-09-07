# Documentation: 
## https://kubernetes.io/docs/reference/kubectl/cheatsheet/
## https://kubernetes.io/docs/reference/generated/kubernetes-api/v1.33/
## https://github.com/kubernetes/kubernetes/blob/release-1.33/api/openapi-spec/swagger.json
### kubectl commands

# update .kube/config to be use kubectl
aws eks update-kubeconfig --name eks-workshop --region eu-west-1

# Config and Contexts
kubectl config view
kubectl config view --raw
kubectl config get-contexts
kubectl config current-context
echo <certificate>  | base64 -d | openssl x509 -text -noout # decode certificate


kubectl api-resources |  more
kubectl cluster-info
kubectl cluster-info dump
kubectl get nodes
kubectl get nodes --v=6 # verbose output
kubectl config --kubeconfig=config-demo use-context dev-frontend


# PODS
kubectl run nginx --image nginx || kubectl run nginx --image=nginx (creates a deployment)
kubectl run redis --image=redis --dry-run=client -o yaml > pod.yml
kubectl run ubuntu --image=ubuntu -o yaml --dry-run=client --command sleep infinity | tee ubuntu_emptydir.yml
kubectl get pods
kubectl get pods -n <namespace>
kubectl get pods -o wide (extra info with pods placement)
kubectl get pods --show-labels
kubectl describe pod nginx
kubectl delete pods nginx

kubectl apply -f pod.yml || kubectl edit pod <pod name>
kubectl create -f pod.yml

kubectl expose pod <pod> --port=4444 #cretes a new service
kubectl expose pod nodehelloworld.example.com --type=NodePort --name nodehelloworld-service
kubectl port-forward <pod> 8080 # port forward the exposed port to your local machine
kubectl port-forward pod/kubernetes-dashboard-5c8bd6b59-ng5kx -n kubernetes-dashboard 8080:8443
kubectl port-forward svc/argocd-server 8080:443
kubectl attach <pod> -i # Atach to the pod and see output logs

kubectl exec -it <pod> -- command # Execute a command on the pod on the fist container
kubectl exec -it nodehelloworld.example.com -- ls /app
kubectl exec -it nodehelloworld.example.com -- bash
kubectl exec -it helloworld-nginx -c nginx -- bash $ excute command on a specific container

# Logs
kubectl logs pod/my-pod
kubectl logs pod/my-pod -c my-container
kubectl logs pod/mypod -p/--previous -c my-container # get logs from the previous container
kubectl logs -f pod/my-pod # follow the logs
kubectl -n kube-system logs -f deployment/cluster-autoscaler

kubectl run -i --tty busybox --image=busybox --restart=Never -- sh # run a shell in a pod - very usefull for debugging
kubectl run -i --tty nginx --image=nginx --restart=Never --rm -- sh
kubectl run -it --rm  curl --image=curlimages/curl --restart=Never -- http://10.42.2.2
kubectl run nginx --image=nginx --dry-run=client -o yaml | tee nginx.yaml
kubectl port-forward nodehelloworld.example.com 8081:3000

# Node management
kubectl cordon <node-name> # mark a node as unschedulable
kubectl uncordon <node-name> # mark a node as schedulable
kubectl drain <node-name> --ignore-daemonsets --delete-local-data # drain a node (remove all pods from the node)
kubectl get pods -A -o wide # get all pods in all namespaces

# Pods disruptions budgets
kubectl create pdb nginx-pdb --selector=app=nginx --min-available=2
kubectl get poddisruptionbudgets -A

for i in {1..10}; do kubectl run nginx-$i --image=nginx --labels="app=nginx"; sleep 30; done


# # Pod states
#  - name
#  - ready
#  - status
#     * Running - pod has been bound to a node
#     * Pending - still downloading, cannot be scheduled due to resource constraints
#     * Succeeded - all containers within this pod have been terminated successfully and will not be restarted
#     * Failed - all containers within this pod have been terminated and at least one container returned a failure code
#     * Unknown: the state of the pod coudn't be determined(the node where pod is running is down)
#  - restarts
#  - age

# Jobs:
    - creates one or more Pods and will continue to retry execution of the Pods until a specified number of them successfully terminate.

kubectl create job my-cronjob --schedule="*/5 * * * *" --image=busybox -- command -- args="echo This is a cron job!"

kubectl delete job -l app=eks-iam-test-s3

# PodConditions:
    - PodScheduled
    - Ready
    - Initialized
    - Unschdulable
    - ContainersReady

# ContainerStatuses:
- running
- waiting
- terminated
kubectl get pod <pod_name> -n <container_name> -o yaml

# Pod Lifecycle
- init container (launch a new container to execute commands: mount volumes, set permissions...)
    - post start hook (define in yml to execute commands in main container)
    - main container
        - livenessProbe (after initialDelaySeconds)
        - readinessProbe (after initialDelaySeconds)
    - post stop hook (define in yml to execute commands in main container)


## ReplicaSet
kubectl create -f rc-definition.yml
kubectl get replicationcontroller || kubectl get replicationcontroller -o wide
kubectl delete replicationcontrollers myapp-rc
kubectl describe replicationcontrollers
kubectl edit replicationcontrollers

kubectl create -f replicaset-definition.yml
kubectl get replicasets || kubectl get replicasets -o wide
kubectl delete replicasets.apps myapp-replicaset
kubectl describe replicaset
kubectl edit replicasets.apps

## Scale up/down
kubectl scale deployment ecsdemo-frontend --replicas 3
kubectl scale deployment ecsdemo-frontend --replicas 1
kubectl scale deployment ecsdemo-nodejs --replicas 3
kubectl scale deployment ecsdemo-crystal --replicas 3

kubectl replace -f replicaset-definition.yml (modify replicas value)
kubectl scale --replicas=6 -f replicaset-definition.yml (overwrites the file value)
kubectl scale replicaset myapp-repilcaset --replicas=2


### Deployments (Create/Updates/RollingUpdate/Rollback and Pause/Resume, define the sate of your application)
kubectl create deployment nginx --image=spurin/nginx-debug --port=80 --replicas=3
kubectl create -f deployment-definitions.yml
kubectl create -f deployment-definitions.ymln --record
kubectl create deployment hello-minikube --image=k8s.gcr.io/echoserver:1.10
kubectl get deployments || kubectl get deployments -o wide
kubectl get all
kubectl get all -A
kubectl edit deployment/helloworld-deployment
kubectl edit deployments.apps myapp-replicaset --record
kubectl set image deployment/myapp-replicaset nginx-container=nginx:1.8-perl --record
kubectl annotate deployment/myapp-replicaset kubernetes.io/change-cause="myapp-replicaset updated to version 2.0"
kubectl delete deployment hello-minikube --now

#Update and Rollback (Rollout and Versioning)
kubectl rollout status deployment myapp-replicaset
kubectl -n kube-system rollout status deployment aws-load-balancer-controller


## History
kubectl rollout history deployment myapp-replicaset
kubectl rollout history deployment/myapp-replicaset --revision 3 (revision details)
kubectl annotate deployment/myapp kubernetes.io/change-cause="myapp updated to version 2.0"

## Rollout strategies: Recreate  and Rolling Update
kubectl apply -f deployment-definitions.yml
kubectl apply -f deployment-def.yml --record
kubectl set image deployment myapp-replicaset nginx-container=nginx:1.9.1

## Undo deployment
kubectl rollout undo deployment/myapp-replicaset
kubectl rollout undo deployment myapp-replicaset
kubectl rollout undo deployment/myapp-replicaset --to-revision=3
kubectl rollout undo deployment myapp-replicaset --to-revision=3

### Services (Pods should only be accessed only via Services proxy/bridge between end-users and "mortal" pods):
kubectl expose deployment/nginx # default type is ClusterIP
kubectl get endpoints
kubectl delete service/nginx
kubectl expose deployment/nginx --type=NodePort

* services can only run on ports 30000-32767

kubectl create -f service-definition.yml
kubectl get services
kubectl get pods,svc (get pods with services)
(minikube service myapp-service --url)

kubectl -n my-nginx patch svc my-nginx -p '{"spec": {"type": "LoadBalancer"}}'
export loadbalancer=$(kubectl -n my-nginx get svc my-nginx -o jsonpath='{.status.loadBalancer.ingress[*].hostname}')
curl -k -s http://${loadbalancer} | grep title

#Microservices apps example:
kodekloud/examplevotingapp_vote:v1
kodekloud/examplevotingapp_result:v1
redis
postgresql
kodekloud/examplevotingapp_worker:v1

## Labels (pods can be placed on hardware based on nodeSelector spec)
kubectl label nodes node1 hardware=high-spec
kubectl label nodes node2 hardware=low-spec
kubectl get all --selector hardware=high-spec OR kubectl get all -l hardware=high-spec


#Create resources (pod, service, deployment)
kubectl create deployment my-nginx --image=nginx


## Namespaces
kubectl get namespaces
kubectl create namespace mynamespace
kubectl create ns mynamespace
kubectl config view
kubectl config set-context --current --namespace=mynamespace
export CONTEXT=$(kubectl config view | awk '/current-context/ {print $2}')
kubectl config set-context $CONTEXT --namespace=myspace (set new default namespace)
kubectl config use-context docker-desktop # use existing context
kubectl config current-context # check current context
kubectl delete namespace/mynamespace --now # deletes the namespace and all resources within it

# File cp
kubectl cp <local-file-path> <pod-name>:<container-destination-path>

## Explain
kubectl explain pod.spec.restartPolicy
kubectl explain storageclass | more

# Proxy
kubectl proxy & # start a proxy to the Kubernetes API server
curl --insecure http://localhost:8001/api/v1/nodes?limit=500 |more # get all nodes

# RBAC (Role Based Access Control)
kubectl get clusterrolebindings -o wide # get cluster role bindings
kubectl describe CluserRole/cluster-admin # describe cluster role
kubectl api-resrources --sort-by name -o wide | more # get all API resources
kubectl create clusterrole cluster-superhero --verb='*' --resource='*' # create a cluster role with all permissions
kubectl create clusterrolebinding cluster-superhero-binding --clusterrole=cluster-superhero --group=superheroes # bind the cluster role to a group or --user
kubectl auth can-i '*' '*' # check if the user can perform a specific action
kubectl auth can-i '*' '*' --as-group=superheroes --as="batman" # check if the group can perform a specific action

### K8s RBAC User
openssl genrsa -out batman.key 4096 # generate a private key for the user batman
openssl req -new -key batman.key -out batman.csr -subj "/CN=batman/O=cluster-superheroes" -sha256 # generate a certificate signing request
CSR_DATA=$(base64 batman.csr | tr -d '\n') # encode the CSR data
CSR_USER=batman # user name
cat <<EOF > batman-csr-request.yaml
apiVersion: certificates.k8s.io/v1
kind: CertificateSigningRequest
metadata:
  name: ${CSR_USER}
spec:
  request: ${CSR_DATA}
  signerName: kubernetes.io/kube-apiserver-client
  usages:
  - client auth
EOF
kubctl apply -f batman-csr-request.yaml # create the CSR request
kubectl get csr # get the CSR request, will see the status as Pending
kubectl certificate approve ${CSR_USER} # approve the CSR request
kubectl get csr # get the CSR request, will see the status as Approved
kubectl get csr ${CSR_USER} -o jsonpath='{.status.certificate}' | base64 -d > batman.crt # get the certificate and decode it
openssl x509 -in batman.crt -text -noout # inspect the certificate
cp ~./.kube/config ./batman-clustersuperheroes.config # copy the kubeconfig file
KUBECONFIG=batman-clustersuperheroes.config kubectl config uset user.default
KUBECONFIG=batman-clustersuperheroes.config kubectl config delete-context default # delete the default context
KUBECONFIG=batman-clustersuperheroes.config kubectl config unset current-context # unset the current context
KUBECONFIG=batman-clustersuperheroes.config kubectl config set-credentials batman --client-certificate=batman.crt --client-key=batman.key --embed-certs=true # set the credentials for the user batman
KUBECONFIG=batman-clustersuperheroes.config kubectl config set-context default --cluster=default --user=batman # set the context for the user batman
KUBECONFIG=batman-clustersuperheroes.config kubectl config use-context default # use the context for the user batman
KUBECONFIG=batman-clustersuperheroes.config kubectl get pods # get the pods as the user batman
git clone https://github.com/spurin/kubeconfig-creator.git # automatically generate kubeconfig files for users and groups

### RBAC Role watcher
kubectl create clusterrole cluster-watcher --verb=get,list,watch --resource='*' # create a cluster role with permissions to watch all resources
kubectl create clusterrolebinding cluster-watcher-binding --clusterrole=cluster-watcher --group=cluster-watchers # bind the cluster role to a group or --user
kubectl can-i '*' '*' --as-group="cluster-watchers" --as="uatu" # check if the group can perform a specific action
kubectl auth can-i 'list' '*' --as-group="cluster-watchers" --as="uatu" # check if the group can perform a specific action

### RBAC pod-service-account
kubectl create serviceaccount pod-serviceaccount # create a service account
kubectl create clusterrole cluster-pod-manager --verb=list,get,create,delete --resource='pods' # create a cluster role with permissions to manage pods
kubectl create clusterrolebinding cluster-pod-manager --clusterrole=cluster-pod-manager --serviceaccount=default:pod-serviceaccount # bind the cluster role to the service account
kubectl run curl --image=curlimages/curl:8.4.0 --overrides='{ "spec": { "serviceAccount": "pod-serviceaccount" }  }' -- sleep infinity
kubectl describe pod/curl | more
kubectl exec -it curl -- sh
    TOKEN=$(cat /var/run/secrets/kubernetes.io/serviceaccount/token)
    echo $TOKEN
    curl --header "Authorization: Bearer $TOKEN" --insecure https://kubernetes.default.svc/api/v1/pods
kubectl delete pod/curl serviceaccount/pod-serviceaccount clusterrole/cluster-pod-manager clusterrolebinding/cluster-pod-manager --now

## Health checks
- run command in the container periodically
- periodic checko on a URL
- livenessProbe:
    - failure will have the container restarted
- readinessProbe:
    - failure will remove pod's IP address from the Service (not serving requests)
    - receive traffic when this test succeeds
- startupProbe:
    - the application will have a maximum of 5 minutes (30 * 10 = 300s) to finish its startup


#Secrets
    - provides a way in Kubernetes to distribute credentials, keys, passwords or "secrets" data to the pods

echo -n "root" > ./username.txt
echo -n "root"|base64 ( for secrets-db-secret.yml file)
echo -n "password" > ./password.txt
kubectl create secret generic db-user-pass --from-file=./username.txt --from-file=./password.txt
kubectl create secret generic ssl-certificate --from-file=ssh-private-key=~/.ssh/id_rsa --ssl-cert-=ssl-cert=mysslcert.crt
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d; echo

# API services
kubectl api-resources |  more
kubectl get apiservices

# Top
kubectl top pods
kubectl top nodes
kubectl describe node # see Capacity and Allocatable:

# ConfigMap
    - can contain full configuration files
    - can be mounte using volumes
    - inject as env variable

cat <<EOF > app.properties
driver=jdbc
database=postgresq
lookandfeel=1
otherparams=xyx
param.with.hierarchy=xyz
EOF

kubectl create configmap app-config --from-literal=COLOR=red --from-literal=KEY=value
kubectl create configmap app-config --from-file=app.properties
kubectl create configmap nginx-config --from-file=configmap/reverseproxy.conf
kubectl get configmap nginx-config -o yaml
kubectl describe configmap/nginx-config
kubectl delete configmap/nginx-config



## Ingress Controller (basically a loadbalancer within the Kubernetes cluster)
- alternative to LoadBalancer and nodePorts
- easily expose services taht need to be accessible from outside to the cluster
- default ingress controllers available or you can write your own ingress controllers

## External DNS
 - supported by major DNS providers
 - for every hostname that you use ingress, it will create a new record (route53) to send traffic to your loadbalancer



## Volumes (didn't worked well)
 - allow data outside the container
 - persistent volumes even after container stops
 - local volume
 - ebs (google, azure disk)
 - nfs
 - cephfs

aws ec2 create-volume --size 10 --region eu-west-1 --availability-zone eu-west-1a --volume-type gp2 --tag-specifications 'ResourceType=volume, Tags=[{Key=KubernetesCluster,Value=julian-k8s-vol}]'
kubectl create -f volumes/helloworld-with-volume.yml
kubectl drain <node id>



## Pod Presets (inject informateion into pods at runtime)
    - used to inject k8s resources like: Secrets, ConfigMaps, Volumes and Environment variables
    - when injecting ENV and VolumeMounts, the Pod Presets will apply the changes to all containers within the pod



## StatefullSets
    - needs a stable pod hostname (instead of podname-radomstring)
    - will not delete the volumes associated with the StatefullSet (preserving data)



## Deamon Sets
    - ensure taht every single node in the cluster runs the same pod resource
    - pod will be started automatically on new nodes
    - use cases: logging aggregators



## Autoscaling
    - automatically scale based on metrics
    - automatically scale a Deployment, ReplicationController or ReplicaSet
    - in kubernetes 1.3 scaling based on CPU usage is possible out of the box


## Affinity and anti-affinity(pod is only scheduled once on a node/zone/...)
    - allows to do more complex scheduling than nodeSelector and also works on Pods
    - the language is more expressive
    - rules are not hard requirements, but rather a preferred rule (soft)
    - node affinity (similar with nodeSelector)
    - pod affinity/anti-affinity (takin into account other running pods), relevant only during scheduling

# Node affinity (two types):
    - requiredDuringSchedulingIgnoredDuringExecution (hard required similar to nodeSelector)
    - preferredDuringSchedulingIgnoredDuringExecution (soft requirement)

# Well-Known Labels:
    - kubernetes.io/hostname
    - topology.kubernetes.io/zone
    - topology.kubernetes.io/region
    - node.kubernetes.io/instance-type
    - kubernetes.io/os
    - kubernetes.io/arch

## Taints and tolerations
    - is the opposite of node affinity
    - taints mark a node, to allow a node to repel a set of pods
    - tolerations are applied to pod to influence the scheduling of the pods on tainted nodes
    Ex: The master has a taint: (node-role.kubernetes.io/master:NoSchedule)
    - taints types: NoSchedule(hard), PreferNoShedule(soft), NoExecute(evicts pods)
    - running pods will not be evicted unless taint NoExecute is applied.

kubectl taint nodes node1 key1=value1:NoSchedule

    tolerations:
    - key: "key1"
      operator: "Equal"
      value: "value1"
      effect: "NoSchedule"

    tolerations:
    - key: "node.kubernetes.io/unreachable"
      operator: "Exists"
      effect: "NoExecute"
      tolerationSeconds: 6000

## Custom Resource Definitions (CRDs)
    - extend the Kubernetes API
    - are endpoints in the Kubernetes API that store collections of API Objects
        Ex: build-in Deployment resource, taht you can use to deploy applications


## Operators (+ third party)
    - is a method of packaging, deploying and managing a Kubernetes Application
    - it puts operational knowledge in an application
        - it brings user closer to the experience of managed cloud services
    - for Prometheus, Valut, Rook(storage), MySQL, PostgreSQL ...
      Ex: PostgreSQL operator will allow to create replicas, initiate failover, create backups, scale (management logic)

# Limits (default limits for workspaces)

kubectl get limitranges -A
kubectl describe -n myspace limitranges/limits

kubectl get -n myspace resourcequotas
kubectl describe -n myspace resourcequotas/compute-quota
kubectl describe -n myspace resourcequotas/object-quota

# Node Maintenance

kubectl drain nodename --grace-period=600
kubectl drain nodename --force

# Filter node data
kubectl get node -L node.kubernetes.io/instance-type,kubernetes.io/arch,karpenter.sh/capacity-type

# Get provisioners
kubectl get provisioners

## ETCD backup/restore
ETCDCTL_API=3 etcdctl --endpoints $ENDPOINT snapshot save snapshot.db
ETCDCTL_API=3 etcdctl --endpoints $ENDPOINT snapshot restore snapshot.db

kubectl exec -it etcd-manager-main-i-07ab4bcb4e5498b80 -n kube-system -- sh
    ./etcd-manager-ctl -backup-store=s3://kops-state-julian-training/k8.true-id.ml/backups/etcd/main/ list-backups

### Proxy commands
kubectl proxy --port=8080 --address=0.0.0.0 --disable-filter=true &

# Kill
kubectl exec -it liveness-app -- /bin/kill -s SIGUSR1 1

# Service accounts
kubectl -n logging describe sa fluent-bit

# Create argoCD application
kubectl create -f argocd-app.yml
